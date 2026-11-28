unit frmLuaEngineUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLIntf, LCLProc, Unix, registry, xmlreg,
{$endif}
  {$ifdef windows}
  windows,
{$endif}
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, StdCtrls, Menus, ExtCtrls, SynMemo, SynCompletion, SynEdit, lua,
  lauxlib, lualib, LuaSyntax, luahandler, CEFuncProc, sqldb, strutils,
  InterfaceBase, ComCtrls, SynGutterBase, SynEditMarks, PopupNotifier, ActnList,
  SynEditHighlighter, AvgLvlTree, Math, LazFileUtils, Types, LCLType,
  pluginexports, SynEditKeyCmds, betterControls;

type

  tfrm_lua_engine = class(TForm)
    btn_execute: TButton;
    find_dialog1: TFindDialog;
    GroupBox1: TGroupBox;
    le_image_list: TImageList;
    mi_debug: TMenuItem;
    mi_find: TMenuItem;
    mi_redo: TMenuItem;
    MenuItem15: TMenuItem;
    N1: TMenuItem;
    mi_auto_complete: TMenuItem;
    mi_save_current_script_as: TMenuItem;
    mi_show_script_in_output: TMenuItem;
    mi_resize_output: TMenuItem;
    mi_set_breakpoint: TMenuItem;
    mi_run: TMenuItem;
    mi_single_step: TMenuItem;
    sc_lua_completer: TSynCompletion;
    ToolButton1: TToolButton;
    tb_stop_debug: TToolButton;
    t_show_hint: TIdleTimer;
    il_lua_debug: TImageList;
    il_synedit_debug: TImageList;
    MainMenu1: TMainMenu;
    mi_undo: TMenuItem;
    MenuItem11: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    mi_find_replace: TMenuItem;
    mi_view: TMenuItem;
    cb_show_on_print: TMenuItem;
    miCut: TMenuItem;
    miCopy: TMenuItem;
    miPaste: TMenuItem;
    m_output: TMemo;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    m_script: TSynEdit;
    OpenDialog1: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    pm_editor: TPopupMenu;
    dlg_replace: TReplaceDialog;
    SaveDialog1: TSaveDialog;
    Splitter1: TSplitter;
    tb_debug: TToolBar;
    tb_run: TToolButton;
    tb_single_step: TToolButton;
    procedure btn_execute_click(Sender: TObject);
    procedure cb_show_on_print_click(Sender: TObject);
    procedure dlg_replace_find(Sender: TObject);
    procedure dlg_replace_replace(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure mi_undo_click(Sender: TObject);
    procedure menu_item11_click(Sender: TObject);
    procedure mi_find_click(Sender: TObject);
    procedure mi_redo_click(Sender: TObject);
    procedure menu_item15_click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure menu_item3_click(Sender: TObject);
    procedure menu_item5_click(Sender: TObject);
    procedure mi_find_replace_click(Sender: TObject);
    procedure mi_cut_click(Sender: TObject);
    procedure mi_copy_click(Sender: TObject);
    procedure miPasteClick(Sender: TObject);
    procedure mi_resize_output_click(Sender: TObject);
    procedure mi_save_current_script_as_click(Sender: TObject);
    procedure mi_set_breakpoint_click(Sender: TObject);
    procedure mi_show_script_in_output_click(Sender: TObject);
    procedure m_script_change(Sender: TObject);
    procedure m_script_gutter_click(Sender: TObject; X, Y, Line: integer; mark: TSynEditMark);
    procedure m_script_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure m_script_key_press(Sender: TObject; var Key: char);
    procedure m_script_mouse_enter(Sender: TObject);
    procedure m_script_mouse_leave(Sender: TObject);
    procedure m_script_mouse_link(Sender: TObject; X, Y: integer;
      var AllowMouseLink: boolean);
    procedure m_script_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure m_script_show_hint(Sender: TObject; HintInfo: PHintInfo);
    procedure panel2_resize(Sender: TObject);
    procedure sc_lua_completer_code_completion(var Value: string; SourceValue: string;
      var SourceStart, SourceEnd: TPoint; KeyChar: TUTF8Char; Shift: TShiftState);
    procedure sc_lua_completer_execute(Sender: TObject);
    procedure sc_lua_completer_key_complete_prefix(Sender: TObject);
    procedure sc_lua_completer_position_changed(Sender: TObject);
    procedure sc_lua_completer_search_position(var APosition: integer);
    procedure sql_connector1_after_connect(Sender: TObject);
    procedure tb_run_click(Sender: TObject);
    procedure tb_single_step_click(Sender: TObject);
    procedure tb_stop_debug_click(Sender: TObject);
    procedure t_show_hint_timer(Sender: TObject);
  private
    completer_invoked_by_dot: boolean;
    loaded_form_position: boolean;
    hintwindow: THintWindow;
    continuemethod: integer;
    auto_complete_start_line: string;
    adjustedsize: boolean;
    procedure continue_auto_complete;
    procedure continue_auto_complete2(Sender: TObject);
  public
    synhighlighter: t_syn_lua_syn;
    procedure reload_highlighter_settings;
  end;

procedure reload_all_lua_engine_highlighters;

var
  frm_lua_engine: tfrm_lua_engine;

implementation

uses LuaClass, SynPluginMultiCaret, SynEditTypes, globals, DPIHelper, frmSyntaxHighlighterEditor,
  frmautoinjectunit, mainunit2, TypInfo;

resourcestring
  rsError = 'Script Error';
  rs_le_error_in_line = 'Error in line ';
  rs_le_undefined_error = 'Undefined error';
  rs_le_only_one_script_can_be_debugged_at_a_time_etc =
    'Only one script can be debugged at a time. Continue executing this script without the debugger?';
  rs_le_user_clicked_stop = 'User clicked stop';
  rs_lua_engine = 'Lua Engine';

var
  lua_debug_form: tfrm_lua_engine;
  lua_debug_single_stepping: boolean;
  lua_debug_info: Plua_Debug;
  lua_debug_variables: TStringToStringTree;
  lua_debug_source: pointer;

procedure reload_all_lua_engine_highlighters;
var
  i: integer;
  f: TCustomForm;
  lef: tfrm_lua_engine absolute f;
begin
  for i := 0 to screen.FormCount - 1 do
  begin
    f := screen.Forms[i];
    if f is tfrm_lua_engine then
      lef.reload_highlighter_settings;
  end;

end;

procedure tfrm_lua_engine.panel2_resize(Sender: TObject);
begin
  btn_execute.Height := panel2.clientheight - (2 * btn_execute.top);
end;

procedure tfrm_lua_engine.continue_auto_complete;
var
  p, p2: tpoint;
begin

  p := m_script.RowColumnToPixels(point(m_script.CaretX, m_script.CaretY + 1));
  p2 := m_script.ClientToScreen(point(0, 0));
  sc_lua_completer.Execute('.', p2 + p);
end;

procedure tfrm_lua_engine.continue_auto_complete2(Sender: TObject);
begin
  continue_auto_complete;
  ttimer(Sender).Enabled := False;
  ttimer(Sender).Free;
end;

procedure tfrm_lua_engine.sc_lua_completer_code_completion(var Value: string;
  SourceValue: string; var SourceStart, SourceEnd: TPoint; KeyChar: TUTF8Char;
  Shift: TShiftState);
var
  t: TTimer;
begin
  if keychar = '.' then
  begin
    Value := Value + '.';

    t := TTimer.Create(self);
    t.interval := 1;
    t.OnTimer := continue_auto_complete2;
    t.Enabled := True;
  end
  else
  if keychar = '(' then
  begin
    SourceEnd.x := SourceStart.x + length(Value);
    Value := Value + '(';

  end
  else
  if keychar = '=' then
  begin
    SourceEnd.x := SourceStart.x + length(Value);
    Value := Value + '=';
  end;

end;

function parse_string_for_path(s: string; var extra: string): string;
var
  identchars: TSynIdentChars;
  identchars2: TSynIdentChars;
  i: integer;
  start, stop: integer;

  r: string;
begin
  identchars := ['.', 'a'..'z', 'A'..'Z', '0'..'9', '_', '[', ']'];

  extra := '';
  if s = '' then exit('');

  r := '';
  for i := length(s) downto 1 do
    if s[i] in identchars then
      r := s[i] + r
    else
      break;

  i := RPos('.', r);
  if i = 0 then
  begin
    extra := r;
    exit('_G');
  end;

  extra := copy(r, i + 1);
  exit(copy(r, 1, i - 1));

end;

procedure tfrm_lua_engine.sc_lua_completer_execute(Sender: TObject);
var
  s, s2, extra: string;
  w: tpoint;
  i, j, si: integer;
  start: integer;

  identchars: TSynIdentChars;
  identchars2: TSynIdentChars;

  properties: TStringList;
  methods: TStringList;

  temp: TStringList;
  L: Plua_State;

  o: TObject;
  c: TComponent absolute o;

  f: boolean;

  pp: pproplist;
begin

  sc_lua_completer.ItemList.Clear;

  L := lua_vm;

  s := m_script.LineText;
  if completer_invoked_by_dot then
  begin
    Insert('.', s, m_script.CaretX);
    s := copy(s, 1, m_script.CaretX);
  end
  else
    s := copy(s, 1, m_script.CaretX - 1);

  completer_invoked_by_dot := False;

  s := parse_string_for_path(s, extra);

  try
    if luaL_loadstring(L, PChar('return ' + s)) = 0 then
    begin
      try
        if lua.lua_pcall(L, 0, 1, 0) = 0 then
        begin

          properties := TStringList.Create;
          properties.CaseSensitive := False;

          methods := TStringList.Create;
          methods.CaseSensitive := False;

          case lua_type(L, -1) of

            LUA_TUSERDATA:
            begin
              o := lua_to_ce_user_data(L, -1);

              if lua_getmetatable(L, -1) <> 0 then
              begin
                i := lua_gettop(L);
                lua_pushnil(L);
                while lua_next(L, i) <> 0 do
                begin
                  s := Lua_ToString(L, -2);

                  if (s <> '') and (s[1] <> '_') then
                  begin
                    if lua_type(L, -1) = LUA_TFUNCTION then
                    begin
                      j := methods.IndexOf(s);
                      if j <> -1 then
                      begin
                        if s[1] in ['a'..'z'] then
                          methods[j] := s;
                      end
                      else
                        methods.add(s);
                    end
                    else
                    begin
                      j := properties.IndexOf(s);
                      if j <> -1 then
                      begin
                        if s[1] in ['A'..'Z'] then
                          properties[j] := s;
                      end
                      else
                        properties.add(s);

                    end;

                  end;

                  lua_pop(L, 1);
                end;
              end;

              lua_pop(L, 1);

              if o is TComponent then
                for i := 0 to c.ComponentCount - 1 do
                begin
                  if c.Components[i].Name <> '' then
                    properties.Add(c.Components[i].Name);
                end;

              pp := nil;
              i := GetPropList(c, pp);
              if i > 0 then
                for j := 0 to i - 1 do
                  properties.Add(pp^[j].Name);

              if pp <> nil then
                freememandnil(pp);

            end;

            LUA_TTABLE:
            begin
              i := lua_gettop(L);
              lua_pushnil(L);

              properties.Duplicates := dupIgnore;
              properties.Sorted := True;

              while lua_next(L, i) <> 0 do
              begin
                if lua_type(L, -2) = LUA_TSTRING then
                begin
                  s := Lua_ToString(L, -2);
                  if length(s) > 1 then
                  begin
                    if lua_isfunction(L, -1) then
                    begin
                      if lua_iscfunction(L, -1) then
                      begin
                        s2 := s;
                        s2[1] := lowercase(s2[1]);
                        if s2[1] <> s[1] then
                        begin
                          lua_pushstring(L, s2);
                          lua_gettable(L, i);
                          if not lua_isnil(L, -1) then
                            s[1] := lowercase(s[1]);

                          lua_pop(L, 1);
                        end;
                      end;
                    end;

                    properties.Add(s);
                  end;
                end;

                lua_pop(L, 1);
              end;
            end;

            else
            begin
              outputdebugstring(PChar('unknown lua type: ' + IntToStr(lua_type(L, -1))));
            end;

          end;

          methods.Sort;
          properties.Sort;

          sc_lua_completer.ItemList.Assign(properties);
          sc_lua_completer.ItemList.AddStrings(methods);

          methods.Free;
          properties.Free;

          lua_pop(L, 1);
        end
      finally;
        i := lua_gettop(L);
        lua_pop(L, i);
      end;
    end;

    sc_lua_completer.CurrentString := extra;
  except
  end;
end;

procedure tfrm_lua_engine.sc_lua_completer_key_complete_prefix(Sender: TObject);
begin

end;

procedure tfrm_lua_engine.sc_lua_completer_position_changed(Sender: TObject);
begin

end;

procedure tfrm_lua_engine.sc_lua_completer_search_position(var APosition: integer);
var
  s, s2: string;
  i, p: integer;
  start: integer;
begin

  s := uppercase(sc_lua_completer.CurrentString);

  if sc_lua_completer.ItemList.Count = 0 then
    exit;

  if s = '' then exit;

  if s[1] = '.' then
    s := uppercase(copy(s, 2, length(s)))
  else
    s := uppercase(s);

  for i := 0 to sc_lua_completer.ItemList.Count - 1 do
  begin
    s2 := uppercase(sc_lua_completer.ItemList[i]);

    p := pos(s, s2);
    if p = 1 then
    begin
      sc_lua_completer.Position := i - 1;

      APosition := i;
      exit;
    end;
  end;

  aposition := -1;
end;

procedure tfrm_lua_engine.sql_connector1_after_connect(Sender: TObject);
begin

end;

procedure tfrm_lua_engine.tb_run_click(Sender: TObject);
begin
  if tb_debug.Visible and tb_run.Enabled and tb_run.Visible then
  begin
    continuemethod := 1;
    tb_debug.Enabled := False;
    tb_run.Enabled := False;
    tb_single_step.Enabled := False;
    tb_stop_debug.Enabled := False;
  end
  else
  begin
    if btn_execute.Enabled then
      btn_execute.click;
  end;
end;

procedure tfrm_lua_engine.tb_single_step_click(Sender: TObject);
begin
  if tb_debug.Visible and tb_single_step.Enabled and tb_single_step.Visible then
  begin
    continuemethod := 2;
    tb_debug.Enabled := False;
    tb_run.Enabled := False;
    tb_single_step.Enabled := False;
    tb_stop_debug.Enabled := False;
  end;
end;

procedure tfrm_lua_engine.tb_stop_debug_click(Sender: TObject);
begin
  if tb_debug.Visible and tb_stop_debug.Enabled and tb_stop_debug.Visible then
  begin
    continuemethod := 3;
    tb_debug.Enabled := False;
    tb_run.Enabled := False;
    tb_single_step.Enabled := False;
    tb_stop_debug.Enabled := False;
  end;
end;

function find_token(s: string; var start: integer): string;
var
  i: integer;
begin
  Result := '';
  for i := start to length(s) do
  begin

    if (i < length(s)) and (s[i] in ['a'..'z', 'A'..'Z', '0'..'9', '_']) then
      continue
    else
    begin
      if i = length(s) then
        Result := copy(s, start, i - start + 1)
      else
        Result := copy(s, start, i - start);

      start := i;
      break;
    end;
  end;
end;

function getObject(s: string): boolean;
var
  index: integer;
  token: string;
  next_array: boolean;

  Name: pchar;

  i: integer;
begin
  Result := False;

  index := 1;
  next_array := False;
  token := find_token(s, index);

  i := 1;
  repeat
    Name := lua_getlocal(lua_vm, lua_debug_info, i);
    if Name <> nil then
    begin
      if (Name = token) then
      begin
        if lua_isnil(lua_vm, -1) then
        begin
          lua_pop(lua_vm, 1);
          Inc(i);
          continue;
        end;

        Result := True;
        break;
      end
      else
      begin
        lua_pop(lua_vm, 1);
        Inc(i);
      end;
    end;
  until Name = nil;

  if not Result then
  begin
    lua_getglobal(lua_vm, PChar(token));
    if lua_isnil(lua_vm, -1) then
      lua_pop(lua_vm, 1)
    else
      Result := True;
  end;

  if not Result then exit;

  while index < length(s) do
  begin
    if s[index] = '[' then
    begin
      lua_pop(lua_vm, 1);
      Result := False;
      exit;
    end;

    if s[index] = '.' then
      Inc(index);

    token := find_token(s, index);

    i := lua_gettop(lua_vm);
    lua_pushstring(lua_vm, token);
    lua_gettable(lua_vm, i);

    if lua_isnil(lua_vm, -1) then
    begin
      Result := False;
      lua_pop(lua_vm, 2);
      exit;
    end;

    lua_remove(lua_vm, i);

  end;
end;

procedure tfrm_lua_engine.t_show_hint_timer(Sender: TObject);
var
  r: trect;
  description: string;
  p, p2, p3: tpoint;
  token: string;
  attr: TSynHighlighterAttributes;
  o: TObject;

  stop, start: integer;
  i: integer;
  line: string;
  s: string;
  found: boolean;
  foundcount: integer;
begin
  if (lua_debug_form = self) and (GetForegroundWindow = handle) then
  begin
    p := mouse.cursorpos;

    p2 := m_script.ScreenToClient(p);
    if p2.x < m_script.Gutter.Width then exit;

    p3 := m_script.PixelsToLogicalPos(p2);

    m_script.GetHighlighterAttriAtRowCol(p3, token, attr);

    if (attr = synhighlighter.IdentifierAttri) or (attr = synhighlighter.KeyAttri) then
    begin

      line := m_script.Lines[p3.y - 1];
      m_script.GetWordBoundsAtRowCol(p3, start, stop);

      for i := p3.x downto 1 do
      begin
        if i = 1 then
        begin
          if line[1] in ['a'..'z', 'A'..'Z', '0'..'9', '_', '[', ']', '''', '"', '.'] then
            start := 1
          else
            start := 2;

          break;
        end;

        if line[i] in ['a'..'z', 'A'..'Z', '0'..'9', '_', '[', ']', '''', '"', '.'] then
          continue
        else
        begin
          start := i + 1;
          break;
        end;
      end;

      while (stop > start) do
        if line[stop - 1] in ['a'..'z', 'A'..'Z', '0'..'9', '_', '[', ']', '''', '"', '.'] then
          break
        else
          Dec(stop);

      token := copy(line, start, stop - start);
      if getObject(token) then
      begin
        description := lua_value_to_description(lua_vm, -1);
        lua_pop(lua_vm, 1);
      end
      else
        description := 'nil';

      if description = ' ' then
      begin
        exit;
      end;

      if hintwindow = nil then
        hintwindow := THintWindow.Create(self);

      description := token + ' = ' + description;

      r := hintwindow.CalcHintRect(m_script.Width, description, nil);

      r.Top := r.top + p.y;
      r.Left := r.left + p.x;
      r.Right := r.right + p.x;
      r.Bottom := r.Bottom + p.y;

      hintwindow.ActivateHint(r, description);
    end;
  end;

end;

function onerror(L: PLua_State): integer; cdecl;
var
  ld: lua_Debug;
  frm: tfrm_lua_engine;
  r: integer;
  t: integer;
begin

  Result := 1;

end;

function has_lua_breakpoint(linenumber: integer): boolean;
begin

  Result := lua_debug_single_stepping or (lua_debug_form.m_script.Marks.Line[linenumber] <> nil);
end;

procedure line_hook_handler(L: Plua_State; ar: Plua_Debug);
var
  i, j: integer;
  s, s2: integer;
  mark: TSynEditMark;

  Name: pchar;
  Value: string;

  stack: integer;
begin
  lua_debug_form.continuemethod := 0;

  if MainThreadID <> GetCurrentThreadId then
  begin
    exit;
  end;

  try
    if lua_getinfo(L, 'nSl', ar) <> 0 then
    begin
      if lua_debug_source = nil then
        lua_debug_source := ar.Source;

      if (ar.Source = lua_debug_source) and (has_lua_breakpoint(ar.currentline)) then
      begin

        lua_debug_form.Show;
        lua_debug_form.SetFocus;

        if lua_debug_form.m_script.Marks.Line[ar.currentline] <> nil then
        begin
          if lua_debug_form.m_script.Marks.Line[ar.currentline][0].ImageIndex = 0 then
            lua_debug_form.m_script.Marks.Line[ar.currentline][0].ImageIndex := 2;
        end
        else
        begin
          mark := TSynEditMark.Create(lua_debug_form.m_script);
          mark.line := ar.currentline;
          mark.ImageList := lua_debug_form.il_synedit_debug;
          mark.ImageIndex := 1;
          mark.Visible := True;
          lua_debug_form.m_script.Marks.Add(mark);
        end;

        lua_debug_form.Show;
        lua_debug_form.tb_debug.Visible := True;
        lua_debug_form.tb_debug.Enabled := True;
        lua_debug_form.tb_run.Enabled := True;
        lua_debug_form.tb_single_step.Enabled := True;
        lua_debug_form.tb_stop_debug.Enabled := True;
        lua_debug_form.m_script.ReadOnly := True;

        lua_debug_form.m_script.CaretY := ar.currentline;
        lua_debug_form.m_script.EnsureCursorPosVisible;

        lua_debug_form.continuemethod := 0;

        lua_debug_info := ar;
        lua_debug_variables := TStringToStringTree.Create(True);

        i := 1;

        repeat
          Name := lua_getlocal(L, ar, i);
          if Name <> nil then
          begin
            if copy(Name, 1, 1) <> '(' then
            begin
              Value := lua_value_to_description(L, -1) + ' (local)';
              lua_debug_variables.Add(Name, Value);
            end;

            lua_pop(L, 1);
            Inc(i);

          end;

        until Name = nil;

        while lua_debug_form.continuemethod = 0 do
        begin
          try
            application.ProcessMessages;
          except
            if Application.CaptureExceptions then
              Application.HandleException(lua_debug_form)
            else
              raise;
          end;

          if application.Terminated or (not lua_debug_form.Visible) then break;
          application.Idle(True);
        end;

        if application.Terminated then
        begin
          {$ifdef windows}
          ExitProcess(UINT(-1));
{$endif}
          {$ifdef darwin}
          KillThread(GetCurrentThreadId);
{$endif}
        end;

        lua_debug_form.m_script.ReadOnly := False;

        if lua_debug_form.m_script.Marks.Line[ar.currentline] <> nil then
        begin
          if lua_debug_form.m_script.Marks.Line[ar.currentline][0].ImageIndex = 2 then
            lua_debug_form.m_script.Marks.Line[ar.currentline][0].ImageIndex := 0
          else
            lua_debug_form.m_script.Marks.Line[ar.currentline][0].Free;

        end;

        lua_debug_single_stepping := False;

      end;

    end;
  except
    on e: Exception do
      outputdebugstring(PChar('LineHook_Handler exception:' + e.message));
  end;

end;

procedure line_hook(L: Plua_State; ar: Plua_Debug); cdecl;
begin
  line_hook_handler(L, ar);

  case lua_debug_form.continuemethod of
    1: ;
    2: lua_debug_single_stepping := True;
    3:
    begin
      lua_pushstring(L, rs_le_user_clicked_stop);
      lua_error(L);
    end;
  end;
end;

procedure tfrm_lua_engine.btn_execute_click(Sender: TObject);
var
  pc: pchar;
  i, j, ln: integer;

  oldprintoutput: TStrings;
  c: TObject;

  err: integer;

  oldstack: integer;
  dodebug: boolean;

  templist: TStringList;
  pad: string;
begin
  i := lua_gettop(lua_vm);
  if i > 0 then
  begin
    OutputDebugString('luastack is not correct');
    lua_settop(lua_vm, 0);
  end;

  dodebug := False;

  for i := 0 to m_script.Marks.Count - 1 do
    if m_script.Marks[i].ImageIndex = 0 then
    begin
      dodebug := True;
      break;
    end;

  if dodebug then
  begin

    if lua_debug_form = nil then
    begin
      for i := 0 to m_script.Marks.Count - 1 do
        if m_script.Marks[i].ImageIndex = 0 then
        begin
          dodebug := True;

          lua_debug_form := self;
          lua_debug_single_stepping := False;

          lua_debug_source := nil;

          lua_debug_form.btn_execute.Enabled := False;

          m_script.OnMouseEnter := m_script_mouse_enter;
          m_script.OnMouseLeave := m_script_mouse_leave;

          if lua_debug_variables <> nil then
            lua_debug_variables.Clear;

          break;
        end;

    end
    else
    begin
      dodebug := False;
      if MessageDlg(rs_le_only_one_script_can_be_debugged_at_a_time_etc,
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then exit;
    end;
  end;

  oldstack := lua_gettop(lua_vm);

  oldprintoutput := lua_oldprintoutput;
  try
    if mi_show_script_in_output.Checked then
      m_output.Lines.add(m_script.Text);

    lua_set_print_output(m_output.Lines);

    i := 0;

    if dodebug then
      lua_sethook(lua_vm, line_hook, LUA_MASKLINE, 0);

    if lua_dostring(lua_vm, PChar(m_script.Text)) = 0 then
    begin

      j := lua_gettop(lua_vm);
      if j > oldstack then
      begin
        for i := oldstack + 1 to j do
        begin
          templist := TStringList.Create;
          templist.Text := lua_value_to_description(lua_vm, i);

          for ln := 0 to templist.Count - 1 do
          begin
            if ln = 0 then
              m_output.Lines.add(IntToStr(i) + ':' + templist[ln])
            else
            begin
              if ln = 1 then pad := padleft('', length(IntToStr(i) + ':'));

              m_output.Lines.add(pad + templist[ln]);
            end;
          end;

          templist.Free;

        end;

      end;
    end
    else
    begin
      i := lua_gettop(lua_vm);
      if i > oldstack then
      begin

        pc := lua_tolstring(lua_vm, -1, nil);
        if pc <> nil then
        begin
          m_output.Lines.AddText(rsError + ':' + pc);
          m_output.VertScrollBar.Position := m_output.VertScrollBar.Range;
        end
        else
          m_output.Lines.add(rsError + ':' + 'nil');
      end else
        m_output.Lines.add(rsError);

    end;
  finally

    if dodebug then
    begin
      lua_debug_form.btn_execute.Enabled := True;
      lua_sethook(lua_vm, line_hook, 0, 0);
      lua_debug_form := nil;

      m_script.OnMouseEnter := nil;
      m_script.OnMouseLeave := nil;

      if hintwindow <> nil then
        hintwindow.hide;

    end;

    lua_settop(lua_vm, oldstack);

    lua_set_print_output(oldprintoutput);
  end;

  m_script.SetFocus;
end;

procedure tfrm_lua_engine.cb_show_on_print_click(Sender: TObject);
begin

end;

procedure tfrm_lua_engine.dlg_replace_find(Sender: TObject);
var
  so: TSynSearchOptions;
begin
  so := [];
  if not (frDown in dlg_replace.Options) then
    so := so + [ssoBackwards];

  if (frEntireScope in dlg_replace.Options) then
    so := so + [ssoEntireScope];

  if (frMatchCase in dlg_replace.Options) then
    so := so + [ssoMatchCase];

  if (frPromptOnReplace in dlg_replace.Options) then
    so := so + [ssoPrompt];

  if (frFindNext in dlg_replace.Options) then
    so := so + [ssoFindContinue];

  if (frWholeWord in dlg_replace.Options) then
    so := so + [ssoWholeWord];

  m_script.SearchReplace(TFindDialog(Sender).FindText, '', so);
end;

procedure tfrm_lua_engine.dlg_replace_replace(Sender: TObject);
var
  so: TSynSearchOptions;
begin
  so := [];
  if not (frDown in dlg_replace.Options) then
    so := so + [ssoBackwards];

  if (frEntireScope in dlg_replace.Options) then
    so := so + [ssoEntireScope];

  if (frMatchCase in dlg_replace.Options) then
    so := so + [ssoMatchCase];

  if (frPromptOnReplace in dlg_replace.Options) then
    so := so + [ssoPrompt];

  if (frReplace in dlg_replace.Options) then
    so := so + [ssoReplace];

  if (frReplaceAll in dlg_replace.Options) then
    so := so + [ssoReplaceAll];

  if (frFindNext in dlg_replace.Options) then
    so := so + [ssoFindContinue];

  if (frWholeWord in dlg_replace.Options) then
    so := so + [ssoWholeWord];

  if m_script.SelAvail then
    so := so + [ssoSelectedOnly];

  m_script.SearchReplace(dlg_replace.FindText, dlg_replace.ReplaceText, so);
end;

procedure tfrm_lua_engine.FormCreate(Sender: TObject);
var
  x: array of integer;
  fq: TFontQuality;
  i: integer;
  multicaret: TSynPluginMultiCaret;
begin

  synhighlighter := t_syn_lua_syn.Create(self);
  reload_highlighter_settings;

  m_script.Highlighter := synhighlighter;

  multicaret := TSynPluginMultiCaret.Create(m_script);
  multicaret.EnableWithColumnSelection := True;
  multicaret.DefaultMode := mcmMoveAllCarets;
  multicaret.DefaultColumnSelectMode := mcmCancelOnCaretMove;

  m_script.Color := colorset.TextBackground;
  m_script.Font.color := colorset.FontColor;
  m_script.Gutter.Color := clBtnFace;
  m_script.Gutter.LineNumberPart.MarkupInfo.Background := clBtnFace;
  m_script.Gutter.SeparatorPart.MarkupInfo.Background := clBtnFace;

  m_script.LineHighlightColor.Background := ColorToRGB(m_script.Color) xor $212121;

  fq := m_script.Font.Quality;
  if not (fq in [fqCleartypeNatural, fqDefault]) then
    m_script.Font.quality := fqDefault;

  setlength(x, 1);
  if load_form_position(self, x) then
  begin
    loaded_form_position := True;
    panel1.Height := x[0];
    if length(x) > 1 then
    begin
      mi_resize_output.Checked := x[1] = 1;
      mi_resize_output.OnClick(mi_resize_output);

      if length(x) > 2 then
        mi_show_script_in_output.Checked := x[2] = 1;

      if length(x) > 3 then
        mi_auto_complete.Checked := x[3] = 1;
    end;
  end;

  {$ifdef darwin}
  miCut.ShortCut:=TextToShortCut('Meta+X');
  miCopy.ShortCut:=TextToShortCut('Meta+C');
  miPaste.ShortCut:=TextToShortCut('Meta+V');
  mi_undo.ShortCut:=TextToShortCut('Meta+Z');
  mi_redo.ShortCut:=TextToShortCut('Shift+Meta+X');
  mi_find.ShortCut:=TextToShortCut('Meta+F');

  i:=m_script.Keystrokes.FindCommand(ecSelectAll);
  if i<>-1 then m_script.Keystrokes[i].ShortCut:=TextToShortCut('Meta+A');

  i:=m_script.Keystrokes.FindCommand(ecLineStart);
  if i<>-1 then m_script.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Left');

  i:=m_script.Keystrokes.FindCommand(ecLineEnd);
  if i<>-1 then m_script.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Right');

  i:=m_script.Keystrokes.FindCommand(ecEditorTop);
  if i<>-1 then m_script.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Up');

  i:=m_script.Keystrokes.FindCommand(ecEditorBottom);
  if i<>-1 then m_script.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Down');

  MenuItem3.ShortCutKey2:=TextToShortCut('Meta+S');

  MenuItem11.ShortCut:=TextToShortCut('Meta+N');
  MenuItem2.ShortCut:=TextToShortCut('Meta+O');
  MenuItem3.ShortCut:=TextToShortCut('Meta+S');
  mi_save_current_script_as.ShortCut:=TextToShortCut('Meta+Alt+S');

{$endif}
end;

procedure tfrm_lua_engine.FormDestroy(Sender: TObject);
var
  x: array of integer;
begin
  setlength(x, 4);
  x[0] := panel1.Height;
  x[1] := integer(ifthen(mi_resize_output.Checked, 1, 0));
  x[2] := integer(ifthen(mi_show_script_in_output.Checked, 1, 0));
  x[3] := integer(ifthen(mi_auto_complete.Checked, 1, 0));

  SaveFormPosition(self, x);
end;

procedure tfrm_lua_engine.FormShow(Sender: TObject);
var
  i, off: integer;
begin
  if overridefont <> nil then
    m_script.font.size := overridefont.size
  else
    m_script.font.size := 10;

  i := GetFontData(font.reference.handle).Height;
  if i < m_script.Font.Height then
    m_script.Font.Height := i;

  if not adjustedSize then
  begin
    dpihelper.adjust_toolbar(tb_debug);
    adjust_image_list(il_synedit_debug);
    adjustedSize := True;
  end;

  if not loaded_form_position then
  begin
    i := m_script.CharWidth * 40 + m_script.Gutter.Width + panel3.Width;
    if m_script.Width < i then clientwidth := clientwidth + (i - m_script.Width);

    i := m_script.LineHeight * 6;
    off := (i - m_script.Height);
    if m_script.Height < i then panel1.Height := panel1.Height + off;

    clientheight := clientheight + off;

    i := canvas.TextHeight('XXX') * 10;
    if m_output.Height < i then
      clientheight := clientheight + (i - m_output.Height);
  end;

end;

procedure tfrm_lua_engine.mi_undo_click(Sender: TObject);
begin
  m_script.Undo;
end;

procedure tfrm_lua_engine.menu_item11_click(Sender: TObject);
var
  f: tfrm_lua_engine;
begin
  f := tfrm_lua_engine.Create(application);
  f.mi_view.Visible := False;

  f.Show;
end;

procedure tfrm_lua_engine.mi_find_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_lua_engine.mi_redo_click(Sender: TObject);
begin
  m_script.redo;
end;

procedure tfrm_lua_engine.reload_highlighter_settings;
begin
  synhighlighter.LoadFromRegistry(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);
end;

procedure tfrm_lua_engine.menu_item15_click(Sender: TObject);
var
  frm_highlighter_editor: tfrm_highlighter_editor;
begin
  frm_highlighter_editor := tfrm_highlighter_editor.Create(self);
  synhighlighter.LoadFromRegistry(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);
  frm_highlighter_editor.highlighter := synhighlighter;
  if frm_highlighter_editor.showmodal = mrOk then
  begin
    synhighlighter.SaveToRegistry(HKEY_CURRENT_USER,
      '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);
    reload_all_auto_inject_highlighters;
    reload_all_lua_engine_highlighters;
  end;

  frm_highlighter_editor.Free;
end;

procedure tfrm_lua_engine.MenuItem2Click(Sender: TObject);
begin
  if OpenDialog1.Execute then
    m_script.Lines.LoadFromFile(opendialog1.filename
      {$if FPC_FULLVERSION>=030200}
      , True
      {$endif}
      );

end;

procedure tfrm_lua_engine.menu_item3_click(Sender: TObject);
begin
  if savedialog1.FileName = '' then
    mi_save_current_script_as.Click
  else
    m_script.Lines.SaveToFile(savedialog1.filename);
end;

procedure tfrm_lua_engine.menu_item5_click(Sender: TObject);
begin
  m_output.Clear;
end;

procedure tfrm_lua_engine.mi_find_replace_click(Sender: TObject);
begin
  dlg_replace.Execute;
end;

procedure tfrm_lua_engine.mi_cut_click(Sender: TObject);
begin
  m_script.CutToClipboard;
end;

procedure tfrm_lua_engine.mi_copy_click(Sender: TObject);
begin
  m_script.CopyToClipboard;
end;

procedure tfrm_lua_engine.miPasteClick(Sender: TObject);
begin
  m_script.PasteFromClipboard;
end;

procedure tfrm_lua_engine.mi_resize_output_click(Sender: TObject);
begin
  if groupbox1.align = alClient then
    groupbox1.align := alNone;

  if panel1.align = alClient then
    panel1.align := alNone;

  if not mi_resize_output.Checked then
  begin
    groupbox1.align := alTop;
    panel1.align := alClient;
    splitter1.Align := alTop;
  end
  else
  begin
    panel1.align := alBottom;
    groupbox1.align := alClient;
    splitter1.Align := alBottom;
  end;
end;

procedure tfrm_lua_engine.mi_save_current_script_as_click(Sender: TObject);
begin
  if savedialog1.Execute then
  begin
    m_script.Lines.SaveToFile(savedialog1.filename);
    Caption := rs_lua_engine + ' ' + ExtractFileNameOnly(savedialog1.filename);
  end;
end;

procedure tfrm_lua_engine.mi_set_breakpoint_click(Sender: TObject);
begin
  m_script_gutter_click(m_script, 0, 0, m_script.CaretY, nil);
end;

procedure tfrm_lua_engine.mi_show_script_in_output_click(Sender: TObject);
begin

end;

procedure tfrm_lua_engine.m_script_change(Sender: TObject);
begin

end;

procedure tfrm_lua_engine.m_script_gutter_click(Sender: TObject; X, Y, Line: integer;
  mark: TSynEditMark);
var
  ml: TSynEditMarkLine;
  i: integer;
  hasbp: boolean;
begin
  hasbp := False;
  ml := m_script.Marks.Line[line];

  if ml <> nil then
  begin
    for i := 0 to ml.Count - 1 do
    begin
      if ml[i].ImageIndex in [0, 2] then
        hasbp := True;
    end;

    if hasbp then
    begin
      i := 0;
      while i < ml.Count do
      begin
        if ml[i].imageindex in [0, 2] then
        begin
          ml[i].Free;
          ml := m_script.Marks.Line[line];
          if ml = nil then exit;
        end
        else
          Inc(i);
      end;
    end;
  end;

  if not hasbp then
  begin
    mark := TSynEditMark.Create(m_script);
    mark.line := line;
    mark.ImageList := il_synedit_debug;
    mark.ImageIndex := 0;
    mark.Visible := True;
    m_script.Marks.Add(mark);
  end;
end;

procedure tfrm_lua_engine.m_script_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
begin
  if (ssCtrl in shift) and (key = vk_return) then
  begin
    btn_execute.click;
    m_script.ClearAll;
  end;

end;

procedure tfrm_lua_engine.m_script_key_press(Sender: TObject; var Key: char);
var
  p, p2: tpoint;
begin
  if mi_auto_complete.Checked then
  begin
    if key = '.' then
    begin
      {$ifdef windows}

{$endif}
      p := m_script.RowColumnToPixels(point(m_script.CaretX, m_script.CaretY + 1));
      p2 := m_script.ClientToScreen(point(0, 0));

      sc_lua_completer.Editor := m_script;

      completer_invoked_by_dot := True;

      try
        sc_lua_completer.Execute('.', p2 + p);

        if (sc_lua_completer.TheForm <> nil) and sc_lua_completer.TheForm.CanFocus then
          sc_lua_completer.TheForm.SetFocus;

      except
      end;

    end;
  end;
end;

procedure tfrm_lua_engine.m_script_mouse_enter(Sender: TObject);
begin
  t_show_hint.Enabled := False;
  t_show_hint.AutoEnabled := True;
end;

procedure tfrm_lua_engine.m_script_mouse_leave(Sender: TObject);
begin
  t_show_hint.AutoEnabled := False;
  t_show_hint.Enabled := False;
end;

procedure tfrm_lua_engine.m_script_mouse_link(Sender: TObject; X, Y: integer;
  var AllowMouseLink: boolean);
begin
  AllowMouseLink := False;
end;

procedure tfrm_lua_engine.m_script_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
begin
  if hintwindow <> nil then
    hintwindow.hide;
end;

procedure tfrm_lua_engine.m_script_show_hint(Sender: TObject; HintInfo: PHintInfo);
begin
  asm
    NOP

  end;
end;

initialization
  {$I frmluaengineunit.lrs}

end.
