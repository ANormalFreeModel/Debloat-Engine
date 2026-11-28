
unit frmSourceDisplayUnit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, ComCtrls,
  ExtCtrls, Menus, SynEdit, SynEditMarks, SynHighlighterCpp, disassembler,
  MemoryBrowserFormUnit, tcclib, betterControls, SynGutterBase, debugeventhandler,
  BreakpointTypeDef;

type

  tfrm_source_display = class(TForm)
    itInfo: TIdleTimer;
    il_debug: TImageList;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    N1: TMenuItem;
    PopupMenu1: TPopupMenu;
    se_source: TSynEdit;
    syn_cpp_syn1: TSynCppSyn;
    tb_debug: TToolBar;
    tb_run: TToolButton;
    tb_run_till: TToolButton;
    tbSeparator1: TToolButton;
    tbSeparator2: TToolButton;
    tbSeparator3: TToolButton;
    tb_step_into: TToolButton;
    tb_step_out: TToolButton;
    tb_step_over: TToolButton;
    tb_toggle_breakpoint: TToolButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure it_info_timer(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure se_source_gutter_click(Sender: TObject; X, Y, Line: integer;
      mark: TSynEditMark);
    procedure se_source_mouse_enter(Sender: TObject);
    procedure se_source_mouse_leave(Sender: TObject);
    procedure se_source_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure tb_run_click(Sender: TObject);
    procedure tb_run_till_click(Sender: TObject);
    procedure tb_step_into_click(Sender: TObject);
    procedure tb_step_out_click(Sender: TObject);
    procedure tb_step_over_click(Sender: TObject);
    procedure tb_toggle_breakpoint_click(Sender: TObject);
  private
    hintwindow: THintWindow;
    loaded_position: boolean;
    source_code_info: t_source_code_info;

    d: t_disassembler;
    step_into_thread: t_debug_thread_handler;
    step_into_countdown: integer;

    function step_into_handler(Sender: t_debug_thread_handler; bp: PBreakpoint): boolean;
  public
    function update_marks: boolean;
  end;

function get_source_view_form(lni: p_line_number_info): tfrm_source_display;

procedure apply_source_code_debug_update;

implementation

uses maps, debughelper, cedebugger, CEFuncProc, SynHighlighterAA,
  debuggertypedefinitions, sourcecodehandler, ProcessHandlerUnit, byteinterpreter,
  commonTypeDefs, NewKernelHandler, globals;

var
  source_display_forms: TMap;

function get_source_view_form(lni: p_line_number_info): tfrm_source_display;
var
  sc: TStringList;
begin
  if lni = nil then exit(nil);

  if source_display_forms = nil then
    source_display_forms := tmap.Create(ituPtrSize, sizeof(tfrm_source_display));

  if not source_display_forms.GetData(ptruint(lni^.sourcefile), Result) then
  begin

    Result := tfrm_source_display.Create(Application);
    source_display_forms.Add(lni^.sourcefile, Result);

    Result.se_source.Lines.Assign(lni^.sourcefile);
    Result.Tag := ptruint(lni^.sourcefile);

    Result.update_marks;

    sc := TStringList.Create;
    sc.Text := lni^.sourcecode;
    Result.Caption := sc[0].Split([':'])[0];
    sc.Free;
  end;

  Result.se_source.CaretY := lni^.linenr;

  Result.source_code_info := source_code_info_collection.get_source_code_info(lni^.functionaddress);

  if Result.source_code_info <> nil then
    Result.source_code_info.parse_full_stab_data;

end;

procedure apply_source_code_debug_update;
var
  mi: TMapIterator;
  f: tfrm_source_display;
  hasbroken: boolean;
begin
  if source_display_forms <> nil then
  begin
    hasbroken := (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil);
    mi := TMapIterator.Create(source_display_forms);
    try
      while not mi.EOM do
      begin
        mi.GetData(f);

        f.tb_debug.BeginUpdate;
        f.tb_run.Enabled := hasbroken;
        f.tb_step_into.Enabled := hasbroken;
        f.tb_step_over.Enabled := hasbroken;
        f.tb_step_out.Enabled := hasbroken;
        f.tb_run_till.Enabled := hasbroken;
        f.tb_debug.EndUpdate;

        if f.update_marks then
          f.Show;

        mi.Next;
      end;
    finally
      mi.Free;
    end;

  end;
end;

function tfrm_source_display.update_marks: boolean;
var
  mark: TSynEditMark;
  ml: TSynEditMarkLine;
  i: integer;
  a: ptruint;
  hasrip: boolean;
begin

  Result := False;

  for i := 0 to se_source.Lines.Count - 1 do
  begin
    a := ptruint(se_source.Lines.Objects[i]);
    ml := se_source.Marks.Line[i + 1];
    if ml <> nil then
      ml.Clear(True);

    if se_source.Lines.Objects[i] <> nil then
    begin
      mark := TSynEditMark.Create(se_source);
      mark.line := i + 1;
      mark.ImageList := il_debug;

      if (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) and
        (a = debuggerthread.CurrentThread.context^.
        {$ifdef CPU64}
rip
        {$else}
        eip
        {$endif}
        ) then
      begin
        mark.imageindex := 2;
        se_source.CaretY := i + 1;
        hasrip := True;
        Result := True;
      end
      else
        hasrip := False;

      if (debuggerthread <> nil) and (debuggerthread.is_breakpoint(a) <> nil) then
      begin

        if not hasrip then
          mark.ImageIndex := 2
        else
          mark.ImageIndex := 3;
      end
      else
      begin

        if not hasrip then
          mark.ImageIndex := 0
        else
          mark.ImageIndex := 1;
      end;

      mark.Visible := True;
      se_source.Marks.Add(mark);
    end;
  end;
end;

procedure tfrm_source_display.FormCreate(Sender: TObject);
begin
  syn_cpp_syn1.load_from_registry_default;
  se_source.Color := colorset.TextBackground;
  se_source.Font.color := colorset.FontColor;
  se_source.Gutter.Color := clBtnFace;
  se_source.Gutter.LineNumberPart.MarkupInfo.Background := clBtnFace;
  se_source.Gutter.SeparatorPart.MarkupInfo.Background := clBtnFace;
  se_source.LineHighlightColor.Background := ColorToRGB(se_source.Color) xor $212121;

  loaded_position := load_form_position(self);

  if overridefont <> nil then
    se_source.Font.size := overridefont.size
  else
    se_source.Font.Size := 10;

end;

procedure tfrm_source_display.FormDestroy(Sender: TObject);
var
  l: TList;
  i: integer;
begin
  SaveFormPosition(self);

  itInfo.AutoEnabled := False;
  itInfo.Enabled := False;
  itinfo.Free;
  itinfo := nil;

  if source_display_forms <> nil then
    source_display_forms.Delete(tag);

  if d <> nil then
    FreeAndNil(d);

  if step_into_thread <> nil then
  begin

    if debuggerthread <> nil then
    begin
      l := debuggerthread.lock_threadlist;

      if l.IndexOf(step_into_thread) <> -1 then
        step_into_thread.on_handle_break_async := nil;

      debuggerthread.unlock_threadlist;
    end;
  end;
end;

procedure tfrm_source_display.FormShow(Sender: TObject);
begin
  if not loaded_position then
  begin
    Width := (Screen.PixelsPerInch div 96) * 800;
    Height := (Screen.PixelsPerInch div 96) * 600;
  end;
end;

procedure tfrm_source_display.it_info_timer(Sender: TObject);
var
  p, p2, p3: tpoint;
  token: string;
  varinfo: t_local_variable_info;
  address, ptr: ptruint;

  ln: integer;
  i: integer;

  l1, l2: integer;

  str: string;
  offset_text: string;
  Value: string;

  br: ptruint;

  r: trect;
begin

  itInfo.Enabled := False;
  itInfo.AutoEnabled := False;

  if hintwindow <> nil then
    hintwindow.hide;

  str := '';
  p := mouse.cursorpos;

  p2 := se_source.ScreenToClient(p);

  if (p2.x < 0) or (p2.x > se_source.ClientWidth) or (p2.y < 0) or (p2.y > se_source.ClientWidth) then
    exit;

  if p2.x < se_source.Gutter.Width then exit;

  p3 := se_source.PixelsToLogicalPos(p2);

  token := se_source.GetWordAtRowCol(p3);
  if trim(token) = '' then exit;

  if source_code_info <> nil then
  begin
    ln := p3.y - 1;

    if (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) then
    begin
      address := debuggerthread.CurrentThread.context^.
      {$ifdef cpu64}
Rip
        {$else}
        eip
      {$endif}
      ;
      if source_code_info.getVariableInfo(token, address, varinfo) then
      begin

        address := debuggerthread.CurrentThread.context^.
          {$ifdef cpu64}
Rbp
          {$else}
          ebp
          {$endif}
          + varinfo.offset;
        str := varinfo.Name + ' at ' + inttohex(address, 8);
        if varinfo.is_pointer then
        begin
          ptr := 0;
          if ReadProcessMemory(processhandle, pointer(address),
            @ptr, processhandler.pointersize, br) then
          begin
            address := ptr;
            str := str + '->' + inttohex(address, 8);
          end
          else
          begin
            address := 0;
            str := str + '->???';
          end;
        end;

        if address <> 0 then
        begin

          Value := '';

          case varinfo.vartype of
            1: Value := read_and_parse_address(address, vt_dword, nil, False, True);
            2: Value := read_and_parse_address(address, vt_byte, nil, False, True);
            {$ifdef windows}
            3: value:=read_and_parse_address(address,vt_dword, nil,false,true);
            {$else}
            3:
              if processhandler.is64Bit then
                Value := read_and_parse_address(address, vtQword, nil, False, True)
              else
                Value := read_and_parse_address(address, vt_dword, nil, False, True);
            {$endif}
            4: Value := read_and_parse_address(address, vt_dword, nil, False, False);
            {$ifdef windows}
            5: value:=read_and_parse_address(address,vt_dword, nil,false,false);
            {$else}
            5:
              if processhandler.is64Bit then
                Value := read_and_parse_address(address, vtQword, nil, False, False)
              else
                Value := read_and_parse_address(address, vt_dword, nil, False, False);
            {$endif}
            6, 8: Value := read_and_parse_address(address, vtQword, nil, False, True);
            7, 9: Value := read_and_parse_address(address, vtQword, nil, False, False);
            10: Value := read_and_parse_address(address, vt_word, nil, False, True);
            11: Value := read_and_parse_address(address, vt_word, nil, False, False);
            12: Value := read_and_parse_address(address, vt_byte, nil, False, True);
            13: Value := read_and_parse_address(address, vt_byte, nil, False, False);
            14, 17: Value := read_and_parse_address(address, vt_single, nil, False, False);
            15, 18: Value := read_and_parse_address(address, vt_double, nil, False, False);
            16: Value := read_and_parse_address(address, vt_double, nil, False, False);

            25: Value := read_and_parse_address(address, vt_byte, nil, False, False);
            26: Value := read_and_parse_address(address, vt_byte, nil, False, False);
            27: Value := '<void>';
          end;

          if Value <> '' then
            str := str + ' value=' + Value;
        end;
      end
      else
        exit;
    end
    else
    begin
      address := ptruint(se_source.Lines.Objects[ln]);

      if address = 0 then
      begin
        i := 1;
        while i < 25 do
        begin
          l1 := ln - i;
          l2 := ln + i;

          if (l1 > 0) and (l1 < se_source.Lines.Count - 1) and
            (ptruint(se_source.Lines.Objects[l1]) <> 0) then
          begin
            address := ptruint(se_source.Lines.Objects[l1]);
            break;
          end;

          if (l2 > 0) and (l2 < se_source.Lines.Count - 1) and
            (ptruint(se_source.Lines.Objects[l2]) <> 0) then
          begin
            address := ptruint(se_source.Lines.Objects[l2]);
            break;
          end;

          Inc(i);
        end;
      end;

      if address = 0 then exit;

      if source_code_info.getVariableInfo(token, address, varinfo) then
      begin

        if varinfo.offset < 0 then
          offset_text := '-' + IntToHex(-varinfo.offset, 2)
        else
          offset_text := '+' + IntToHex(varinfo.offset, 2);

        if processhandler.is64Bit then
          offset_text := 'RBP' + offset_text
        else
          offset_text := 'EBP' + offset_text;

        str := varinfo.Name + ' at ' + offset_text;
      end else
        exit;
    end;

    if str <> '' then
    begin
      if hintwindow = nil then
        hintwindow := THintWindow.Create(self);

      r := hintwindow.CalcHintRect(se_source.Width, str, nil);

      r.Top := r.top + p.y;
      r.Left := r.left + p.x;
      r.Right := r.right + p.x;
      r.Bottom := r.Bottom + p.y;

      hintwindow.ActivateHint(r, str);
    end;

  end;

end;

procedure tfrm_source_display.MenuItem1Click(Sender: TObject);
begin
  memory_browser.disassemblerview.selected_address :=
    ptruint(se_source.Lines.Objects[se_source.CaretY - 1]);
  ;
  memory_browser.Show;
end;

procedure tfrm_source_display.se_source_gutter_click(Sender: TObject;
  X, Y, Line: integer; mark: TSynEditMark);
var
  address: ptruint;
  bp: PBreakpoint;
  seml: TSynEditMarkLine;
  i: integer;
begin
  address := ptruint(se_source.Lines.Objects[line - 1]);
  if address = 0 then exit;

  seml := se_source.Marks.Line[line];
  for i := 0 to seml.Count - 1 do
  begin
    if seml[i].IsBookmark then continue;
    mark := seml[i];
  end;

  if (mark <> nil) then
  begin
    if mark.ImageIndex in [0, 1] then
    begin

      try
        if startdebuggerifneeded(True) then
        begin
          DebuggerThread.set_on_execute_breakpoint(address);
          memory_browser.disassemblerview.Update;
          update_marks;
        end;
      except
        on e: Exception do MessageDlg(e.message, mtError, [mbOK], 0);
      end;

    end
    else
    begin

      if DebuggerThread <> nil then
      begin
        debuggerthread.lock_bp_list;
        bp := DebuggerThread.is_breakpoint(address);
        if bp <> nil then
          debuggerthread.remove_breakpoint(bp);
        DebuggerThread.unlock_bp_list;
      end;

      update_marks;
    end;
  end;
end;

procedure tfrm_source_display.se_source_mouse_enter(Sender: TObject);
begin
  itInfo.Enabled := False;
  itInfo.AutoEnabled := True;
end;

procedure tfrm_source_display.se_source_mouse_leave(Sender: TObject);
begin
  itInfo.Enabled := False;
  itInfo.AutoEnabled := False;
end;

procedure tfrm_source_display.se_source_mouse_move(Sender: TObject;
  Shift: TShiftState; X, Y: integer);
begin
  itInfo.Enabled := False;
  itInfo.AutoEnabled := True;

  if hintwindow <> nil then
    hintwindow.hide;
end;

procedure tfrm_source_display.tb_run_click(Sender: TObject);
begin
  memory_browser.mi_debug_run.Click;
end;

procedure tfrm_source_display.tb_run_till_click(Sender: TObject);
var
  address: ptruint;
begin
  address := ptruint(se_source.Lines.Objects[se_source.CaretY - 1]);

  if address = 0 then
  begin
    errorbeep;
    exit;
  end;

  if debuggerthread <> nil then
  begin
    debuggerthread.continue_debugging(co_runtill, address);
    memory_browser.on_memory_viewer_running;
  end;
end;

function tfrm_source_display.step_into_handler(Sender: t_debug_thread_handler;
  bp: PBreakpoint): boolean;
var
  a: ptruint;
  sci: t_source_code_info;
begin
  if step_into_countdown > 0 then
  begin
    if bp <> nil then
    begin

      Sender.on_handle_break_async := nil;
      step_into_thread := nil;
      step_into_countdown := 0;
      exit(False);
    end;

    if d = nil then
      d := t_disassembler.Create;

    a := Sender.context^.
    {$ifdef cpu64}
rip
      {$else}
      eip
    {$endif}
    ;
    sci := source_code_info_collection.get_source_code_info(a);

    if (sci <> nil) and (sci.getLineInfo(a) <> nil) then
    begin

      Sender.on_handle_break_async := nil;
      step_into_thread := nil;
      step_into_countdown := 0;
      exit(False);
    end;

    d.disassemble(a);
    if d.LastDisassembleData.iscall or d.LastDisassembleData.isret then
    begin
      Sender.on_handle_break_async := nil;
      step_into_thread := nil;
      step_into_countdown := 0;

    end;

    Dec(step_into_countdown);
    Sender.continue_debugging(co_stepinto);
    exit(True);
  end
  else
  begin
    Sender.on_handle_break_async := nil;
    step_into_thread := nil;
    step_into_countdown := 0;
    Sender.continue_debugging(co_run);
    exit(True);
  end;
end;

procedure tfrm_source_display.tb_step_into_click(Sender: TObject);
begin

  step_into_countdown := 15;
  step_into_thread := debuggerthread.CurrentThread;

  debuggerthread.CurrentThread.on_handle_break_async := @step_into_handler;

  debuggerthread.continue_debugging(co_stepinto);
  memory_browser.on_memory_viewer_running;
end;

procedure tfrm_source_display.tb_step_out_click(Sender: TObject);
begin
  memory_browser.mi_debug_execute_till_return.Click;
end;

procedure tfrm_source_display.tb_step_over_click(Sender: TObject);
var
  i, linestart: integer;
  currentaddress, nextaddress: ptruint;
  sci: t_source_code_info;
  lni, lni2: p_line_number_info;
begin
  if (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) then
  begin
    currentaddress := debuggerthread.CurrentThread.context^.
    {$ifdef CPU64}
rip
      {$else}
      eip
    {$endif}
    ;
    sci := source_code_info_collection.get_source_code_info(currentaddress);

    if sci <> nil then
    begin
      lni := sci.getLineInfo(currentaddress);
      if lni <> nil then
      begin
        linestart := lni^.sourcefile.IndexOfObject(TObject(currentaddress));
        if linestart = -1 then exit;

        nextaddress := 0;
        for i := linestart + 1 to lni^.sourcefile.Count - 1 do
        begin
          nextaddress := ptruint(se_source.Lines.Objects[i]);
          if nextaddress <> 0 then
          begin
            lni2 := sci.getLineInfo(nextaddress);
            if lni2 <> nil then
            begin
              if lni^.functionaddress <> lni2^.functionaddress then break;

              debuggerthread.continue_debugging(co_runtill, nextaddress);
              memory_browser.on_memory_viewer_running;
              exit;
            end;

            break;
          end;

        end;
      end;

      tb_step_into_click(tb_step_into);

    end;
  end;
end;

procedure tfrm_source_display.tb_toggle_breakpoint_click(Sender: TObject);
begin
  se_source_gutter_click(se_source, 0, 0, se_source.CaretY, nil);
end;

initialization
  {$I frmsourcedisplayunit.lrs}

end.
