unit iptnative;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils{$ifdef darwin},ctypes, macport{$endif}{$ifdef windows}, Windows{$endif};

const
  IPT_BUFFER_MAJOR_VERSION_V1 = 1;
  IPT_BUFFER_MAJOR_VERSION_CURRENT = IPT_BUFFER_MAJOR_VERSION_V1;
  IPT_BUFFER_MINOR_VERSION_V0 = 0;
  IPT_BUFFER_MINOR_VERSION_CURRENT = IPT_BUFFER_MINOR_VERSION_V0;

  IPT_TRACE_VERSION_V1 = 1;
  IPT_TRACE_VERSION_CURRENT = IPT_TRACE_VERSION_V1;

type

  IPT_MATCH_SETTINGS = (
    ipt_match_by_any_app,
    ipt_match_by_image_file_name,
    ipt_match_by_any_package,
    ipt_match_by_package_name
    );

  PIPT_MATCH_SETTINGS = ^IPT_MATCH_SETTINGS;

  IPT_MODE_SETTINGS = (
    ipt_ctl_user_mode_only,
    ipt_ctl_kernel_mode_only,
    ipt_ctl_user_and_kernel_mode,

    ipt_reg_user_mode_only,
    ipt_reg_kernel_mode_only,
    ipt_reg_user_and_kernel_mode
    );
  PIPT_MODE_SETTINGS = ^IPT_MODE_SETTINGS;

  IPT_TIMING_SETTINGS = (
    ipt_no_timing_packets,
    ipt_enable_mtc_packets,
    ipt_enable_cyc_packets
    );

  IPT_FILTER_RANGE_SETTINGS = (
    ipt_filter_range_disable,
    ipt_filter_range_ip,
    ipt_filter_range_trace_stop
    );

  IPT_OPTIONS = record
    case boolean of
      False: (flags: bitpacked record
          OptionVersion: 0..15;
          timing_settings: 0..15;
          mtc_frequency: 0..15;
          cyc_threshold: 0..15;
          topa_pages_pow2: 0..15;
          match_settings: 0..7;
          Inherit: 0..1;
          mode_settings: 0..15;
          end);
      True: (as_ulong_long: QWORD);
  end;

  PIPT_OPTIONS = ^IPT_OPTIONS;

  {$if sizeof(IPT_OPTIONS)<>8}
  {$error invalid size of IPT_OPTIONS}
  {$endif}

  IPT_TRACE_DATA = record
    trace_version: word;
    valid_trace: word;
    TraceSize: DWORD;
    trace_data: array [0..0] of byte;
  end;
  PIPT_TRACE_DATA = ^IPT_TRACE_DATA;

  IPT_TRACE_HEADER = record
    ThreadId: QWORD;
    timing_settings: IPT_TIMING_SETTINGS;
    mtc_frequency: DWORD;
    frequency_to_tsc_ratio: DWORD;
    ring_buffer_offset: DWORD;
    TraceSize: DWORD;
    Trace: array [0..0] of byte;
  end;
  PIPT_TRACE_HEADER = ^IPT_TRACE_HEADER;

  IPT_INPUT_TYPE = (
    ipt_invalid = -1,
    ipt_get_trace_version = 0,
    ipt_get_process_trace_size,
    ipt_get_process_trace,
    ipt_start_core_tracing,
    ipt_register_extended_image_for_tracing,
    ipt_start_process_trace,
    ipt_stop_process_trace,
    ipt_pause_thread_trace,
    ipt_resume_thread_trace,
    ipt_query_process_trace,
    ipt_query_core_trace,

    ipt_stop_trace_on_each_core = 12,
    ipt_configure_thread_address_filter_range,
    ipt_query_thread_address_filter_range,
    ipt_query_thread_trace_stop_range_entered
    );

  IPT_BUFFER_VERSION = record
    buffer_major_version: DWORD;
    buffer_minor_version: DWORD;
  end;
  PIPT_BUFFER_VERSION = ^IPT_BUFFER_VERSION;

  IPT_INPUT_BUFFER = record
    buffer_major_version: DWORD;
    buffer_minor_version: DWORD;
    inputType: IPT_INPUT_TYPE;
    case IPT_INPUT_TYPE of
      ipt_get_process_trace_size: (get_process_ipt_trace_size: record
          trace_version: USHORT;
          ProcessHandle: ULONG64;
          end);

      ipt_get_process_trace: (get_process_ipt_trace: record
          trace_version: USHORT;
          ProcessHandle: ULONG64;
          end);

      ipt_start_core_tracing: (start_core_ipt_tracing: record
          Options: IPT_OPTIONS;
          number_of_tries: ULONG;
          trace_duration_in_seconds: ULONG;
          end);

      ipt_register_extended_image_for_tracing: (register_extended_image_for_ipt_tracing: record
          Options: IPT_OPTIONS;
          number_of_tries: ULONG;
          trace_duration_in_seconds: ULONG;
          image_path_length: USHORT;
          filtered_path_length: USHORT;
          ImageName: array [0..0] of WCHAR;
          end);

      ipt_start_process_trace: (start_process_ipt_trace: record
          ProcessHandle: ULONG64;
          Options: IPT_OPTIONS;
          end);

      ipt_stop_process_trace: (stop_process_ipt_trace: record
          ProcessHandle: ULONG64;
          end);

      ipt_pause_thread_trace: (pause_thread_ipt_trace: record
          ThreadHandle: ULONG64;
          end);

      ipt_resume_thread_trace: (resume_thread_ipt_trace: record
          ThreadHandle: ULONG64;
          end);

      ipt_query_process_trace: (query_process_ipt_trace: record
          ProcessHandle: ULONG64;
          end);

      ipt_configure_thread_address_filter_range: (configure_thread_address_filter_range: record
          ThreadHandle: ULONG64;
          RangeIndex: ULONG;
          range_config: ULONG;
          StartAddress: ULONG64;
          EndAddress: ULONG64;
          end);

      ipt_query_thread_address_filter_range: (query_thread_address_filter_range: record
          ThreadHandle: ULONG64;
          RangeIndex: ULONG;
          end);

      ipt_query_thread_trace_stop_range_entered: (query_thread_trace_stop_range_entered: record
          ThreadHandle: ULONG64;
          end);
  end;

  PIPT_INPUT_BUFFER = ^IPT_INPUT_BUFFER;

  {$if sizeof(IPT_INPUT_BUFFER)<>$30}
  {$error invalid size of IPT_INPUT_BUFFER}
  {$endif}

  IPT_OUTPUT_BUFFER = record
    case integer of
      0: (get_buffer_major_version: record
          version: IPT_BUFFER_VERSION;
          end);

      2: (get_trace_version: record
          trace_version: USHORT;
          end);

      3: (get_trace_size: record
          trace_version: USHORT;
          TraceSize: QWORD;
          end);

      4: (get_trace: record
          Data: IPT_TRACE_DATA;
          end);

      5: (pause_trace: record
          OldState: BOOL;
          end);

      6: (resume_trace: record
          OldState: BOOL;
          end);

      7: (query_process_trace: record
          Options: IPT_OPTIONS;
          end);

      8: (query_core_trace: record
          Options: IPT_OPTIONS;
          end);

      9: (query_thread_address_filter_range: record
          range_config: ULONG;
          StartAddress: ULONG64;
          EndAddress: ULONG64;
          end);

      10: (query_thread_trace_stop_range_entered: record
          TraceStopRangeEntered: boolean;
          end);
  end;

  PIPT_OUTPUT_BUFFER = ^IPT_OUTPUT_BUFFER;

  {$if sizeof(IPT_OUTPUT_BUFFER)<>$18}
  {$error invalid size of IPT_OUTPUT_BUFFER}
  {$endif}

  {$ifdef windows}

const
  FILE_ANY_ACCESS      =           0;
  FILE_GENERIC_READ    =           STANDARD_RIGHTS_READ or FILE_READ_DATA or FILE_READ_ATTRIBUTES or FILE_READ_EA or SYNCHRONIZE;
  METHOD_BUFFERED      =           0;
  METHOD_IN_DIRECT     =           1;
  METHOD_OUT_DIRECT    =           2;
  METHOD_NEITHER       =           3;
  FILE_DEVICE_UNKNOWN  =           $00000022;

  IOCTL_IPT_REQUEST = ((FILE_DEVICE_UNKNOWN) shl 16) or ((FILE_ANY_ACCESS) shl 14) or ((1) shl 2) or (METHOD_BUFFERED);
  IOCTL_IPT_READ_TRACE = ((FILE_DEVICE_UNKNOWN) shl 16) or ((FILE_ANY_ACCESS) shl 14) or ((1) shl 2) or (METHOD_OUT_DIRECT);

procedure initialize_ipt_buffer(out input: IPT_INPUT_BUFFER;  InputType: IPT_INPUT_TYPE);
function open_ipt_device(out h: THandle): boolean;
function get_ipt_buffer_version(out pdw_buffer_major_version: DWORD): boolean;
function get_ipt_trace_version(out pw_trace_version: WORD): boolean;

function get_process_ipt_trace_size(hProcess: THandle; out dw_trace_size: DWORD): boolean;
function get_process_ipt_trace(hProcess: THandle; pTrace: PIPT_TRACE_DATA; dw_trace_size: DWORD): boolean;

function start_process_ipt_tracing(hProcess: THandle; ull_options: IPT_OPTIONS): boolean;
function stop_process_ipt_tracing(hProcess: THandle): boolean;

function pause_thread_ipt_tracing(hThread: THandle; out r: BOOLEAN): boolean;
function resume_thread_ipt_tracing(hThread: THandle; out r: BOOLEAN): boolean;

function configure_thread_address_filter_range(hThread: THandle; dw_range_index: DWORD; dw_range_config: IPT_FILTER_RANGE_SETTINGS; ull_start_address: QWORD; ull_end_address: QWORD): boolean;
function query_thread_address_filter_range(hThread: THandle; dw_range_index: DWORD; out dw_range_config: IPT_FILTER_RANGE_SETTINGS; out ull_start_address: QWORD; out ull_end_address: QWORD): boolean;
  {$endif}

implementation

{$ifdef windows}
procedure initialize_ipt_buffer(out input: IPT_INPUT_BUFFER;  InputType: IPT_INPUT_TYPE);
begin
  zeromemory(@input, sizeof(input));
  input.buffer_major_version:=IPT_BUFFER_MAJOR_VERSION_CURRENT;
  input.buffer_minor_version:=IPT_BUFFER_MINOR_VERSION_CURRENT;
  input.InputType:=InputType;
end;

var has_enabled_ipt_service: boolean=false;
function open_ipt_device(out h: THandle): boolean;
var
  hSCManager: THandle;
  hService: THandle;
begin
  if not has_enabled_ipt_service then
  begin
    hSCManager := OpenSCManager(nil, nil, GENERIC_READ or GENERIC_WRITE);
    if (hSCManager<>0) and (hSCManager<>INVALID_HANDLE_VALUE) then
    begin
      hService := OpenServiceW(hSCManager, pwidechar('IPT'), SERVICE_START);

      if (hService<>0) and (hService<>INVALID_HANDLE_VALUE) then
      begin
        StartService(hService,0,nil);
        CloseServiceHandle(hservice);
      end;

      CloseServiceHandle(hSCManager);
    end;
    has_enabled_ipt_service:=true;
  end;

  h:=CreateFileW('\??\IPT', FILE_GENERIC_READ,
                               FILE_SHARE_READ,
                               nil,
                               OPEN_EXISTING,
                               FILE_ATTRIBUTE_NORMAL or
                               FILE_FLAG_SEQUENTIAL_SCAN or
                               FILE_FLAG_NO_BUFFERING,
                               0);

  exit((h<>0) and (h<>INVALID_HANDLE_VALUE));
end;

function get_ipt_buffer_version(out pdw_buffer_major_version: DWORD): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;
  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_invalid);

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(IPT_BUFFER_VERSION),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    if result then
      pdw_buffer_major_version := outputBuffer.get_buffer_major_version.version.buffer_major_version;

    closehandle(h_ipt);
  end;
end;

function get_ipt_trace_version(out pw_trace_version: WORD): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;
  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_get_trace_version);

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    if result then
      pw_trace_version := outputBuffer.get_trace_version.trace_version;

    closehandle(h_ipt);
  end;
end;

function get_process_ipt_trace_size(hProcess: THandle; out dw_trace_size: DWORD): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;
  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_get_process_trace_size);
    inputBuffer.get_process_ipt_trace_size.trace_version:=IPT_TRACE_VERSION_CURRENT;
    inputBuffer.get_process_ipt_trace_size.ProcessHandle:=hProcess;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    if result then
    begin
      dw_trace_size := outputBuffer.get_trace_size.TraceSize;
      if outputBuffer.get_trace_size.TraceSize>$ffffffff then result:=false;
    end;

    closehandle(h_ipt);
  end;
end;

function get_process_ipt_trace(hProcess: THandle; pTrace: PIPT_TRACE_DATA; dw_trace_size: DWORD): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;

  br: dword;
begin
  result:=false;
  if dw_trace_size<8 then exit;

  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_get_process_trace);
    inputBuffer.get_process_ipt_trace.trace_version:=IPT_TRACE_VERSION_CURRENT;
    inputBuffer.get_process_ipt_trace.ProcessHandle:=hProcess;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_READ_TRACE,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            pTrace,
                            dw_trace_size,
                            br,
                            nil);

    closehandle(h_ipt);
  end;
end;

function start_process_ipt_tracing(hProcess: THandle; ull_options: IPT_OPTIONS): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;

  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_start_process_trace);
    inputBuffer.start_process_ipt_trace.Options:=ull_options;
    inputBuffer.start_process_ipt_trace.ProcessHandle:=hProcess;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    closehandle(h_ipt);
  end;
end;

function stop_process_ipt_tracing(hProcess: THandle): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;

  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_stop_process_trace);
    inputBuffer.stop_process_ipt_trace.ProcessHandle:=hProcess;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    closehandle(h_ipt);
  end;
end;

function pause_thread_ipt_tracing(hThread: THandle; out r: BOOLEAN): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;

  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_pause_thread_trace);
    inputBuffer.pause_thread_ipt_trace.ThreadHandle:=hThread;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    if result then
      r:=outputBuffer.pause_trace.OldState;

    closehandle(h_ipt);
  end;
end;

function resume_thread_ipt_tracing(hThread: THandle; out r: BOOLEAN): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;

  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_resume_thread_trace);
    inputBuffer.resume_thread_ipt_trace.ThreadHandle:=hThread;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    if result then
      r:=outputBuffer.resume_trace.OldState;

    closehandle(h_ipt);
  end;
end;

function configure_thread_address_filter_range(hThread: THandle; dw_range_index: DWORD; dw_range_config: IPT_FILTER_RANGE_SETTINGS; ull_start_address: QWORD; ull_end_address: QWORD): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;

  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_configure_thread_address_filter_range);
    inputBuffer.configure_thread_address_filter_range.ThreadHandle:=hThread;
    inputBuffer.configure_thread_address_filter_range.RangeIndex:=dw_range_index;
    inputBuffer.configure_thread_address_filter_range.range_config:=integer(dw_range_config);
    inputBuffer.configure_thread_address_filter_range.StartAddress:=ull_start_address;
    inputBuffer.configure_thread_address_filter_range.EndAddress:=ull_end_address;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    closehandle(h_ipt);
  end;
end;

function query_thread_address_filter_range(hThread: THandle; dw_range_index: DWORD; out dw_range_config: IPT_FILTER_RANGE_SETTINGS; out ull_start_address: QWORD; out ull_end_address: QWORD): boolean;
var h_ipt: THandle;
  inputBuffer: IPT_INPUT_BUFFER;
  outputBuffer: IPT_OUTPUT_BUFFER;

  br: dword;
begin
  result:=false;

  if open_ipt_device(h_ipt) then
  begin
    initialize_ipt_buffer(inputBuffer, ipt_query_thread_address_filter_range);
    inputBuffer.query_thread_address_filter_range.ThreadHandle:=hThread;
    inputBuffer.query_thread_address_filter_range.RangeIndex:=dw_range_index;

    result:=DeviceIoControl(h_ipt,
                            IOCTL_IPT_REQUEST,
                            @inputBuffer,
                            sizeof(inputBuffer),
                            @outputBuffer,
                            sizeof(outputBuffer),
                            br,
                            nil);

    if result then
    begin
      dw_range_config:=IPT_FILTER_RANGE_SETTINGS(outputBuffer.query_thread_address_filter_range.range_config);
      ull_start_address:=outputBuffer.query_thread_address_filter_range.StartAddress;
      ull_end_address:=outputBuffer.query_thread_address_filter_range.EndAddress;
    end;

    closehandle(h_ipt);
  end;
end;

{$endif}

finalization

end.
