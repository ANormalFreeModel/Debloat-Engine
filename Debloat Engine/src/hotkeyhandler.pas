unit HotkeyHandler;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, machotkeys,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}

  LCLType, LCLIntf, Classes, SysUtils, SyncObjs, CEFuncProc, Messages, genericHotkey, Math,
  commonTypeDefs;

type
  thotkeyitem = record
    {$ifdef darwin}
  machk: pointer;
    {$endif}
    keys: t_key_combo;
    windowtonotify: thandle;
    id: integer;
    memrechotkey: pointer;
    genericHotkey: t_generic_hotkey;

    fu_modifiers: word;
    uVirtKey: word;
    handler2: boolean;
    lastactivate: dword;
    delay_between_activate: integer;
  end;

type
  p_hotkey_item = ^THotkeyItem;

  t_hotkey_thread_state = (hts_active = 0, hts_memrec_only = 1, hts_no_memrec = 2, htsDisabled = 3);

  Thotkeythread = class(tthread)
  private
    memrechk: pointer;
    generichk: t_generic_hotkey;
    fstate: t_hotkey_thread_state;

    mainformhotkey2command: integer;

    procedure memrechotkey;
    procedure memrechotkeydisable;
    procedure handle_generic_hotkey;
    procedure mainformhotkey2;
  public
    suspended: boolean;
    hotkeylist: array of thotkeyitem;
    procedure Execute; override;
    constructor Create(suspended: boolean);
  published
    property state: t_hotkey_thread_state read fState write fState;
  end;

function RegisterHotKey(hWnd: HWND; id: integer; fsModifiers, vk: UINT): BOOL; stdcall;
function register_hot_key2(hWnd: HWND; id: integer; keys: t_key_combo;
  memrechotkey: pointer = nil; genericHotkey: t_generic_hotkey = nil): boolean;
function UnregisterHotKey(hWnd: HWND; id: integer): BOOL; stdcall;
function unregister_address_hotkey(memrechotkey: pointer): boolean;
function unregister_generic_hotkey(generichotkey: t_generic_hotkey): boolean;
function get_generic_hotkey_key_item(generichotkey: t_generic_hotkey): p_hotkey_item;

function get_key_combo_length(keycombo: t_key_combo): integer;
function check_key_combo(keycombo: t_key_combo; nocache: boolean = False): boolean;
procedure convert_old_hotkey_to_key_combo(fsModifiers, vk: uint; var k: t_key_combo);
procedure clear_hotkeylist;
procedure suspend_hotkey_handler;
procedure resume_hotkey_handler;
procedure hotkey_target_window_handle_changed(oldhandle, newhandle: thandle);

function is_key_pressed(key: integer; nocache: boolean = False): boolean;

procedure initialize_hotkey_handler;

var
  hotkeythread: THotkeythread;
  cs_keys: TCriticalSection;

  hotkey_poll_interval: integer = 100;
  hotkey_idletime: integer = 100;

const
  WM_HOTKEY2 = $8000;

implementation

uses MemoryRecordUnit, {$ifdef windows}xinput,winsapi,{$endif} MainUnit;

type
  tkeystate = (ks_undefined = 0, ks_pressed = 1, ks_notpressed = 2);

var
  keystate: array [0..255] of tkeystate;
  ks_cs: TCriticalSection;
{$ifdef windows}
    controller_state: XINPUT_STATE;
{$endif}

function is_key_pressed(key: integer; nocache: boolean = False): boolean;
var
  ks: dword;
  sks: short;
begin
  Result := False;
  if key > 255 then
  begin

    {$ifdef windows}
    if (key>=VK_PAD_A) and (key<=VK_PAD_RTHUMB_DOWNLEFT) then
    begin

      if init_xinput then
      begin
        if controller_state.dw_packet_number=0 then
          if x_input_get_state(0, controller_state)<>0 then exit;

        case key of
          VK_PAD_A: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_A)>0);
          VK_PAD_B: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_B)>0);
          VK_PAD_X: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_X)>0);
          VK_PAD_Y: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_Y)>0);

          VK_PAD_RSHOULDER: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_RIGHT_SHOULDER)>0);
          VK_PAD_LSHOULDER: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_LEFT_SHOULDER)>0);

          VK_PAD_LTRIGGER: exit(controller_state.Gamepad.b_left_trigger>40);
          VK_PAD_RTRIGGER: exit(controller_state.Gamepad.b_right_trigger>40);

          VK_PAD_DPAD_UP: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_UP)>0);
          VK_PAD_DPAD_DOWN: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_DOWN)>0);
          VK_PAD_DPAD_LEFT: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_LEFT)>0);
          VK_PAD_DPAD_RIGHT: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_RIGHT)>0);

          VK_PAD_START: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_START)>0);
          VK_PAD_BACK: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_BACK)>0);

          VK_PAD_LTHUMB_PRESS: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_LEFT_THUMB)>0);
          VK_PAD_RTHUMB_PRESS: exit((controller_state.Gamepad.wButtons and XINPUT_GAMEPAD_RIGHT_THUMB)>0);

          VK_PAD_LTHUMB_UP: exit(controller_state.Gamepad.s_thumb_ly>20000);
          VK_PAD_LTHUMB_DOWN: exit(controller_state.Gamepad.s_thumb_ly<-20000);
          VK_PAD_LTHUMB_RIGHT: exit(controller_state.Gamepad.s_thumb_lx>20000);
          VK_PAD_LTHUMB_LEFT: exit(controller_state.Gamepad.s_thumb_lx<-20000);

          VK_PAD_LTHUMB_UPLEFT: exit((controller_state.Gamepad.s_thumb_ly>20000) and (controller_state.Gamepad.s_thumb_lx<-20000));
          VK_PAD_LTHUMB_UPRIGHT: exit((controller_state.Gamepad.s_thumb_ly>20000) and (controller_state.Gamepad.s_thumb_lx>20000));
          VK_PAD_LTHUMB_DOWNRIGHT: exit((controller_state.Gamepad.s_thumb_ly<-20000) and (controller_state.Gamepad.s_thumb_lx>20000));
          VK_PAD_LTHUMB_DOWNLEFT: exit((controller_state.Gamepad.s_thumb_ly<-20000) and (controller_state.Gamepad.s_thumb_lx<-20000));

          VK_PAD_RTHUMB_UP: exit(controller_state.Gamepad.s_thumb_ry>20000);
          VK_PAD_RTHUMB_DOWN: exit(controller_state.Gamepad.s_thumb_ry<-20000);
          VK_PAD_RTHUMB_RIGHT: exit(controller_state.Gamepad.s_thumb_rx>20000);
          VK_PAD_RTHUMB_LEFT: exit(controller_state.Gamepad.s_thumb_rx<-20000);

          VK_PAD_RTHUMB_UPLEFT: exit((controller_state.Gamepad.s_thumb_ry>20000) and (controller_state.Gamepad.s_thumb_rx<-20000));
          VK_PAD_RTHUMB_UPRIGHT: exit((controller_state.Gamepad.s_thumb_ry>20000) and (controller_state.Gamepad.s_thumb_rx>20000));
          VK_PAD_RTHUMB_DOWNRIGHT: exit((controller_state.Gamepad.s_thumb_ry<-20000) and (controller_state.Gamepad.s_thumb_rx>20000));
          VK_PAD_RTHUMB_DOWNLEFT: exit((controller_state.Gamepad.s_thumb_ry<-20000) and (controller_state.Gamepad.s_thumb_rx<-20000));

        end;
      end;
    end
    else
    {$endif}
    Result := ((word(getasynckeystate(key)) shr 15) and 1) = 1;
    exit;
  end;

  sks := 0;
  ks_cs.enter;
  if keystate[key] = ks_undefined then
  begin

    sks := getasynckeystate(longint(key));

    if ((sks and 1) = 1) then
    begin

      keystate[key] := ks_pressed;
    end
    else
    begin
      if ((sks shr 15) and 1) = 1 then
      begin

        keystate[key] := ks_pressed;
      end
      else
      begin

        keystate[key] := ks_notpressed;
      end;
    end;
  end;

  Result := keystate[key] = ks_pressed;

  if nocache and (not Result) then
  begin

    if sks <> 0 then
      Result := (sks and $8001) <> 0;

    if Result then exit;

    sks := GetAsyncKeyState(longint(key));
    Result := (sks and $8001) <> 0;

    if not Result then
    begin
      sks := GetKeyState(key);
      Result := (sks and $8001) <> 0;
      if not Result then
      begin
        beep;
      end;
    end;
  end;

  ks_cs.Leave;
end;

procedure clearkeystate;
var
  i: integer;
begin
  ks_cs.enter;
  zeromemory(@keystate[0], 256 * sizeof(tkeystate));
  for i := 0 to 255 do
    getasynckeystate(i);

  {$ifdef windows}
  controller_state.dw_packet_number:=0;
  {$endif}
  ks_cs.leave;
end;

procedure hotkey_target_window_handle_changed(oldhandle, newhandle: thandle);
var
  i: integer;
begin
  cs_keys.Enter;
  try
    for i := 0 to length(hotkeythread.hotkeylist) - 1 do
      if hotkeythread.hotkeylist[i].windowtonotify = oldhandle then
        hotkeythread.hotkeylist[i].windowtonotify := newhandle;
  finally
    cs_keys.Leave;
  end;
end;

var
  presuspendstate: t_hotkey_thread_state;

procedure suspend_hotkey_handler;
begin
  if hotkeythread <> nil then
  begin
    presuspendstate := hotkeythread.state;
    hotkeythread.state := htsDisabled;
  end;
end;

procedure resume_hotkey_handler;
begin
  if hotkeythread <> nil then
    hotkeythread.state := presuspendstate;
end;

procedure clear_hotkeylist;
begin
  cs_keys.Enter;

  setlength(hotkeythread.hotkeylist, 0);

  cs_keys.Leave;
end;

function get_key_combo_length(keycombo: t_key_combo): integer;
var
  i: integer;
begin
  Result := 0;
  for i := 0 to length(keycombo) - 1 do
    if keycombo[i] <> 0 then
      Inc(Result);
end;

function check_key_combo(keycombo: t_key_combo; nocache: boolean = False): boolean;
var
  i: integer;
begin
  Result := False;

  if keycombo[0] <> 0 then
  begin
    Result := True;

    for i := 0 to length(keycombo) - 1 do
    begin
      if (keycombo[i] = 0) then exit;

      if not is_key_pressed(keycombo[i], nocache) then
      begin

        Result := False;
        exit;
      end;

    end;

  end;

end;

{$ifdef darwin}
procedure mac_hotkey_call_back_original(sender: TObject; param: pointer);
begin
  if (hotkeythread<>nil) and (not (hotkeythread.state in [hts_active,hts_no_memrec])) then exit;

  mainform.hotkey2(integer(param));
end;
{$endif}

{$ifdef darwin}
procedure mac_hotkey_call_back_mem_rec_hotkey(sender: TObject; param: pointer);
begin
  if (hotkeythread<>nil) and (not (hotkeythread.state in [hts_active,hts_memrec_only])) then exit;

  t_memory_record_hotkey(param).do_hotkey;
end;
{$endif}

{$ifdef darwin}
procedure mac_hotkey_call_back_generic_hotkey(sender: TObject; param: pointer);
begin
  if (hotkeythread<>nil) and (not (hotkeythread.state in [hts_active,hts_no_memrec])) then exit;

  if assigned(t_generic_hotkey(param).onNotify) then
    t_generic_hotkey(param).onNotify(tobject(param));
end;
{$endif}

function RegisterHotKey(hWnd: HWND; id: integer; fsModifiers, vk: UINT): BOOL; stdcall;
  {$ifdef darwin}
var
  keys: t_key_combo;
  hk: pointer;
  {$endif}
begin
  {$ifdef darwin}
  outputdebugstring('RegisterHotKey Old. Modifiers='+inttohex(fsModifiers,2)+' vk='+inttohex(vk,2));
  convert_old_hotkey_to_key_combo(fsModifiers, vk, keys);
  hk:=RegisterHotkeyMac(keys,mac_hotkey_call_back_original,pointer(id));
  if hk=nil then exit(false);
  {$endif}

  cs_keys.Enter;
  try
    setlength(hotkeythread.hotkeylist, length(hotkeythread.hotkeylist) + 1);
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].windowtonotify := hWnd;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].id := id;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].fu_modifiers := fsmodifiers;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].uVirtKey := vk;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].handler2 := False;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].delay_between_activate := 0;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].memrechotkey := nil;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].generichotkey := nil;

    convert_old_hotkey_to_key_combo(fsModifiers, vk,
      hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].keys);

    {$ifdef darwin}
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist)-1].machk:=hk;
    {$endif}

    Result := True;
  finally
    cs_keys.Leave;
  end;
end;

function register_hot_key2(hWnd: HWND; id: integer; keys: t_key_combo;
  memrechotkey: pointer = nil; genericHotkey: t_generic_hotkey = nil): boolean;
  {$ifdef darwin}
var
  hk: pointer;
  {$endif}
begin

  {$ifdef darwin}
  if keys[0]=0 then
    outputdebugstring('RegisterHotKey2 called with empty hotkey');

  outputdebugstring('RegisterHotKey2');
  if (memrechotkey=nil) and (generichotkey=nil) then
  begin
    outputdebugstring('old hotkey');
    hk:=RegisterHotkeyMac(keys,mac_hotkey_call_back_original,pointer(id))
  end
  else
  begin
    outputdebugstring('new hotkey');
    if memrechotkey<>nil then
    begin
      outputdebugstring('memrechotkey');
      hk:=RegisterHotkeyMac(keys,mac_hotkey_call_back_mem_rec_hotkey,memrechotkey)
    end
    else
    begin
      outputdebugstring('generichotkey');
      hk:=RegisterHotkeyMac(keys,mac_hotkey_call_back_generic_hotkey,generichotkey);
    end;
  end;
  {$endif}

  cs_keys.Enter;
  try
    check_key_combo(keys);

    setlength(hotkeythread.hotkeylist, length(hotkeythread.hotkeylist) + 1);
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].windowtonotify := hWnd;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].keys := keys;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].id := id;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].fu_modifiers := 0;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].uVirtKey := 0;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].handler2 := True;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].delay_between_activate := 0;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].memrechotkey := memrechotkey;
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist) - 1].generichotkey := genericHotkey;
    {$ifdef darwin}
    hotkeythread.hotkeylist[length(hotkeythread.hotkeylist)-1].machk:=hk;
    {$endif}

    Result := True;
  finally
    cs_keys.Leave;
  end;
end;

procedure convert_old_hotkey_to_key_combo(fsModifiers, vk: uint; var k: t_key_combo);
var
  i: integer;
begin
  k[0] := vk;
  i := 1;

  if (fsModifiers and MOD_CONTROL) > 0 then
  begin
    k[i] := vk_control;
    Inc(i);
  end;

  if (fsModifiers and MOD_ALT) > 0 then
  begin
    k[i] := vk_menu;
    Inc(i);
  end;

  if (fsModifiers and MOD_SHIFT) > 0 then
  begin
    k[i] := vk_shift;
    Inc(i);
  end;

  k[i] := 0;
end;

function get_generic_hotkey_key_item(generichotkey: t_generic_hotkey): p_hotkey_item;
var
  i: integer;
begin
  Result := nil;
  for i := 0 to length(hotkeythread.hotkeylist) - 1 do
  begin
    if hotkeythread.hotkeylist[i].genericHotkey = genericHotkey then
    begin

      Result := @hotkeythread.hotkeylist[i];
      exit;
    end;
  end;
end;

function unregister_generic_hotkey(generichotkey: t_generic_hotkey): boolean;
var
  i, j: integer;
begin
  Result := False;

  cs_keys.enter;
  try
    for i := 0 to length(hotkeythread.hotkeylist) - 1 do
    begin
      if hotkeythread.hotkeylist[i].genericHotkey = genericHotkey then
      begin

        {$ifdef darwin}
        UnregisterHotkeyMac(hotkeythread.hotkeylist[i].machk);
        {$endif}

        for j := i to length(hotkeythread.hotkeylist) - 2 do
          hotkeythread.hotkeylist[j] := hotkeythread.hotkeylist[j + 1];

        setlength(hotkeythread.hotkeylist, length(hotkeythread.hotkeylist) - 1);
        Result := True;
        exit;
      end;
    end;
  finally
    cs_keys.Leave;
  end;
end;

function unregister_address_hotkey(memrechotkey: pointer): boolean;
var
  i, j: integer;
begin
  Result := False;

  cs_keys.enter;
  try
    for i := 0 to length(hotkeythread.hotkeylist) - 1 do
    begin
      if hotkeythread.hotkeylist[i].memrechotkey = memrechotkey then
      begin

        {$ifdef darwin}
        UnregisterHotkeyMac(hotkeythread.hotkeylist[i].machk);
        {$endif}

        for j := i to length(hotkeythread.hotkeylist) - 2 do
          hotkeythread.hotkeylist[j] := hotkeythread.hotkeylist[j + 1];

        setlength(hotkeythread.hotkeylist, length(hotkeythread.hotkeylist) - 1);
        Result := True;
        exit;
      end;
    end;
  finally
    cs_keys.Leave;
  end;
end;

function UnregisterHotKey(hWnd: HWND; id: integer): BOOL; stdcall;
var
  i, j: integer;
begin
  Result := False;

  cs_keys.Enter;
  try
    for i := 0 to length(hotkeythread.hotkeylist) - 1 do
    begin
      if (hotkeythread.hotkeylist[i].windowtonotify = hwnd) and
        (hotkeythread.hotkeylist[i].id = id) then
      begin
        {$ifdef darwin}
        UnregisterHotkeyMac(hotkeythread.hotkeylist[i].machk);
        {$endif}

        for j := i to length(hotkeythread.hotkeylist) - 2 do
          hotkeythread.hotkeylist[j] := hotkeythread.hotkeylist[j + 1];

        setlength(hotkeythread.hotkeylist, length(hotkeythread.hotkeylist) - 1);
        Result := True;
        exit;
      end;
    end;

    {$ifdef windows}
    result:=windows.UnregisterHotKey(hWnd,id)
    {$endif}

  finally
    cs_keys.Leave;
  end;
end;

constructor THotkeyThread.Create(suspended: boolean);
begin

  inherited Create(suspended);
end;

procedure Thotkeythread.memrechotkey;
begin

  t_memory_record_hotkey(memrechk).do_hotkey;
end;

procedure Thotkeythread.memrechotkeydisable;
begin

  t_memory_record_hotkey(memrechk).do_hotkey_disable;
end;

procedure Thotkeythread.handle_generic_hotkey;
begin
  if assigned(generichk.onNotify) then
    generichk.onNotify(generichk);
end;

procedure THotkeythread.mainformhotkey2;
begin
  mainform.hotkey2(mainformhotkey2command);
end;

procedure THotkeyThread.Execute;
type
  t_active_hotkey_data = record
    hotkeylist_item: p_hotkey_item;
    keycount: integer;
  end;
  p_active_hotkey_data = ^t_active_hotkey_data;
var
  i: integer;
  a, b, c: dword;

  active_hotkey_list: TList;
  max_active_key_count: integer;

  temp_hotkey: p_active_hotkey_data;

  handeit: boolean;
begin
  active_hotkey_list := TList.Create;
  while not terminated do
  begin
    {$ifdef darwin}

    if loadMacHotkeyFunctions then
    begin
      sleep(1000);
      continue;
    end;

    {$endif}
    try
      cs_keys.Enter;
      try

        max_active_key_count := 0;
        for i := 0 to length(hotkeylist) - 1 do
        begin
          if ((state in [hts_active, hts_memrec_only]) and
            (hotkeylist[i].memrechotkey <> nil) and t_memory_record_hotkey(
            hotkeylist[i].memrechotkey).Active and
            (check_key_combo(t_memory_record_hotkey(hotkeylist[i].memrechotkey).keys))) or
            ((state in [hts_active, hts_no_memrec]) and (hotkeylist[i].genericHotkey <> nil) and
            (check_key_combo(t_generic_hotkey(hotkeylist[i].generichotkey).keys))) or
            ((state in [hts_active, hts_no_memrec]) and
            ((hotkeylist[i].memrechotkey = nil) and (hotkeylist[i].generichotkey = nil)) and
            check_key_combo(hotkeylist[i].keys)) then
          begin

            temp_hotkey := getmem(sizeof(temp_hotkey));

            temp_hotkey.hotkeylist_item := @hotkeylist[i];
            if (hotkeylist[i].memrechotkey <> nil) then
              temp_hotkey.keycount :=
                get_key_combo_length(t_memory_record_hotkey(hotkeylist[i].memrechotkey).keys)
            else
            if (hotkeylist[i].genericHotkey <> nil) then
              temp_hotkey.keycount :=
                get_key_combo_length(t_generic_hotkey(hotkeylist[i].generichotkey).keys)
            else
              temp_hotkey.keycount := get_key_combo_length(hotkeylist[i].keys);

            max_active_key_count := max(max_active_key_count, temp_hotkey.keycount);

            active_hotkey_list.Add(temp_hotkey);

          end
          else
          begin
            hotkeylist[i].lastactivate := 0;
            if (hotkeylist[i].memrechotkey <> nil) and t_memory_record_hotkey(
              hotkeylist[i].memrechotkey).only_while_down and t_memory_record_hotkey(
              hotkeylist[i].memrechotkey).down then
            begin
              memrechk := hotkeylist[i].memrechotkey;
              synchronize(memrechotkeydisable);
            end;
          end;

        end;

        i := 0;
        while i < active_hotkey_list.Count do
        begin

          temp_hotkey := p_active_hotkey_data(active_hotkey_list[i]);
          if temp_hotkey.keycount = max_active_key_count then
          begin

            if ((temp_hotkey.hotkeylist_item.lastactivate + ifthen(
              temp_hotkey.hotkeylist_item.delay_between_activate > 0,
              temp_hotkey.hotkeylist_item.delay_between_activate, hotkey_idletime)) < GetTickCount) then
            begin
              a := temp_hotkey.hotkeylist_item.windowtonotify;
              b := temp_hotkey.hotkeylist_item.id;
              c := (temp_hotkey.hotkeylist_item.uVirtKey shl 16) +
                temp_hotkey.hotkeylist_item.fu_modifiers;

              temp_hotkey.hotkeylist_item.lastactivate := gettickcount;
              if temp_hotkey.hotkeylist_item.handler2 then
              begin

                if temp_hotkey.hotkeylist_item.memrechotkey <> nil then
                begin

                  memrechk := temp_hotkey.hotkeylist_item.memrechotkey;

                  cs_keys.leave;

                  Synchronize(memrechotkey);

                  cs_keys.enter;

                end
                else
                begin

                  if temp_hotkey.hotkeylist_item.generichotkey <> nil then
                  begin

                    generichk := temp_hotkey.hotkeylist_item.genericHotkey;
                    synchronize(handle_generic_hotkey);

                  end
                  else
                  begin

                    mainformhotkey2command := b;
                    synchronize(mainformhotkey2);

                  end;
                end;
                OutputDebugString('11');

              end
              {$ifdef windows}
              else
                sendmessage(a,WM_HOTKEY,b,c)
              {$endif}
              ;

              OutputDebugString('12');
            end;
          end;

          freememandnil(temp_hotkey);
          Inc(i);
        end;
        active_hotkey_list.Clear;

      finally
        cs_keys.Leave;
      end;

    except
    end;

    clearkeystate;

    sleep(hotkey_poll_interval);
  end;
end;

procedure initialize_hotkey_handler;
begin
  if hotkeythread = nil then
    hotkeythread := Thotkeythread.Create(False);
end;

initialization
  ks_cs := TCriticalSection.Create;
  clearkeystate;

  cs_keys := TCriticalSection.Create;

  initialize_hotkey_handler;

finalization
  if hotkeythread <> nil then
    hotkeythread.Terminate;

  cs_keys.Free;
end.
