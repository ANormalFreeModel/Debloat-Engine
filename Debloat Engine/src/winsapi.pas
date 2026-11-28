unit winsapi;

{$mode objfpc}{$H+}

interface

{$ifdef windows}

uses
  windows, Classes, SysUtils, ole2, variants, ActiveX, comobj;

function speak(s: widestring; wait_till_done: boolean=false): HRESULT; overload;
function speak(s: widestring; flags: dword): HRESULT; overload;

const
  clsid_sp_voice: TGUID = (D1:$96749377;D2:$3391;D3:$11D2;D4:($9e,$e3,$00,$c0,$4f,$79,$73,$96));

  SPF_DEFAULT	= 0;
          SPF_ASYNC	= ( 1 shl 0 );
          SPF_PURGEBEFORESPEAK	= ( 1 shl 1 );
          SPF_IS_FILENAME	= ( 1 shl 2 ) ;
          SPF_IS_XML	= ( 1 shl 3 ) ;
          SPF_IS_NOT_XML	= ( 1 shl 4 );
          SPF_PERSIST_XML	= ( 1 shl 5 );
          SPF_NLP_SPEAK_PUNC	= ( 1 shl 6 );
          SPF_PARSE_SAPI	= ( 1 shl 7 );
          SPF_PARSE_SSML	= ( 1 shl 8 );
          SPF_PARSE_AUTODETECT	= 0;
          SPF_NLP_MASK	= SPF_NLP_SPEAK_PUNC;
          SPF_PARSE_MASK	= ( SPF_PARSE_SAPI or SPF_PARSE_SSML );
          SPF_VOICE_MASK	= ( ( ( ( ( ( ( SPF_ASYNC or SPF_PURGEBEFORESPEAK )  or SPF_IS_FILENAME )  or SPF_IS_XML )  or SPF_IS_NOT_XML )  or SPF_NLP_MASK )  or SPF_PERSIST_XML )  or SPF_PARSE_MASK );
          SPF_UNUSED_FLAGS	= not SPF_VOICE_MASK;

type
  SPVPRIORITY=(SPVPRI_NORMAL=0, SPVPRI_ALERT=1, SPVPRI_OVER=2);
  SPEVENTENUM=(SPEI_UNDEFINED	= 0,
          SPEI_START_INPUT_STREAM	= 1,
          SPEI_END_INPUT_STREAM	= 2,
          SPEI_VOICE_CHANGE	= 3,
          SPEI_TTS_BOOKMARK	= 4,
          SPEI_WORD_BOUNDARY	= 5,
          SPEI_PHONEME	= 6,
          SPEI_SENTENCE_BOUNDARY	= 7,
          SPEI_VISEME	= 8,
          SPEI_TTS_AUDIO_LEVEL	= 9,
          SPEI_TTS_PRIVATE	= 15,
          SPEI_MIN_TTS	= 1,
          SPEI_MAX_TTS	= 15,
          SPEI_END_SR_STREAM	= 34,
          SPEI_SOUND_START	= 35,
          SPEI_SOUND_END	= 36,
          SPEI_PHRASE_START	= 37,
          SPEI_RECOGNITION	= 38,
          SPEI_HYPOTHESIS	= 39,
          SPEI_SR_BOOKMARK	= 40,
          SPEI_PROPERTY_NUM_CHANGE	= 41,
          SPEI_PROPERTY_STRING_CHANGE	= 42,
          SPEI_FALSE_RECOGNITION	= 43,
          SPEI_INTERFERENCE	= 44,
          SPEI_REQUEST_UI	= 45,
          SPEI_RECO_STATE_CHANGE	= 46,
          SPEI_ADAPTATION	= 47,
          SPEI_START_SR_STREAM	= 48,
          SPEI_RECO_OTHER_CONTEXT	= 49,
          SPEI_SR_AUDIO_LEVEL	= 50,
          SPEI_SR_RETAINEDAUDIO	= 51,
          SPEI_SR_PRIVATE	= 52,
          SPEI_ACTIVE_CATEGORY_CHANGED	= 53,
          SPEI_RESERVED5	= 54,
          SPEI_RESERVED6	= 55,
          SPEI_MIN_SR	= 34,
          SPEI_MAX_SR	= 55,
          SPEI_RESERVED1	= 30,
          SPEI_RESERVED2	= 33,
          SPEI_RESERVED3	= 63);

  SPEVENT=record
    e_event_id: WORD;
    el_param_type: WORD;
    ul_stream_num: ULONG;
    ull_audio_stream_offset: ULONGLONG;
    wParam: wParam;
    lParam: lParam;
  end;
  PSPEVENT=^SPEVENT;

  SPEVENTSOURCEINFO=record
    ull_event_interest: ULONGLONG;
    ull_queued_interest: ULONGLONG;
    ulCount: ULONG;
  end;
  PSPEVENTSOURCEINFO=^SPEVENTSOURCEINFO;

  SPVOICESTATUS = record
    ul_current_stream: ULONG;
    ul_last_stream_queued: ULONG;
    hr_last_result: HRESULT;
    dw_running_state: DWORD;
    ul_input_word_pos: ULONG;
    ul_input_word_len: ULONG;
    ul_input_sent_pos: ULONG;
    ul_input_sent_len: ULONG;
    l_bookmark_id: LONG;
    phoneme_id: WORD;
    viseme_id: WORD;
    dwReserved1: DWORD;
    dwReserved2: DWORD;
  end;

  SPNOTIFYCALLBACK=procedure(wParam: WPARAM; lParam: LPARAM); stdcall;

  i_sp_data_key = interface (IUnknown)
    ['{14056581-E16C-11D2-BB90-00C04F8EE6C0}']

  end;

  i_sp_object_token = interface (i_sp_data_key)
    ['{14056589-E16C-11D2-BB90-00C04F8EE6C0}']

  end;

  pi_sp_object_token = ^i_sp_object_token;

  i_sp_stream_format = interface(IStream)
    ['{BED530BE-2606-4F4D-A1C0-54C5CDA5566F}']
    function GetFormat(pguid_format_id: GUID; out pp_co_mem_wave_format_ex: TWAVEFORMATEX): HRESULT; stdcall;
  end;

  pi_sp_stream_format = ^i_sp_stream_format;

  i_sp_notify_sink = interface (IUnknown)
    ['{259684DC-37C3-11D2-9603-00C04F8EE628}']
    function Notify: HRESULT; stdcall;
  end;

  i_sp_notify_source = interface (IUnknown)
    ['{5EFF4AEF-8487-11D2-961C-00C04F8EE628}']
    function set_notify_sink(notify_sink: i_sp_notify_sink): HRESULT; stdcall;
    function set_notify_window_message(hWnd: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): HRESULT; stdcall;
    function set_notify_callback_function(pfnCallback: SPNOTIFYCALLBACK; wParam: WPARAM; lParam: LPARAM): HRESULT; stdcall;
    function set_notify_callback_interface(p_sp_callback: pointer; wParam: WPARAM; lParam: LPARAM): HRESULT; stdcall;
    function set_notify_win32_event: HRESULT; stdcall;
    function wait_for_notify_event(dwMilliseconds: DWORD): HRESULT; stdcall;
    function get_notify_event_handle: HANDLE; stdcall;
  end;

  i_sp_event_source = interface (i_sp_notify_source)
    ['{BE7A9CCE-5F9E-11D2-960F-00C04F8EE628}']
    function SetInterest(ull_event_interest: ULONGLONG; ull_queued_interest: ULONGLONG): HRESULT; stdcall;
    function GetEvents(ulCount: ULONG; p_event_array: PSPEVENT; out pul_fetched: ULONG): HRESULT; stdcall;
    function GetInfo(pInfo: PSPEVENTSOURCEINFO): HRESULT; stdcall;
  end;

  i_sp_voice = Interface (i_sp_event_source)
    ['{6C44DF74-72B9-4992-A1EC-EF996E0422D4}']
    function SetOutput(p_unk_output: IUnknown; f_allow_format_changes: BOOL): HRESULT; stdcall;
    function get_output_object_token(out pp_object_token: i_sp_object_token): HRESULT; stdcall;
    function GetOutputStream(out ppStream: i_sp_stream_format): HRESULT; stdcall;
    function Pause: HRESULT; stdcall;
    function Resume: HRESULT; stdcall;
    function SetVoice(pToken: i_sp_object_token): HRESULT; stdcall;
    function get_voice(out pToken: i_sp_object_token): HRESULT; stdcall;
    function Speak(pwcs: PWCHAR; dwFlags: DWORD; pul_stream_number: PULONG): HRESULT; stdcall;
    function speak_stream(pStream: IStream; dwFlags: DWORD; pul_stream_number: PULONG): HRESULT; stdcall;

    function GetStatus(out pStatus: SPVOICESTATUS; out ppsz_last_bookmark: pwchar): HRESULT; stdcall;
    function Skip(p_item_type: LPCWSTR; l_num_items: long; out ul_num_skipped: ULONG): HRESULT; stdcall;

    function SetPriority(e_priority: SPVPRIORITY): HRESULT; stdcall;
    function GetPriority(out e_priority: SPVPRIORITY): HRESULT; stdcall;

    function set_alert_boundary(e_priority: SPEVENTENUM): HRESULT; stdcall;
    function get_alert_boundary(out e_priority: SPEVENTENUM): HRESULT; stdcall;

    function SetRate(rate_adjust: long): HRESULT; stdcall;
    function get_rate(out rate_adjust: long): HRESULT; stdcall;

    function SetVolume(rate_adjust: USHORT): HRESULT; stdcall;
    function GetVolume(out rate_adjust: USHORT): HRESULT; stdcall;

    function wait_until_done(ms_timeout: ULONG): HRESULT; stdcall;
    function set_sync_speak_timeout(ms_timeout: ULONG): HRESULT; stdcall;
    function get_sync_speak_timeout(out ms_timeout: ULONG): HRESULT; stdcall;

    function speak_complete_event: HRESULT; stdcall;
    function is_ui_supported(psz_type_of_ui: LPCWSTR; pv_extra_data: pointer; cb_extra_data: ULONG; out fSupported: BOOL): HRESULT; stdcall;
    function display_ui(hwndParent: HWND; pszTitle: LPCWSTR; psz_type_of_ui: LPCWSTR; pv_extra_data: pointer; cb_extra_data: ULONG): HRESULT; stdcall;
  end;

{$endif}

implementation

{$ifdef windows}
var
  voice: i_sp_voice;
  novoice: boolean=false;

function speak(s: widestring; flags: dword): HRESULT;
var
  sn: ulong;
begin
  if not assigned(voice) then
  begin
    try
      voice:=CreateComObject(clsid_sp_voice) as i_sp_voice;
    except
      exit(-1);
    end;
  end;

  if assigned(voice) then
    result:=voice.Speak(pwchar(s), flags, nil);
end;

function speak(s: widestring; wait_till_done: boolean=false): HRESULT; overload;
var flags: dword;
begin
  flags:=SPF_PURGEBEFORESPEAK;
  if not wait_till_done then
    flags:=flags or SPF_ASYNC;

  result:=speak(s, flags);
end;

{$endif}

end.
