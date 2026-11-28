
unit dotnethost;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  e_dot_net_exception = class(Exception);

function dot_net_execute_class_method(assemblypath: string; namespace: string;
  ClassName: string; methodname: string; parameters: string): integer;

implementation

{$ifdef windows}
uses windows, activex;

type
  REFCLSID=REFIID;
  PLPVOID=^LPVOID;
  PHMODULE=^HMODULE;

  iclr_runtime_host = interface (IUnknown)
    ['{90F1A06C-7712-4762-86B5-7A5EBA6BDB02}']
    function Start: HRESULT; stdcall;
    function Stop: HRESULT; stdcall;
    function set_host_control(p_host_control: IUnknown): HRESULT; stdcall;
    function get_clr_control(out p_clr_control: IUnknown): HRESULT; stdcall;
    function unload_app_domain(dw_app_domain_id: DWORD;  f_wait_until_done: BOOL): HRESULT; stdcall;
    function execute_in_app_domain(dw_app_domain_id: DWORD; pCallback: pointer; cookie: pointer): HRESULT; stdcall;
    function get_current_app_domain_id(pdw_app_domain_id: PDWORD): HRESULT; stdcall;
    function execute_application(pwz_app_full_name: LPCWSTR; dw_manifest_paths: DWORD; ppwz_manifest_paths: LPCWSTR; dw_activation_data: DWORD; ppwz_activation_data: LPCWSTR; p_return_value: PINT): HRESULT; stdcall;
    function execute_in_default_app_domain(pwz_assembly_path: LPCWSTR; pwz_type_name: LPCWSTR; pwz_method_name: LPCWSTR; pwz_argument: LPCWSTR; p_return_value: PDWORD): HRESULT; stdcall;
  end;

  iclr_runtime_info = interface (IUnknown)
    ['{BD39D1D2-BA2F-486a-89B0-B4B0CB466891}']
    function get_version_string(pwz_buffer: LPWSTR; pcch_buffer: PDWORD): HRESULT; stdcall;
    function get_runtime_directory(pwz_buffer: LPWSTR; pcch_buffer: PDWORD): HRESULT; stdcall;
    function IsLoaded(hndProcess: HANDLE; pb_loaded: PBOOL): HRESULT; stdcall;
    function load_error_string(i_resource_id: UINT; pwz_buffer: LPWSTR; pcch_buffer: PDWORD; i_locale_id: LONG): HRESULT; stdcall;
    function LoadLibrary(pwz_dll_name: LPCWSTR; phnd_module: PHMODULE): HRESULT; stdcall;
    function GetProcAddress(psz_proc_name: LPCSTR; pp_proc: pointer): HRESULT; stdcall;
    function GetInterface(rclsid: REFCLSID; riid: REFIID; var ppUnk: IUnknown): HRESULT; stdcall;
    function IsLoadable(pb_loadable: PBOOL): HRESULT; stdcall;
    function set_default_startup_flags(dw_startup_flags: DWORD; pwz_host_config_file: LPCWSTR): HRESULT; stdcall;
    function bind_as_legacy_v2_runtime: HRESULT; stdcall;
    function IsStarted(pb_started: pbool; pdw_startup_flags: PDWORD): HRESULT; stdcall;
  end;

  iclr_meta_host= Interface (IUnknown)
    ['{D332DB9E-B9B3-4125-8207-A14884F53216}']
    function GetRunTime(pwz_version: LPCWSTR; riid: REFIID; out pp_runtime: iclr_runtime_info): HRESULT; stdcall;
    function get_version_from_file(pwz_file_path: LPCWSTR; pwz_buffer: LPWSTR; pcch_buffer: pdword): HRESULT; stdcall;
    function enumerate_installed_runtimes(out ppEnumerator: IUnknown): HRESULT; stdcall;
    function enumerate_loaded_runtimes(hndProcess: Handle; out ppEnumerator: IUnknown): HRESULT; stdcall;
    function request_runtime_loaded_notification(p_callback_function: pointer): HRESULT; stdcall;
    function query_legacy_v2_runtime_binding(riid: REFIID; ppUnk: pointer): HRESULT; stdcall;
    function ExitProcess(i_exit_code: INT32): HRESULT; stdcall;
  end;

const
  iid_iclr_runtime_info : TGUID = '{BD39D1D2-BA2F-486a-89B0-B4B0CB466891}';
  iid_iclr_meta_host    : TGUID = '{D332DB9E-B9B3-4125-8207-A14884F53216}';
  clsid_clr_meta_host   : TGUID = '{9280188d-0e8e-4867-b30c-7fa83884e8de}';

  clsid_clr_runtime_host: TGUID = '{90F1A06E-7712-4762-86B5-7A5EBA6BDB02}';
  iid_iclr_runtime_host : TGUID = '{90F1A06C-7712-4762-86B5-7A5EBA6BDB02}';

var
  clr_create_instance: function(clsid: REFCLSID; riid: REFIID; out int: IUnknown): HRESULT; stdcall;
  h_ms_cor_ee: HModule;
  host: iclr_runtime_host=nil;

{$endif}

function dot_net_execute_class_method(assemblypath: string; namespace: string;
  ClassName: string; methodname: string; parameters: string): integer;

  {$ifdef windows}
var
  fullclassname: widestring;
  mh: iclr_meta_host=nil;
  rti: iclr_runtime_info=nil;
  hostu: IUnknown=nil;

  versionstring: PWideChar;
  size: dword;

  path: widestring;
  loadable: BOOL;

  ret: dword;

  r: HRESULT;
  {$endif}
begin
  {$ifdef windows}
  path:=assemblypath;

  if host=nil then
  begin
    h_ms_cor_ee:=loadlibrary('MSCorEE.dll');
    if h_ms_cor_ee=0 then
      raise e_dot_net_exception.create('Failed to load MSCorEE.dll');

    pointer(clr_create_instance):=getProcAddress(h_ms_cor_ee, 'CLRCreateInstance');
    if not assigned(clr_create_instance) then
      raise e_dot_net_exception.create('CLRCreateInstance not found in MSCorEE.dll');

    if clr_create_instance(clsid_clr_meta_host, iid_iclr_meta_host, mh)<>S_OK then
      raise e_dot_net_exception.create('Failed to create CLRMetaHost instance');

    getmem(versionstring,100*2);
    size:=90;

    if mh.get_version_from_file(pwidechar(path),versionstring,@size)<>S_OK then
      raise e_dot_net_exception.create('Failed to get the DotNet version from '+path);

    if mh.GetRunTime(versionstring, iid_iclr_runtime_info, rti)<>S_OK then
      raise e_dot_net_exception.create('Failed to find dot net '+versionstring+' on your system');

    if rti.IsLoadable(@loadable)<>S_OK then
      raise e_dot_net_exception.create('Failure determining if the DotNet runtime is loadable');

    if not loadable then
      raise e_dot_net_exception.create('DotNet '+versionstring+' does not seem to be loadable');

    if rti.GetInterface(clsid_clr_runtime_host, iid_iclr_runtime_host, hostu)<>S_OK then
      raise e_dot_net_exception.create('Failure getting the RuntimeHost interface for dotnet version '+versionstring);

    host:=iclr_runtime_host(hostu);

    if host.Start<>S_OK then
      raise e_dot_net_exception.create('Failure starting the DotNet host');
  end;

  if namespace<>'' then
    fullclassname:=namespace+'.'+classname
  else
    fullclassname:=classname;

  ret:=0;
  r:=host.execute_in_default_app_domain(pwidechar(path),
                                 pwidechar(fullclassname),
                                 pwidechar(widestring(methodname)),
                                 pwidechar(widestring(parameters)),
                                 @ret);

  if r<>S_OK then
    raise e_dot_net_exception.create('Failure executing '+fullclassname+':'+methodname+' (Result='+inttohex(r,8)+')');

  result:=ret;
  {$else}

  raise e_dot_net_exception.Create('Not yet implemented');
  {$endif}

end;

end.
