unit MainUnit2;

{$MODE Delphi}
{$MACRO ON}

interface

uses
  {$ifdef darwin}
     macport, macexceptiondebuggerinterface,
  {$endif}
  {$ifdef windows}
     windows,
  {$endif}
  Dialogs, Forms, Classes, LCLIntf, LCLProc, SysUtils, registry, ComCtrls, Menus,
  formsettingsunit, cefuncproc, AdvancedOptionsUnit, MemoryBrowserFormUnit,
  memscan, plugin, hotkeyhandler, frmProcessWatcherUnit, NewKernelHandler,
  debuggertypedefinitions, commonTypeDefs, betterControls;

const
  ce_version = 7.51;
  str_version_part = '7.5.1';
  {$ifdef altname}
  strDebloatEngine='Runtime Modifier';
  str_cheat_table='Code Table';
  str_cheat_table_lower='code table';
  str_cheat='Modification';
  str_trainer='Modifier';
  str_trainer_lower='modifier';
  str_my_cheat_tables='My Mod Tables';
  str_speed_hack='Speedmodifier';
  {$else}
  strDebloatEngine = 'Debloat Engine';
  str_cheat_table = 'Cheat Table';
  str_cheat_table_lower = 'cheat table';
  str_cheat = 'Cheat';
  str_trainer = 'Trainer';
  str_trainer_lower = 'trainer';
  str_my_cheat_tables = 'My Cheat Tables';
  str_speed_hack = 'Speedhack';
  {$endif}

resourcestring
  cename = strDebloatEngine;
  cenamewithversion = strDebloatEngine + ' ' + str_version_part;
  rs_debloat_engine = strDebloatEngine;
  rs_please_wait = 'Please Wait!';

procedure update_tools_menu;
procedure load_settings_from_registry(skip_plugins: boolean = False; skipkernelapply: boolean = False);
procedure initcetitle;

const
  beta = '';

var
  c_enorm: string;
  ce_version_name: string;

resourcestring
  strStart = 'Start';
  str_stop = 'Stop';
  str_ok = 'OK';
  str_bug = 'BUG!';
  str_auto_assemble = 'Assembler';

  str_address_has_to_be_readable = 'The address has to be readable if you want to use this function';
  str_new_scan = 'New $can';
  str_first_scan = 'First $can';
  str_no_description = 'No description';

  str_need_newer_windows_version =
    'This function only works in Windows 2000+ (perhaps also NT but not tested)';

  strexact = 'Exact';
  strexactvalue = 'Exact Value';
  strbigger_than = 'Bigger than...';
  str_smaller_than = 'Smaller than...';
  str_increased_value = 'Increased value';
  str_increased_value_by = 'Increased value by ...';
  str_decreased_value = 'Decreased value';
  str_decreased_value_by = 'Decreased value by ...';
  str_value_between = 'Value between...';

  str_changed_value = 'Changed value';
  str_unchanged_value = 'Unchanged value';
  str_ignore_value = 'Ignore value';
  str_unknown_initial_value = 'Unknown initial value';
  str_compare_to_first_scan = 'Compare to first scan';
  str_compare_to_last_scan = 'Compare to last scan';
  str_compare_to_saved_scan = 'Compare to saved scan';

  str_failed_to_initialize = 'Failed to initialize the debugger';
  strtoolong = 'Too long';
  rs_use_the_game_application_for_a_while =
    'Use the game/application for a while and make the address you''re watching change. The list will be filled with addresses that contain code '
    + 'that change the watched address.';
  rs_select_an_item_from_the_list_for_a_small_description =
    'Select an item from the list for a small description';
  rs_no_hotkey = 'No hotkey';
  rs_enable_disable_speedhack = 'Enable/Disable speedhack.';
  rs_m2_no_hotkey = ' (No hotkey)';
  rs_wont_have_any_effect_until_you_open_a_new_process =
    '(Won''t have any effect until you (re)open a process)';
  rs_deengvm_missed_entries = 'Missed %d entries due to a too small buffer or slow copy operation';

var
  speedhackspeed1: tspeedhackspeed;
  speedhackspeed2: tspeedhackspeed;
  speedhackspeed3: tspeedhackspeed;
  speedhackspeed4: tspeedhackspeed;
  speedhackspeed5: tspeedhackspeed;

  speedupdelta: single;
  slowdowndelta: single;

implementation

uses mainunit, DebugHelper, CustomTypeHandler, ProcessList, Globals,
  frmEditHistoryUnit, DBK32functions, frameHotkeyConfigUnit, UnexpectedExceptionsHelper,
  TypInfo, StdCtrls, symbolsync, anormalusermodedebuggerinterface;

procedure update_tools_menu;
var
  i: integer;
  mi: tmenuitem;
begin

  with form_settings do
  begin
    mainform.ools1.Clear;
    mainform.ools1.Visible := lv_tools.Items.Count > 0;
    for i := 0 to lv_tools.Items.Count - 1 do
    begin

      mi := tmenuitem.Create(mainform);

      mi.Caption := lv_tools.Items[i].Caption;
      mi.ShortCut := TShortCut(ptrUint(lv_tools.Items[i].Data));
      mi.Tag := i;
      mi.OnClick := mainform.on_tools_click;
      mainform.ools1.Add(mi);
    end;

  end;
end;

procedure load_settings_from_registry(skip_plugins: boolean = False; skipkernelapply: boolean = False);
var
  reg: TRegistry;
  i, j: integer;
  temphotkeylist: array [0..cehotkeycount - 1] of commontypedefs.t_key_combo;
  found: boolean;
  names: TStringList;
  li: tlistitem;
  s, s2: string;
begin
  ZeroMemory(@temphotkeylist, cehotkeycount * sizeof(commontypedefs.t_key_combo));
  if form_settings = nil then exit;

  s := form_settings.ClassName;
  if s <> 'TformSettings' then exit;

  try
    reg := Tregistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
      begin

        with form_settings do
        begin
          LoadingSettingsFromRegistry := True;

          if reg.ValueExists('RunAsAdmin') then
            cb_always_attempt_to_launch_as_admin.Checked := reg.ReadBool('RunAsAdmin');

          if reg.ValueExists('Disable DarkMode Support') then
            cb_disable_dark_mode_support.Checked := reg.ReadBool('Disable DarkMode Support');

          if reg.ValueExists('Saved Stacksize') then
            saved_stack_size := reg.ReadInteger('Saved Stacksize');

          edt_stack_size.Text := IntToStr(saved_stack_size);

          if reg.valueexists('Show processlist in mainmenu') then
            cb_show_processlist.Checked := reg.readbool('Show processlist in mainmenu');

          mainform.Process1.Visible := cb_show_processlist.Checked;

          if reg.ValueExists('LuaScriptAction') then
          begin
            i := reg.ReadInteger('LuaScriptAction');
            case i of
              0: mi_lua_exec_always.Checked := True;
              1: mi_lua_exec_signed_only.Checked := True;
              2: mi_lua_exec_ask.Checked := True;
              3: mi_lua_exec_never.Checked := True;
            end;
          end
          else
            mi_lua_exec_signed_only.Checked := True;

          if reg.ValueExists('AllByte') then cb_all_byte.Checked := reg.readBool('AllByte')
          else
            cb_all_byte.Checked := False;
          if reg.ValueExists('AllWord') then cb_all_word.Checked := reg.readBool('AllWord')
          else
            cb_all_word.Checked := False;
          if reg.ValueExists('AllDWord') then cb_all_dword.Checked := reg.readBool('AllDWord')
          else
            cb_all_dword.Checked := True;
          if reg.ValueExists('AllQWord') then cb_all_qword.Checked := reg.readBool('AllQWord')
          else
            cb_all_qword.Checked := False;
          if reg.ValueExists('AllFloat') then cb_all_single.Checked := reg.readBool('AllFloat')
          else
            cb_all_single.Checked := True;
          if reg.ValueExists('AllDouble') then cb_all_double.Checked := reg.readBool('AllDouble')
          else
            cb_all_double.Checked := True;
          if reg.ValueExists('AllCustom') then cb_all_custom.Checked := reg.readBool('AllCustom')
          else
            cb_all_custom.Checked := False;

          scan_all_types := [];
          if cb_all_byte.Checked then scan_all_types := scan_all_types + [vt_byte];
          if cb_all_word.Checked then scan_all_types := scan_all_types + [vt_word];
          if cb_all_dword.Checked then scan_all_types := scan_all_types + [vt_dword];
          if cb_all_qword.Checked then scan_all_types := scan_all_types + [vtQword];
          if cb_all_single.Checked then scan_all_types := scan_all_types + [vt_single];
          if cb_all_double.Checked then scan_all_types := scan_all_types + [vt_double];
          if cb_all_custom.Checked then scan_all_types := scan_all_types + [vt_custom];

          if reg.ValueExists('Show all windows on taskbar') then
          begin
            if reg.ReadBool('Show all windows on taskbar') then
            begin
              cb_showall_windows.Checked := True;
              Application.TaskBarBehavior := tbMultiButton;
            end
            else
            begin
              cb_showall_windows.Checked := False;
              Application.TaskBarBehavior := tbSingleButton;
            end;
          end;

          if reg.ValueExists('Undo') then
            cb_show_undo.Checked := reg.ReadBool('Undo');

          if reg.ValueExists('ScanThreadpriority') then
            combothreadpriority.ItemIndex := reg.ReadInteger('ScanThreadpriority');

          case combothreadpriority.ItemIndex of
            0: scanpriority := tpIdle;
            1: scanpriority := tpLowest;
            2: scanpriority := tpLower;
            3: scanpriority := tpLower;
            4: scanpriority := tpNormal;
            5: scanpriority := tpHigher;
            6: scanpriority := tpHighest;
            7: scanpriority := tpTimeCritical;
          end;

          mainform.undo_scan.Visible := cb_show_undo.Checked;

          if reg.ValueExists('hotkey poll interval') then
            hotkey_poll_interval := reg.ReadInteger('hotkey poll interval')
          else
            hotkey_poll_interval := 100;

          if reg.ValueExists('Time between hotkeypress') then
            hotkey_idletime := reg.ReadInteger('Time between hotkeypress')
          else
            hotkey_idletime := 350;

          frame_hotkey_config.edt_keypoll_interval.Text := IntToStr(hotkey_poll_interval);
          frame_hotkey_config.edt_hotkey_delay.Text := IntToStr(hotkey_idletime);

          if reg.ValueExists('Speedhack 1 speed') then
            speedhackspeed1.speed :=
          {$ifdef windows}
reg.ReadFloat('Speedhack 1 speed')
              {$else}
              strtofloat(reg.ReadString('Speedhack 1 speed'))
          {$endif}
          else
            speedhackspeed1.speed := 1;

          if reg.ValueExists('Speedhack 1 disablewhenreleased') then
            speedhackspeed1.disablewhenreleased := reg.ReadBool('Speedhack 1 disablewhenreleased');

          if reg.ValueExists('Speedhack 2 speed') then
            speedhackspeed2.speed :=
          {$ifdef windows}
reg.ReadFloat('Speedhack 2 speed')
              {$else}
              strtofloat(reg.ReadString('Speedhack 2 speed'))
          {$endif}
          else
            speedhackspeed2.speed := 1;

          if reg.ValueExists('Speedhack 2 disablewhenreleased') then
            speedhackspeed2.disablewhenreleased := reg.ReadBool('Speedhack 2 disablewhenreleased');

          if reg.ValueExists('Speedhack 3 speed') then
            speedhackspeed3.speed :=
          {$ifdef windows}
reg.ReadFloat('Speedhack 3 speed')
              {$else}
              strtofloat(reg.ReadString('Speedhack 3 speed'))
          {$endif}
          else
            speedhackspeed3.speed := 1;

          if reg.ValueExists('Speedhack 3 disablewhenreleased') then
            speedhackspeed3.disablewhenreleased := reg.ReadBool('Speedhack 3 disablewhenreleased');

          if reg.ValueExists('Speedhack 4 speed') then
            speedhackspeed4.speed :=
          {$ifdef windows}
reg.ReadFloat('Speedhack 4 speed')
              {$else}
              strtofloat(reg.ReadString('Speedhack 4 speed'))
          {$endif}
          else
            speedhackspeed4.speed := 1;

          if reg.ValueExists('Speedhack 4 disablewhenreleased') then
            speedhackspeed4.disablewhenreleased := reg.ReadBool('Speedhack 4 disablewhenreleased');

          if reg.ValueExists('Speedhack 5 speed') then
            speedhackspeed5.speed :=
          {$ifdef windows}
reg.ReadFloat('Speedhack 5 speed')
              {$else}
              strtofloat(reg.ReadString('Speedhack 4 speed'))
          {$endif}
          else
            speedhackspeed5.speed := 1;

          if reg.ValueExists('Speedhack 5 disablewhenreleased') then
            speedhackspeed5.disablewhenreleased := reg.ReadBool('Speedhack 5 disablewhenreleased');

          if reg.ValueExists('Increase Speedhack delta') then
            speedupdelta :=
          {$ifdef windows}
reg.ReadFloat('Increase Speedhack delta')
              {$else}
              strtofloat(reg.ReadString('Increase Speedhack delta'))
          {$endif}
          else
            speedupdelta := 1;

          if reg.ValueExists('Decrease Speedhack delta') then
            slowdowndelta :=
          {$ifdef windows}
reg.ReadFloat('Decrease Speedhack delta')
              {$else}
              strtofloat(reg.ReadString('Decrease Speedhack delta'))
          {$endif}
          else
            slowdowndelta := 1;

          suspend_hotkey_handler;

          if reg.ValueExists('Attach to foregroundprocess Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Attach to foregroundprocess Hotkey',temphotkeylist[0][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Attach to foregroundprocess Hotkey')),
              PChar(@temphotkeylist[0][0]), 10);
          {$endif}

          if reg.ValueExists('Show ' + strDebloatEngine + ' Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Show '+strDebloatEngine+' Hotkey',temphotkeylist[1][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Show ' + strDebloatEngine + ' Hotkey')),
              PChar(@temphotkeylist[1][0]), 10);
          {$endif}

          if reg.ValueExists('Pause process Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Pause process Hotkey',temphotkeylist[2][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Pause process Hotkey')), PChar(
              @temphotkeylist[2][0]), 10);
          {$endif}

          if reg.ValueExists('Toggle speedhack Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Toggle speedhack Hotkey',temphotkeylist[3][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Toggle speedhack Hotkey')), PChar(
              @temphotkeylist[3][0]), 10);
          {$endif}

          if reg.ValueExists('Set Speedhack speed 1 Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Set Speedhack speed 1 Hotkey',temphotkeylist[4][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Set Speedhack speed 1 Hotkey')),
              PChar(@temphotkeylist[4][0]), 10);
          {$endif}

          speedhackspeed1.keycombo := temphotkeylist[4];

          if reg.ValueExists('Set Speedhack speed 2 Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Set Speedhack speed 2 Hotkey',temphotkeylist[5][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Set Speedhack speed 2 Hotkey')),
              PChar(@temphotkeylist[5][0]), 10);
          {$endif}

          speedhackspeed2.keycombo := temphotkeylist[5];

          if reg.ValueExists('Set Speedhack speed 3 Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Set Speedhack speed 3 Hotkey',temphotkeylist[6][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Set Speedhack speed 3 Hotkey')),
              PChar(@temphotkeylist[6][0]), 10);
          {$endif}

          speedhackspeed3.keycombo := temphotkeylist[6];

          if reg.ValueExists('Set Speedhack speed 4 Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Set Speedhack speed 4 Hotkey',temphotkeylist[7][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Set Speedhack speed 4 Hotkey')),
              PChar(@temphotkeylist[7][0]), 10);
          {$endif}

          speedhackspeed4.keycombo := temphotkeylist[7];

          if reg.ValueExists('Set Speedhack speed 5 Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Set Speedhack speed 5 Hotkey',temphotkeylist[8][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Set Speedhack speed 5 Hotkey')),
              PChar(@temphotkeylist[8][0]), 10);
          {$endif}

          speedhackspeed5.keycombo := temphotkeylist[8];

          if reg.ValueExists('Increase Speedhack speed') then
          {$ifdef windows}
            reg.ReadBinaryData('Increase Speedhack speed',temphotkeylist[9][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Increase Speedhack speed')), PChar(
              @temphotkeylist[9][0]), 10);
          {$endif}

          if reg.ValueExists('Decrease Speedhack speed') then
          {$ifdef windows}
            reg.ReadBinaryData('Decrease Speedhack speed',temphotkeylist[10][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Decrease Speedhack speed')), PChar(
              @temphotkeylist[10][0]), 10);
          {$endif}

          if reg.ValueExists('Binary Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Binary Hotkey',temphotkeylist[11][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Binary Hotkey')), PChar(@temphotkeylist[11][0]), 10);
          {$endif}

          if reg.ValueExists('Byte Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Byte Hotkey',temphotkeylist[12][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Byte Hotkey')), PChar(@temphotkeylist[12][0]), 10);
          {$endif}

          if reg.ValueExists('2 Bytes Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('2 Bytes Hotkey',temphotkeylist[13][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('2 Bytes Hotkey')), PChar(@temphotkeylist[13][0]), 10);
          {$endif}

          if reg.ValueExists('4 Bytes Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('4 Bytes Hotkey',temphotkeylist[14][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('4 Bytes Hotkey')), PChar(@temphotkeylist[14][0]), 10);
          {$endif}

          if reg.ValueExists('8 Bytes Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('8 Bytes Hotkey',temphotkeylist[15][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('8 Bytes Hotkey')), PChar(@temphotkeylist[15][0]), 10);
          {$endif}

          if reg.ValueExists('Float Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Float Hotkey',temphotkeylist[16][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Float Hotkey')), PChar(@temphotkeylist[16][0]), 10);
          {$endif}

          if reg.ValueExists('Double Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Double Hotkey',temphotkeylist[17][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Double Hotkey')), PChar(@temphotkeylist[17][0]), 10);
          {$endif}

          if reg.ValueExists('Text Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Text Hotkey',temphotkeylist[18][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Text Hotkey')), PChar(@temphotkeylist[18][0]), 10);
          {$endif}

          if reg.ValueExists('Array of Byte Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Array of Byte Hotkey',temphotkeylist[19][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Array of Byte Hotkey')), PChar(
              @temphotkeylist[19][0]), 10);
          {$endif}

          if reg.ValueExists('New Scan Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('New Scan Hotkey',temphotkeylist[20][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('New Scan Hotkey')), PChar(@temphotkeylist[20][0]), 10);
          {$endif}

          if reg.ValueExists('New Scan-Exact Value') then
          {$ifdef windows}
            reg.ReadBinaryData('New Scan-Exact Value',temphotkeylist[21][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('New Scan-Exact Value')), PChar(
              @temphotkeylist[21][0]), 10);
          {$endif}

          if reg.ValueExists('Unknown Initial Value Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Unknown Initial Value Hotkey',temphotkeylist[22][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Unknown Initial Value Hotkey')),
              PChar(@temphotkeylist[22][0]), 10);
          {$endif}

          if reg.ValueExists('Next Scan-Exact Value') then
          {$ifdef windows}
            reg.ReadBinaryData('Next Scan-Exact Value',temphotkeylist[23][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Next Scan-Exact Value')), PChar(
              @temphotkeylist[23][0]), 10);
          {$endif}

          if reg.ValueExists('Increased Value Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Increased Value Hotkey',temphotkeylist[24][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Increased Value Hotkey')), PChar(
              @temphotkeylist[24][0]), 10);
          {$endif}

          if reg.ValueExists('Decreased Value Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Decreased Value Hotkey',temphotkeylist[25][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Decreased Value Hotkey')), PChar(
              @temphotkeylist[25][0]), 10);
          {$endif}

          if reg.ValueExists('Changed Value Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Changed Value Hotkey',temphotkeylist[26][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Changed Value Hotkey')), PChar(
              @temphotkeylist[26][0]), 10);
          {$endif}

          if reg.ValueExists('Unchanged Value Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Unchanged Value Hotkey',temphotkeylist[27][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Unchanged Value Hotkey')), PChar(
              @temphotkeylist[27][0]), 10);
          {$endif}

          if reg.ValueExists('Same as first scan Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Same as first scan Hotkey',temphotkeylist[28][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Same as first scan Hotkey')), PChar(
              @temphotkeylist[28][0]), 10);
          {$endif}

          if reg.ValueExists('Undo Last scan Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Undo Last scan Hotkey',temphotkeylist[29][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Undo Last scan Hotkey')), PChar(
              @temphotkeylist[29][0]), 10);
          {$endif}

          if reg.ValueExists('Cancel scan Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Cancel scan Hotkey',temphotkeylist[30][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Cancel scan Hotkey')), PChar(@temphotkeylist[30][0]), 10);
          {$endif}

          if reg.ValueExists('Debug->Run Hotkey') then
          {$ifdef windows}
            reg.ReadBinaryData('Debug->Run Hotkey',temphotkeylist[31][0],10);
            {$else}
            HexToBin(PChar(reg.ReadString('Debug->Run Hotkey')), PChar(@temphotkeylist[31][0]), 10);
          {$endif}

          if hotkeythread <> nil then
          begin
            for i := 0 to cehotkeycount - 1 do
            begin
              found := False;

              for j := 0 to length(hotkeythread.hotkeylist) - 1 do
              begin
                if (hotkeythread.hotkeylist[j].id = i) and (hotkeythread.hotkeylist[j].handler2) then
                begin

                  hotkeythread.hotkeylist[j].keys := temphotkeylist[i];
                  found := True;
                  break;
                end;
              end;

              if not found then
              begin
                j := length(hotkeythread.hotkeylist);
                setlength(hotkeythread.hotkeylist, j + 1);
                hotkeythread.hotkeylist[j].keys := temphotkeylist[i];
                hotkeythread.hotkeylist[j].windowtonotify := mainform.Handle;
                hotkeythread.hotkeylist[j].id := i;
                hotkeythread.hotkeylist[j].handler2 := True;
              end;

              check_key_combo(temphotkeylist[i]);
            end;
          end;

          if temphotkeylist[2][0] <> 0 then
            advanced_options.pausehotkeystring :=
              '(' + convert_key_combo_to_string(temphotkeylist[2]) + ')'
          else
            advanced_options.pausehotkeystring := ' (' + rs_no_hotkey + ')';

          if temphotkeylist[3][0] <> 0 then
            mainform.cb_speedhack.Hint := rs_enable_disable_speedhack + ' (' +
              convert_key_combo_to_string(temphotkeylist[3]) + ')'
          else
            mainform.cb_speedhack.Hint := rs_enable_disable_speedhack + rs_m2_no_hotkey;

          resume_hotkey_handler;

          if reg.ValueExists('Buffersize') then
            buffersize := reg.readInteger('Buffersize')
          else
            buffersize := 512;

          try
            edit_bufsize.Text := IntToStr(buffersize)
          except
            edit_bufsize.Text := '512';
          end;
          buffersize := buffersize * 1024;
          {$ifdef net}
 mainform.buffersize:=buffersize; 
          {$endif}

          if reg.ValueExists('Center on popup') then
            form_settings.frame_hotkey_config.cb_center_on_popup.Checked :=
              reg.readbool('Center on popup');

          if reg.ValueExists('Update interval') then
            mainform.updatetimer.Interval := reg.readInteger('Update interval');

          if reg.ValueExists('Freeze interval') then
            mainform.freeze_timer.Interval := reg.readInteger('Freeze interval');

          form_settings.edit_update_interval.Text := IntToStr(mainform.updatetimer.Interval);
          form_settings.edit_freeze_interval.Text := IntToStr(mainform.freeze_timer.Interval);

          {$ifdef net}

          try i:=reg.readInteger('Network Update Interval'); except end;
          try form_settings.EditNetworkUpdateInterval.Text:=IntToStr(i); except end;
          {$endif}

          if reg.ValueExists('Show values as signed') then
            cb_show_as_signed.Checked := reg.readbool('Show values as signed');

          if reg.ValueExists('AutoAttach') then
            edit_auto_attach.Text := reg.ReadString('AutoAttach');

          if reg.ValueExists('Always AutoAttach') then
            cb_always_auto_attach.Checked := reg.readbool('Always AutoAttach');

          if reg.ValueExists('Skip PDB') then
            cb_skip_pdb.Checked := reg.readBool('Skip PDB');

          skippdb := cb_skip_pdb.Checked;

          if reg.valueExists('Use Intel PT For Debug') then
            cb_use_intel_pt.Checked := reg.readBool('Use Intel PT For Debug');
          useintelptfordebug := cb_use_intel_pt.Checked;

          if reg.valueExists('Hide IPT Capability') then
            cb_hide_ipt_capability.Checked := reg.readbool('Hide IPT Capability');
          hideiptcapability := cb_hide_ipt_capability.Checked;

          if reg.ValueExists('Log IPT buffers inside FindWhat results') then
            cb_record_ipt_for_find_what_routines.Checked :=
              reg.ReadBool('Log IPT buffers inside FindWhat results');
          inteliptlogfindwhatroutines := cb_record_ipt_for_find_what_routines.Checked;

          if reg.ValueExists('Max IPT Size') then
            cb_ipt_trace_size.ItemIndex := reg.readinteger('Max IPT Size');
          maxiptconfigsize := cb_ipt_trace_size.ItemIndex;

          if reg.ValueExists('Replace incomplete opcodes with NOPS') then
            replacewithnops.Checked := reg.readBool('Replace incomplete opcodes with NOPS');

          if reg.ValueExists('Override existing bp''s') then
            cb_override_existing_b_ps.Checked := reg.readBool('Override existing bp''s');

          bp_override := cb_override_existing_b_ps.Checked;

          if reg.ValueExists('Ask for replace with NOPS') then
            askforreplacewithnops.Checked := reg.readBool('Ask for replace with NOPS');

          if reg.ValueExists('Fastscan on by default') then
            cb_fast_scan.Checked := reg.ReadBool('Fastscan on by default');

          if reg.ValueExists('Use Anti-debugdetection') then
            checkbox1.Checked := reg.readbool('Use Anti-debugdetection');

          if reg.ValueExists('Handle unhandled breakpoints') then
            cb_handle_breakpoints.Checked := reg.ReadBool('Handle unhandled breakpoints');

          if cb_fast_scan.Checked then mainform.cb_fast_scan.Checked := True
          else
            mainform.cb_fast_scan.Checked := False;

          if reg.ValueExists('Simple copy/paste') then
            cbsimplecopypaste.Checked := reg.readbool('Simple copy/paste');

          if reg.ValueExists('Hardware breakpoints') then
            rb_debug_as_breakpoint.Checked := reg.readbool('Hardware breakpoints');

          if reg.ValueExists('Software breakpoints') then
            rb_int3_as_breakpoint.Checked := reg.readbool('Software breakpoints')
          else
            rb_debug_as_breakpoint.Checked := True;

          if reg.ValueExists('Exception breakpoints') then
            rb_page_exceptions.Checked := reg.ReadBool('Exception breakpoints');

          if rb_debug_as_breakpoint.Checked then
            prefered_breakpoint_method := bpm_debug_register
          else
          if rb_int3_as_breakpoint.Checked then
            prefered_breakpoint_method := bpm_int3
          else
          if rb_page_exceptions.Checked then
            prefered_breakpoint_method := bpm_exception;

          if reg.ValueExists('Update Foundaddress list') then
            cb_updatefound_list.Checked := reg.readbool('Update Foundaddress list');

          if reg.ValueExists('Update Foundaddress list Interval') then
          try
            mainform.update_foundlisttimer.interval := reg.readInteger('Update Foundaddress list Interval');
          except
          end;

          edit_updatefound_interval.Text := IntToStr(mainform.update_foundlisttimer.interval);

          if reg.ValueExists('Save window positions') then
            cb_save_window_pos.Checked := reg.ReadBool('Save window positions');

          if reg.ValueExists('Show main menu') then
            cb_show_main_menu.Checked := reg.ReadBool('Show main menu');

          if reg.ValueExists('Get process icons') then
            cb_process_icons.Checked := reg.ReadBool('Get process icons');
          get_process_icons := cb_process_icons.Checked;

          if reg.ValueExists('Ask to clear list on process opening') then
            cb_ask_to_clear_list_on_open.Checked :=
              reg.ReadBool('Ask to clear list on process opening');

          if reg.ValueExists('Pointer appending') then
            cb_old_pointer_add_method.Checked := reg.ReadBool('Pointer appending');

          if reg.ValueExists('skip PAGE_NOCACHE') then
            cb_skip_page_nocache.Checked := reg.readbool('skip PAGE_NOCACHE');

          Skip_PAGE_NOCACHE := cb_skip_page_nocache.Checked;

          if reg.ValueExists('skip PAGE_WRITECOMBINE') then
            cb_skip_page_writecombine.Checked := reg.readbool('skip PAGE_WRITECOMBINE');

          Skip_PAGE_WRITECOMBINE := cb_skip_page_writecombine.Checked;

          if reg.ValueExists('Save memoryregion scansettings') then
          begin
            cb_save_memoryregion_scan_settings.Checked :=
              reg.readbool('Save memoryregion scansettings');
            if cb_save_memoryregion_scan_settings.Checked then
            begin

              if reg.ValueExists('scan CopyOnWrite') then
              begin
                i := reg.ReadInteger('scan CopyOnWrite');
                mainform.cb_copy_on_write.State := TCheckBoxState(i);
              end;

              if reg.ValueExists('scan Executable') then
              begin
                i := reg.ReadInteger('scan Executable');
                mainform.cb_executable.State := TCheckBoxState(i);
              end;

              if reg.ValueExists('scan Writable') then
              begin
                i := reg.ReadInteger('scan Writable');
                mainform.cb_writable.State := TCheckBoxState(i);
              end;

              if reg.ValueExists('scan PresentMemoryOnly') then
                mainform.cb_present_memory_only.Checked := reg.ReadBool('scan PresentMemoryOnly');

            end;
          end;

          if reg.ValueExists('Pause when scanning on by default') then
            cb_pause_when_scanning_on_by_default.Checked :=
              reg.readbool('Pause when scanning on by default');

          MainForm.cb_pause_while_scanning.Checked := cb_pause_when_scanning_on_by_default.Checked;

          if reg.ValueExists('Repeat Delay') then
            Globals.repeatDelay := reg.ReadInteger('Repeat Delay');

          form_settings.edt_repeat_delay.Text := IntToStr(Globals.repeatDelay);

          if reg.ValueExists('Hide all windows') then
            frame_hotkey_config.cb_hide_all_windows.Checked := reg.ReadBool('Hide all windows');

          if reg.ValueExists('Really hide all windows') then
            temphideall := reg.ReadBool('Really hide all windows');

          onlyfront := not form_settings.temphideall;

          if reg.ValueExists('MEM_PRIVATE') then
            cb_mem_private.Checked := reg.ReadBool('MEM_PRIVATE');

          if reg.ValueExists('MEM_IMAGE') then
            cb_mem_image.Checked := reg.ReadBool('MEM_IMAGE');

          if reg.ValueExists('MEM_MAPPED') then
            cb_mem_mapped.Checked := reg.ReadBool('MEM_MAPPED');

          Scan_MEM_PRIVATE := cb_mem_private.Checked;
          Scan_MEM_IMAGE := cb_mem_image.Checked;
          Scan_MEM_MAPPED := cb_mem_mapped.Checked;

          if reg.ValueExists('SymbolSync') then
            cb_synchronize_symbols.Checked := reg.ReadBool('SymbolSync');

          if reg.ValueExists('SymbolSync_ClearSymbolsOnNewProcess') then
            cb_clear_symbols_on_process_open.Checked :=
              reg.readbool('SymbolSync_ClearSymbolsOnNewProcess');

          if reg.ValueExists('SymbolSync_DontDeleteSymbols') then
            cb_dont_delete_symbols.Checked := reg.readbool('SymbolSync_DontDeleteSymbols');

          if reg.ValueExists('SymbolSync_SynchronizePeriodically') then
            cb_symbol_sync_interval.Checked := reg.ReadBool('SymbolSync_SynchronizePeriodically');

          if reg.ValueExists('SymbolSync_SynchronizeInterval') then
            symsync_Interval := reg.ReadInteger('SymbolSync_SynchronizeInterval')
          else
            symsync_Interval := 10;

          sync_symbols := cb_synchronize_symbols.Checked;
          symsync_clear_symbol_list_when_opening_a_different_process := cb_clear_symbols_on_process_open.Checked;
          symsync_dont_delete_symbols_when_synchronizing := cb_dont_delete_symbols.Checked;

          if cb_symbol_sync_interval.Checked then
          begin
            if sync_symbols then
              enable_symbol_sync_thread
            else
              disable_symbol_sync_thread;
          end
          else
            disable_symbol_sync_thread;

          if reg.ValueExists('Can Step Kernelcode') then
            cb_can_step_kernelcode.Checked := reg.ReadBool('Can Step Kernelcode');

          if reg.ValueExists('Unrandomizer: default value') then
            unrandomizersettings.defaultreturn := reg.ReadInteger('Unrandomizer: default value');

          if reg.ValueExists('Unrandomizer: incremental') then
            unrandomizersettings.incremental := reg.ReadBool('Unrandomizer: incremental');

          {$ifdef windows}
          if reg.ValueExists('Use dbk32 QueryMemoryRegionEx') then
            cb_kernel_query_memory_region.checked:=reg.ReadBool('Use dbk32 QueryMemoryRegionEx');

          if reg.ValueExists('Use dbk32 ReadWriteProcessMemory') then
            cb_kernel_read_write_process_memory.checked:=reg.ReadBool('Use dbk32 ReadWriteProcessMemory');

          if reg.ValueExists('Use dbk32 OpenProcess') then
            cb_kernel_open_process.checked:=reg.ReadBool('Use dbk32 OpenProcess');

          if reg.ValueExists('ModuleList as Denylist') then
            deny_list:=reg.ReadBool('ModuleList as Denylist')
          else
            deny_list:=true;

          if reg.ValueExists('Global Denylist') then
            deny_list_global:=reg.ReadBool('Global Denylist')
          else
            deny_list_global:=false;

          if reg.ValueExists('ModuleListSize') then
            module_list_size:=reg.ReadInteger('ModuleListSize')
          else
            module_list_size:=0;

          if ModuleList<>nil then freememandnil(ModuleList);
          getmem(ModuleList,module_list_size);

          if reg.ValueExists('Module List') then
            reg.ReadBinaryData('Module List',ModuleList^,module_list_size);
          {$endif}

          if reg.ValueExists('Don''t use tempdir') then
            cb_dontusetempdir.Checked := reg.ReadBool('Don''t use tempdir');

          edt_temp_scan_folder.Text := '';
          if reg.ValueExists('Scanfolder') then
            edt_temp_scan_folder.Text := reg.ReadString('Scanfolder');

          dontusetempdir := cb_dontusetempdir.Checked;
          tempdiralternative := edt_temp_scan_folder.Text;

          if tempdiralternative = '' then
            dontusetempdir := False;

          if reg.ValueExists('Use Processwatcher') then
            cb_process_watcher.Checked := reg.readBool('Use Processwatcher');

          {$ifdef windows}
          if reg.ValueExists('Use Anormal Debugger') then
            cb_use_anormal_debugger.checked:=reg.ReadBool('Use Anormal Debugger');

          if reg.ValueExists('Anormal Show Ntdll Noise') then
          begin
            if cb_anormal_show_ntdll <> nil then
              cb_anormal_show_ntdll.Checked := reg.ReadBool('Anormal Show Ntdll Noise');
            anormalusermodedebuggerinterface.anormal_show_ntdll_noise := reg.ReadBool('Anormal Show Ntdll Noise');
          end;

          if reg.ValueExists('Use VEH Debugger') then
            cb_use_veh_debugger.Checked:=reg.ReadBool('Use VEH Debugger');

          if reg.ValueExists('VEH Real context on thread creation event') then
            cb_veh_real_context_on_thread_creation.checked:=reg.ReadBool('VEH Real context on thread creation event');

          veh_real_context_on_thread_creation:=cb_veh_real_context_on_thread_creation.checked;

          if reg.ValueExists('Use Windows Debugger') then
            cb_use_windows_debugger.checked:=reg.ReadBool('Use Windows Debugger');

          {$endif}

          if reg.ValueExists('Use GDBServer Debugger') then
            cb_use_gdb_server.Checked := reg.ReadBool('Use GDBServer Debugger');

          {$ifdef windows}

          if reg.ValueExists('Use DEENGVM Debugger') then
            cb_use_deengvm_debugger.checked:=reg.ReadBool('Use DEENGVM Debugger');

          if reg.ValueExists('DEENGVMBP Trigger COW') then
            deengvmbp_options.trigger_cow:=reg.ReadBool('DEENGVMBP Trigger COW')
          else
            deengvmbp_options.trigger_cow:=true;

          if reg.ValueExists('DEENGVMBP This Process Only') then
            deengvmbp_options.targeted_process_only:=reg.ReadBool('DEENGVMBP This Process Only');

          if reg.ValueExists('DEENGVMBP Kernelmode') then
            deengvmbp_options.kernelmode_breaks:=reg.readBool('DEENGVMBP Kernelmode')
          else
            deengvmbp_options.kernelmode_breaks:=true;

          cb_deengvm_debug_trigger_cow.checked:=deengvmbp_options.trigger_cow;
          cb_deengvm_debug_targeted_process_only.checked:=deengvmbp_options.targeted_process_only;
          cb_deengvm_debug_kernelmode_breaks.checked:=deengvmbp_options.kernelmode_breaks;

          if False or cb_use_deengvm_debugger.Checked then
            DBK32functions.ForceLoadDriverViaKdmapper;

          {$endif}

          if reg.ValueExists('Wait After Gui Update') then
            waitafterguiupdate := reg.ReadBool('Wait After Gui Update');
          cb_wait_after_gui_update.Checked := waitafterguiupdate;

          {$ifdef darwin}
          if reg.ValueExists('UseMacDebugger') then
            cb_use_mac_debugger.checked:=reg.readBool('UseMacDebugger');

          if reg.ValueExists('UseRosettaDebugserver') then
            cb_use_rosetta_debugserver.checked:=reg.ReadBool('UseRosettaDebugserver');

          if reg.ValueExists('AttachDebuggerToRosettaOnProcessOpen') then
            cb_attach_debugger_to_rosetta_on_process_open.checked:=reg.ReadBool('AttachDebuggerToRosettaOnProcessOpen');

          if reg.ValueExists('AskToAttachToRosetta') then
            cb_ask_to_attach_to_rosetta.checked:=reg.ReadBool('AskToAttachToRosetta');

          if reg.ValueExists('RosettaDebugserverLaunchCommand') then
            edt_rosetta_debugserver_launch_command.text:=reg.ReadString('RosettaDebugserverLaunchCommand');

          if reg.ValueExists('RosettaDebugserverPort') then
            edt_rosetta_debugserver_port.text:=reg.ReadString('RosettaDebugserverPort');

          if reg.ValueExists('Use TaskLevel debugger') then
            useTaskLevelDebug:=reg.ReadBool('Use TaskLevel debugger');

          if not (cb_use_mac_debugger.checked or cb_use_gdb_server.checked) then
            cb_use_mac_debugger.checked:=true;
          {$endif}

          if reg.ValueExists('Unexpected Breakpoint Behaviour') then
          begin
            case reg.ReadInteger('Unexpected Breakpoint Behaviour') of
              0:
              begin
                mi_unexpected_breakpoints_ignore.Checked := True;
                unexpected_exception_action := uea_ignore;
              end;

              1:
              begin
                mi_unexpected_breakpoints_break.Checked := True;
                unexpected_exception_action := uea_break;
              end;

              2:
              begin
                mi_unexpected_breakpoints_break_when_inside_region.Checked;
                unexpected_exception_action := uea_break_if_in_region;
              end;
            end;
          end;

          if reg.ValueExists('Use Global Debug Routines') then
            cb_global_debug.Checked := reg.ReadBool('Use Global Debug Routines');

          if reg.ValueExists('Show tools menu') then
            cb_show_tools.Checked := reg.ReadBool('Show tools menu');

          mainform.ools1.Visible := cb_show_tools.Checked;

          {$ifdef windows}

          if not skipkernelapply then
          begin
            if cb_kernel_query_memory_region.checked then use_dbk_query_memory_region else dont_use_dbk_query_memory_region;
            if cb_kernel_read_write_process_memory.checked then use_dbk_read_write_memory else dont_use_dbk_read_write_memory;
            if cb_kernel_open_process.Checked then use_dbk_open_process else dont_use_dbk_open_process;
          end;

          if cb_process_watcher.Checked then
            if (frm_process_watcher=nil) then
              frm_process_watcher:=tfrm_process_watcher.Create(mainform);

          {$endif}

          if reg.ValueExists('WriteLogging') then
            cb_write_logging_on.Checked := reg.ReadBool('WriteLogging');

          if reg.ValueExists('WriteLoggingSize') then
          begin
            edt_write_log_size.Text := IntToStr(reg.ReadInteger('WriteLoggingSize'));
            set_max_write_log_size(reg.ReadInteger('WriteLoggingSize'));
          end;

          log_writes := cb_write_logging_on.Checked;

          if reg.ValueExists('Never Change Protection') then
            cb_never_change_protection.Checked := reg.ReadBool('Never Change Protection');

          skip_virtual_protect_ex := cb_never_change_protection.Checked;

          if reg.ValueExists('Always Force Load') then
            cb_always_force_load.Checked := reg.ReadBool('Always Force Load');

          alwaysforceload := cb_always_force_load.Checked;

          if reg.ValueExists('Show Language MenuItem') then
            cb_show_language_menu_item.Checked := reg.ReadBool('Show Language MenuItem');

          MainForm.mi_languages.Visible := cb_show_language_menu_item.Checked and
            (lb_languages.Count > 1);

          if reg.ValueExists('DPI Aware') then
            cb_dpi_aware.Checked := reg.readBool('DPI Aware');

          if reg.ValueExists('Override Default Font') then
            cb_override_default_font.Checked := reg.readbool('Override Default Font');

          {$ifdef windows}
          {$ifdef privatebuild}
          if reg.ValueExists('DoNotOpenProcessHandles') then
            cb_dont_open_handle.Checked:=reg.readbool('DoNotOpenProcessHandles');

          DoNotOpenProcessHandles:=cb_dont_open_handle.checked;

          if reg.ValueExists('ProcessWatcherOpensHandles') then
            cb_process_watcher_opens_handles.Checked:=reg.readbool('ProcessWatcherOpensHandles');

          ProcessWatcherOpensHandles:=cb_process_watcher_opens_handles.checked;

          if reg.ValueExists('useapctoinjectdll') then
            cb_inject_dll_with_apc.Checked:=reg.readbool('useapctoinjectdll');

          use_ap_cto_inject_dll:=cb_inject_dll_with_apc.checked;
          {$else}
          DoNotOpenProcessHandles:=false;
          ProcessWatcherOpensHandles:=false;
          use_ap_cto_inject_dll:=false;
          {$endif}
          {$endif}

          if reg.ValueExists('Always Sign Table') then
            cb_always_sign_table.Checked := reg.readBool('Always Sign Table');

          if reg.ValueExists('Always Ask For Password') then
            cb_always_ask_for_password.Checked := reg.readBool('Always Ask For Password');

          if reg.ValueExists('collectgarbage passive') then
            cb_lua_passive_garbage_collection.Checked := reg.ReadBool('collectgarbage passive');

          if reg.ValueExists('collectgarbage active') then
            cb_lua_garbage_collect_all.Checked := reg.ReadBool('collectgarbage active');

          if reg.ValueExists('collectgarbage timer') then
            edt_lua_collect_timer.Text := IntToStr(reg.ReadInteger('collectgarbage timer'));

          if reg.ValueExists('collectgarbage only when bigger') then
            cb_lua_only_collect_when_larger.Checked :=
              reg.ReadBool('collectgarbage only when bigger');

          if reg.ValueExists('collectgarbage minsize') then
            edt_lua_min_collect_size.Text := IntToStr(reg.ReadInteger('collectgarbage minsize'));

          if cb_lua_garbage_collect_all.Checked then
          begin
            mainform.t_lua_gc_active.interval := StrToInt(edt_lua_collect_timer.Text) * 1000;

            if cb_lua_only_collect_when_larger.Checked then
              luagc_min_size := StrToInt(edt_lua_min_collect_size.Text)
            else
              luagc_min_size := 0;
          end;
          mainform.t_lua_gc_active.Enabled := cb_lua_garbage_collect_all.Checked;
          mainform.t_lua_gc_passive.Enabled := cb_lua_passive_garbage_collection.Checked;

          if reg.ValueExists('use thread to freeze') then
          begin
            cb_use_thread_for_freeze.Checked := reg.ReadBool('use thread to freeze');
            mainform.UseThreadToFreeze := cb_use_thread_for_freeze.Checked;
          end;
        end;

      end;

      {$ifndef net}
      form_settings.lv_tools.Clear;
      if Reg.OpenKey('\Software\' + strDebloatEngine + '\Tools', False) then
      begin
        names := TStringList.Create;
        try
          reg.GetValueNames(names);
          names.sort;
          for i := 0 to names.Count - 1 do
          begin
            try
              if names[i][10] = 'A' then
                s := reg.ReadString(names[i]);

              if names[i][10] = 'B' then
                s2 := reg.ReadString(names[i]);

              if names[i][10] = 'C' then
              begin

                li := form_settings.lv_tools.items.add;
                li.Caption := s;
                li.Data := pointer(ptrUint(reg.readinteger(names[i])));

                li.SubItems.Add(s2);
                li.SubItems.Add(ShortCutToText(ptrUint(li.Data)));

              end;
            except
            end;
          end;
        except
        end;
        FreeAndNil(names);
      end;
      update_tools_menu;

      if (not skip_plugins) and (Reg.OpenKey('\Software\' + strDebloatEngine + '\Plugins'
        {$ifdef cpu64}
+'64'
        {$else}
        + '32'
        {$endif}
        , False)) then
      begin
        names := TStringList.Create;
        try
          reg.GetValueNames(names);
          names.Sort;

          for i := 0 to names.Count - 1 do
          begin
            try
              if names[i][10] = 'A' then
              begin
                s := reg.ReadString(names[i]);
                j := pluginhandler.load_plugin(s);
              end;

              if (j >= 0) and (names[i][10] = 'B') then
              begin
                if reg.ReadBool(names[i]) then
                  pluginhandler.enable_plugin(j);
              end;
            except

            end;

          end;

        finally
          names.Free;
        end;
      end;

      pluginhandler.fill_check_list_box(form_settings.clb_plugins);
      {$endif}

      form_settings.LoadingSettingsFromRegistry := False;

    finally
      reg.CloseKey;
    end;
  except

  end;

  {$ifdef net}
  memory_browser.Kerneltools1.visible:=false;
  {$else}

  memory_browser.Kerneltools1.Visible := True;
  memory_browser.Kerneltools1.Enabled :=
  {$ifdef windows}
    dbk_loaded or isRunningDEENGVM or
    False or
    form_settings.cb_use_deengvm_debugger.Checked
    {$else}
    False
  {$endif}
  ;
  memory_browser.mi_cr3_switcher.Visible := memory_browser.Kerneltools1.Enabled;
  {$endif}

  if mainform.autoattachlist <> nil then
  begin
    mainform.autoattachlist.Delimiter := ';';
    mainform.autoattachlist.DelimitedText := form_settings.edit_auto_attach.Text;
  end;

  if form_settings.cb_show_main_menu.Checked then
    mainform.Menu := mainform.MainMenu1
  else
    mainform.Menu := nil;

end;

procedure initcetitle;
begin
  c_enorm := cename + BETA;

  {$ifdef XDEBUG}
  c_enorm:=c_enorm+' Debug Build';
  {$endif}
  {$ifdef darwin}
  c_enorm:=c_enorm+' MacOS version';
  {$endif}

  Application.Title := c_enorm;

  {$ifdef darwin}
  {$ifdef CPUX86_64}
  if MacIsArm64 then
    c_enorm:=c_enorm+' on Rosetta';
  {$endif}
  {$endif}
  mainform.Caption := c_enorm;
end;

initialization
  OutputDebugString('MainUnit2');

end.
