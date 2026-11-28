unit frmTracerUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, macportdefines,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  NewKernelHandler, LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, Buttons, LResources, commonTypeDefs, frmFindDialogUnit,
  Menus, ComCtrls, frmStackviewunit, frmFloatingPointPanelUnit, disassembler,
  debuggertypedefinitions, betterControls, LastDisassembleData, contexthandler;

type
  t_trace_debug_info = class
  private
  public
    cr3: qword;
    instruction: string;
    instructionsize: integer;
    referenced_address: ptrUint;
    context: pointer;
    contexthandler: t_context_info;

    bytes: pbytearray;
    bytesize: PtrUInt;
    isfloat: boolean;

    stack: record
      savedsize: PtrUInt;
      stack: pbyte;
      end;

    compareindex: integer;

    function datatype: t_variable_type;
    procedure fillbytes(datasize: integer);
    procedure savestack;
    procedure saveToStream(s: tstream);
    constructor createFromStream(s: tstream; ch: t_context_info);
    destructor Destroy; override;
  end;

  TDEENGVMStatusUpdater = class(TPanel)
  private
    found: TLabel;
    progressbar: TProgressbar;
    cancelButton: TButton;
    timer: TTimer;
    procedure cancel_and_get_result_click(Sender: TObject);
    procedure check_deengvm_tracer_status(Sender: TObject);
  public
    on_trace_done: TNotifyEvent;
    constructor Create(TheOwner: TComponent); override;
  end;

  tfrm_tracer = class(TForm)
    aflabel: TLabel;
    Button1: TButton;
    btn_stop_search: TButton;
    cflabel: TLabel;
    cb_fpuxmm: TCheckBox;
    cb_ignore_stack_pointers: TCheckBox;
    cs_label: TLabel;
    dflabel: TLabel;
    ds_label: TLabel;
    eax_label: TLabel;
    ebp_label: TLabel;
    ebx_label: TLabel;
    ecx_label: TLabel;
    edi_label: TLabel;
    edx_label: TLabel;
    eip_label: TLabel;
    esi_label: TLabel;
    es_label: TLabel;
    esp_label: TLabel;
    font_dialog1: TFontDialog;
    fs_label: TLabel;
    gs_label: TLabel;
    ft_image_list: TImageList;
    lbl_addressed: TLabel;
    lbl_instruction: TLabel;
    lv_tracer: TTreeView;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem7: TMenuItem;
    N1: TMenuItem;
    mi_realign_compare: TMenuItem;
    mi_new_trace: TMenuItem;
    mi_open_trace_for_compare: TMenuItem;
    miSave: TMenuItem;
    miLoad: TMenuItem;
    mi_save_to_disk: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    mi_search_next: TMenuItem;
    oflabel: TLabel;
    OpenDialog1: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    pnl_registers: TPanel;
    pnl_segments: TPanel;
    pnl_flags: TPanel;
    Panel7: TPanel;
    pnl_tracer: TPanel;
    pflabel: TLabel;
    pnl_search: TPanel;
    pm_tracer: TPopupMenu;
    ProgressBar1: TProgressBar;
    SaveDialog1: TSaveDialog;
    save_dialog_text: TSaveDialog;
    sb_show_floats: TSpeedButton;
    sb_show_stack: TSpeedButton;
    sflabel: TLabel;
    ss_label: TLabel;
    Splitter1: TSplitter;
    zflabel: TLabel;
    procedure btn_stop_search_click(Sender: TObject);
    procedure cb_fpuxmm_change(Sender: TObject);
    procedure cb_ignore_stack_pointers_change(Sender: TObject);
    procedure lv_tracer_advanced_custom_draw(Sender: TCustomTreeView;
      const ARect: TRect; Stage: TCustomDrawStage; var DefaultDraw: boolean);
    procedure lv_tracer_advanced_custom_draw_item(Sender: TCustomTreeView;
      Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
      var PaintImages, DefaultDraw: boolean);
    procedure lv_tracer_custom_draw_item(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: boolean);
    procedure lv_tracer_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure menu_item5_click(Sender: TObject);
    procedure menu_item6_click(Sender: TObject);
    procedure menu_item7_click(Sender: TObject);
    procedure mi_new_trace_click(Sender: TObject);
    procedure mi_open_trace_for_compare_click(Sender: TObject);
    procedure miLoadClick(Sender: TObject);
    procedure mi_realign_compare_click(Sender: TObject);
    procedure mi_save_click(Sender: TObject);
    procedure mi_save_to_disk_click(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);
    procedure panel1_click(Sender: TObject);
    procedure register_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Button1Click(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure lv_tracer_click(Sender: TObject);
    procedure eax_label_dbl_click(Sender: TObject);
    procedure lv_tracer_dbl_click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
    procedure sb_show_floats_click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure sb_show_stack_click(Sender: TObject);
  private
    Stackview: tfrm_stack_view;

    comparetv: TTreeView;

    fpp: tfrm_floating_point_panel;
    isConfigured: boolean;
    dereference: boolean;
    fsavestack: boolean;

    gp_rlabels: array of TLabel;
    Specializedlabels: array of TLabel;
    Flagslabels: array of tlabel;

    lastsearchstring: string;
    stopsearch: boolean;

    current_appendage: TTreenode;

    f_data_trace: boolean;
    f_skipconfig: boolean;

    stepover: boolean;
    stepoverrep: boolean;
    nosystem: boolean;

    find_dialog: tfrm_find_dialog;

    loadedformpos: boolean;

    l1, l2: TTreeView;
    reallignscanaddress: ptruint;

    register_compare_ignore: array of boolean;

    da: t_disassembler;
    {$ifdef windows}
    dacr3: TCR3Disassembler;
    {$endif}

    default_breakpoint_method: t_breakpoint_method;

    physicaladdress: qword;
    deengvm_status_updater: TDEENGVMStatusUpdater;

    current_tracefilename: string;

    contexthandler: t_context_info;

    procedure configuredisplay;
    procedure set_savestack(x: boolean);
    procedure updatestackview;
    procedure cleanuptv(tv: TTreeview);
    procedure realign_tv_selection_changed(Sender: TObject);
    procedure realign_tv_address_scan(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; Stage: TCustomDrawStage;
      var PaintImages, DefaultDraw: boolean);

    function getEntry(index: integer): t_trace_debug_info;
    function getCount: integer;
    function getSelectionCount: integer;
    procedure deengvm_trace_done(Sender: TObject);
  public
    returnfromignore: boolean;

    isdeengvminterface: boolean;
    LastDisassembleData: t_last_disassemble_data;
    procedure set_data_trace(state: boolean);
    procedure addRecord;
    procedure finish;
    property savestack: boolean read fsavestack write set_savestack;
    property Entry[index: integer]: t_trace_debug_info read getEntry;
    constructor Create(Owner: TComponent; data_trace: boolean = False;
      skipconfig: boolean = False); overload;
    constructor create_with_breakpoint_method_set(Owner: TComponent;
      data_trace: boolean = False; skipconfig: boolean = False;
      breakpoint_method: t_breakpoint_method = bpm_debug_register); overload;
  published
    property Count: integer read getCount;
    property selectionCount: integer read getSelectionCount;
  end;

implementation

uses  LuaByteTable, clipbrd, CEDebugger, debughelper, MemoryBrowserFormUnit, frmTracerConfigUnit,
  ProcessHandlerUnit, Globals, Parsers, strutils, CEFuncProc,
  LuaHandler, symbolhandler, byteinterpreter,
  tracerIgnore, LuaForm, lua, lualib, lauxlib, LuaClass, vmxfunctions, DBK32functions,
  DebuggerInterfaceAPIWrapper, DEENGVMDebuggerInterface, mainunit2, fontSaveLoadRegistry,
  Registry, GDBServerDebuggerInterface;

resourcestring
  rsSearch = 'Search';
  rs_type_the_lua_condition_you_want_to_search_for_example_eax0x1 =
    'Type the (LUA) condition you want to search for (Example: EAX==0x1234)    '#13#10'Also available: referencedAddress (integer), referencedBytes (bytetable), instruction (string)';
  rs_waiting_for_trace_to_start = 'Waiting for trace to start';
  rs_deengvm_break_and_trace_needs_deengvm =
    'DEENGVM Break and Trace needs DEENGVM. Loading ' +
    'DEENGVM can potentially cause a system freeze. Are you sure?';
  rs_tracer = 'Tracer';

destructor t_trace_debug_info.Destroy;
begin
  if bytes <> nil then
    freememandnil(bytes);

  if stack.stack <> nil then
    freememandnil(stack.stack);

  if context <> nil then
    freememandnil(context);

  inherited Destroy;
end;

function t_trace_debug_info.datatype: t_variable_type;
begin
  if isfloat then
  begin
    case bytesize of
      4: exit(vt_single);
      8: exit(vt_double);
      10: ;
    end;
  end;

  case bytesize of
    1: Result := vt_byte;
    2: Result := vt_word;
    else
      Result := find_type_of_data(referenced_address, bytes, bytesize);

  end;
end;

procedure t_trace_debug_info.fillbytes(datasize: integer);
begin
  getmem(bytes, datasize);
  bytesize := 0;
  if cr3 = 0 then
    ReadProcessMemory(processhandle, pointer(referenced_address), bytes, datasize, bytesize)
  {$ifdef windows}
  else
    ReadProcessMemoryCR3(cr3, pointer(referenced_address), bytes, datasize, bytesize)
  {$endif}
  ;
end;

procedure t_trace_debug_info.SaveStack;
var
  sp: qword;
begin
  getmem(stack.stack, saved_stack_size);
  sp := contexthandler.stack_pointer_register^.getValue(context);

  if cr3 = 0 then
  begin
    if not ReadProcessMemory(processhandle, pointer(sp), stack.stack,
      saved_stack_size, stack.savedsize) then
    begin
      stack.savedsize := 4096 - (sp mod 4096);
      ReadProcessMemory(processhandle, pointer(sp), stack.stack, stack.savedsize, stack.savedsize);
    end;
  end
  {$ifdef windows}
  else
    ReadProcessMemoryCR3(cr3, pointer(sp), stack.stack, saved_stack_size, stack.savedsize)
  {$endif}
  ;
end;

constructor t_trace_debug_info.createFromStream(s: tstream; ch: t_context_info);
var
  temp: dword;
  x: pchar;
begin
  s.ReadBuffer(temp, sizeof(temp));

  getmem(x, temp + 1);
  s.readbuffer(x^, temp);
  x[temp] := #0;
  instruction := x;
  freememandnil(x);

  s.ReadBuffer(instructionsize, sizeof(instructionsize));
  s.ReadBuffer(referenced_address, sizeof(referenced_address));
  getmem(context, ch.ContextSize);
  s.readBuffer(context, ch.ContextSize);
  contexthandler := ch;
  s.ReadBuffer(bytesize, sizeof(bytesize));
  getmem(bytes, bytesize);
  s.readbuffer(bytes[0], bytesize);

  s.readbuffer(stack.savedsize, sizeof(stack.savedsize));
  getmem(stack.stack, stack.savedsize);
  s.readbuffer(stack.stack^, stack.savedsize);
end;

procedure t_trace_debug_info.saveToStream(s: tstream);
var
  temp: dword;
begin

  temp := length(instruction);
  s.writebuffer(temp, sizeof(temp));
  s.WriteBuffer(instruction[1], temp);

  s.writebuffer(instructionsize, sizeof(instructionsize));

  s.WriteBuffer(referenced_address, sizeof(referenced_address));

  s.WriteBuffer(context^, contexthandler.ContextSize);

  s.WriteBuffer(bytesize, sizeof(bytesize));

  s.writebuffer(bytes[0], bytesize);

  s.writebuffer(stack.savedsize, sizeof(stack.savedsize));
  s.writebuffer(stack.stack^, stack.savedsize);
end;

procedure TDEENGVMStatusUpdater.cancel_and_get_result_click(Sender: TObject);
begin
  deengvm_cloak_traceonbp_stoptrace;
  if assigned(on_trace_done) then
    on_trace_done(self);
end;

procedure TDEENGVMStatusUpdater.check_deengvm_tracer_status(Sender: TObject);
var
  status: integer;
  Count, max: dword;
  s: string;
begin
  OutputDebugString('checkDEENGVMTracerStatus');
  status := deengvm_cloak_traceonbp_getstatus(Count, max);

  OutputDebugString(format('status=%d count=%d max=%d', [status, Count, max]));

  case status of
    0: s := 'No trace active';
    1: s := 'Trace ready to spring';
    2: s := 'Trace activated and recording';
    3: s := 'Trace finished recording';
    else
      s := 'Unknown status';
  end;
  if status <> 0 then
    s := s + #13#10 + format('%d/%d', [Count, max]);

  if status = 2 then
  begin
    if progressbar.style <> pbstNormal then
      progressbar.Style := pbstNormal;

    if cancelbutton = nil then
    begin
      cancelButton := TButton.Create(self);
      cancelbutton.Caption := 'Cancel and get results';
      cancelbutton.autosize := True;
      cancelbutton.parent := self;
      cancelbutton.AnchorSideTop.Control := progressbar;
      cancelbutton.AnchorSideTop.side := asrBottom;
      cancelbutton.AnchorSideLeft.control := self;
      cancelbutton.AnchorSideLeft.side := asrCenter;

      cancelbutton.BorderSpacing.top := 4;
      cancelbutton.BorderSpacing.bottom := 4;
      cancelbutton.OnClick := cancel_and_get_result_click;
    end;

    if max <> 0 then
    begin
      progressbar.position := trunc((Count / max) * 100);
      found.Caption := format('%d/%d  (%d %%)', [Count, max, progressbar.position]);
    end;
  end;

  if status = 3 then
  begin
    progressbar.Position := 100;
    if assigned(on_trace_done) then
      on_trace_done(self);
  end;
end;

constructor TDEENGVMStatusUpdater.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);
  OutputDebugString('TDEENGVMStatusUpdater.create');
  OutputDebugString('create progressbar');
  progressbar := TProgressBar.Create(self);
  progressbar.parent := self;
  progressbar.style := pbstMarquee;

  OutputDebugString('create found label');
  found := TLabel.Create(self);
  found.Caption := rs_waiting_for_trace_to_start;
  found.parent := self;
  found.WordWrap := True;

  found.AnchorSideTop.control := self;
  found.anchorsideTop.side := asrTop;
  found.anchorsideleft.control := self;
  found.anchorsideleft.side := asrCenter;
  found.borderspacing.Top := 4;
  found.anchors := [akleft, aktop, akright];

  progressbar.AnchorSideTop.control := found;
  progressbar.anchorsideTop.side := asrBottom;
  progressbar.anchorsideleft.control := self;
  progressbar.anchorsideleft.side := asrLeft;
  progressbar.anchorsideright.control := self;
  progressbar.anchorsideright.side := asrright;
  progressbar.borderspacing.Top := 4;
  progressbar.borderspacing.Bottom := 4;
  progressbar.anchors := [akleft, aktop, akright];

  autosize := True;

  OutputDebugString('create timer');
  Timer := TTimer.Create(self);
  Timer.Interval := 250;
  Timer.OnTimer := check_deengvm_tracer_status;
  Timer.Enabled := True;

  OutputDebugString('TDEENGVMStatusUpdater.create returned');
end;

constructor tfrm_tracer.create_with_breakpoint_method_set(Owner: TComponent;
  data_trace: boolean = False; skipconfig: boolean = False;
  breakpoint_method: t_breakpoint_method = bpm_debug_register); overload;
begin
  inherited Create(owner);
  f_data_trace := data_trace;
  f_skipconfig := skipconfig;
  default_breakpoint_method := breakpoint_method;
end;

constructor tfrm_tracer.Create(Owner: TComponent; data_trace: boolean = False;
  skipconfig: boolean = False);
begin
  inherited Create(owner);
  f_data_trace := data_trace;
  f_skipconfig := skipconfig;
  default_breakpoint_method := prefered_breakpoint_method;
end;

procedure tfrm_tracer.finish;
begin

  if lv_tracer.items.Count > 0 then
  begin
    mi_open_trace_for_compare.Visible := True;
    mi_open_trace_for_compare.Enabled := True;
  end;
end;

procedure tfrm_tracer.addRecord;
var
  s, s2: string;
  i: integer;
  d: t_trace_debug_info;

  a, address: ptrUint;
  referenced_address: ptrUint;
  haserror: boolean;
  thisnode, thatnode, x: TTreenode;

  datasize: integer;
  isfloat: boolean;

  currentda: t_disassembler;
  cr3: qword;
  ch: t_context_info;
begin

  try
    ch := debuggerthread.CurrentThread.contexthandler;
    address := ch.instruction_pointer_register^.getValue(debuggerthread.CurrentThread.context);

    a := address;
    if da = nil then
    begin
      da := t_disassembler.Create;
      da.showsymbols := symhandler.showsymbols;
      da.showmodules := symhandler.showmodules;
      da.showsections := symhandler.showsections;
    end;

    {$ifdef windows}
    if isdeengvminterface and (dacr3=nil) then
    begin
      dacr3:=tcr3disassembler.Create;
      dacr3.showsymbols:=symhandler.showsymbols;
      dacr3.showmodules:=symhandler.showmodules;
      dacr3.showsections:=symhandler.showsections;
    end;

    {$ifdef cpu64}
    if isdeengvminterface and (debuggerthread.CurrentThread.context.P2Home<>0) then
    begin
      cr3:=debuggerthread.CurrentThread.context.P2Home;
      currentda:=dacr3;
      dacr3.CR3:=cr3;
    end
    else
    {$endif}
    {$endif}
    begin
      currentda := da;
      cr3 := 0;
    end;

    s := currentda.disassemble(a, s2);

    lastDisassembleData := currentda.LastDisassembleData;

    datasize := currentda.LastDisassembleData.datasize;
    if datasize = 0 then
      datasize := 4;

    isfloat := currentda.LastDisassembleData.isfloat;

    referenced_address := 0;
    if dereference then
    begin
      i := pos('[', s) + 1;
      if i > 0 then
      begin
        s2 := copy(s, i, pos(']', s) - i);
        referenced_address := symhandler.get_address_from_name(s2, False, haserror,
          debuggerthread.CurrentThread.context);
      end;
    end;

    i := posex('-', s);
    i := posex('-', s, i + 1);
    s := copy(s, i + 2, length(s));

    d := t_trace_debug_info.Create;
    d.cr3 := cr3;
    d.instructionsize := a - address;
    d.context := ch.getCopy(debuggerthread.CurrentThread.context);
    d.contexthandler := ch;
    d.instruction := s;
    d.referenced_address := referenced_address;
    d.isfloat := isfloat;
    d.fillbytes(datasize);

    if savestack then
      d.savestack;

    s := symhandler.get_name_from_address(address) + ' - ' + s;

    if returnfromignore then
    begin

      returnfromignore := False;
      if (current_appendage <> nil) then
        current_appendage := current_appendage.Parent;
    end;

    if current_appendage <> nil then
      thisnode := lv_tracer.Items.AddChildObject(current_appendage, s, d)
    else
      thisnode := lv_tracer.Items.AddObject(nil, s, d);

    if not stepover and currentda.LastDisassembleData.iscall then
      current_appendage := thisnode;

    if (currentda.LastDisassembleData.isret) then
    begin
      returnfromignore := False;
      if current_appendage <> nil then
      begin
        current_appendage := current_appendage.Parent;

        if current_appendage <> nil then
        begin

          d := t_trace_debug_info(current_appendage.Data);

          if d = nil then exit;

          if (ch.instruction_pointer_register.getValue(d.context) + d.instructionsize <> a) then
          begin

            x := current_appendage.Parent;
            while x <> nil do
            begin
              d := t_trace_debug_info(x.Data);

              if d = nil then exit;

              if (ch.instruction_pointer_register.getValue(d.context) + d.instructionsize = a) then
              begin

                current_appendage := x;
                exit;
              end;

              x := x.parent;
            end;
          end;

        end;
      end
      else
      begin

        thisnode := lv_tracer.items.AddFirst(nil, '');

        thatnode := thisnode.GetNextSibling;
        while thatnode <> nil do
        begin
          thatnode.MoveTo(thisnode, naAddChild);
          thatnode := thisnode.GetNextSibling;
        end;
      end;
    end;

  except
    on e: Exception do
      OutputDebugString('tracer addRecord failed with error:' + e.Message);
  end;

end;

procedure tfrm_tracer.set_data_trace(state: boolean);
begin
  f_data_trace := state;
end;

procedure tfrm_tracer.set_savestack(x: boolean);
begin
  fsavestack := x;
  sb_show_stack.Visible := x;
end;

function tfrm_tracer.getEntry(index: integer): t_trace_debug_info;
begin
  Result := nil;
  if (index >= 0) and (index < Count) then
    Result := t_trace_debug_info(lv_tracer.Items[index].Data);
end;

function tfrm_tracer.getCount: integer;
begin
  Result := lv_tracer.Items.Count;
end;

function tfrm_tracer.getSelectionCount: integer;
begin
  Result := lv_tracer.Items.SelectionCount;
end;

procedure tfrm_tracer.FormCreate(Sender: TObject);
var
  x: array of integer;
  reg: TRegistry;
begin

  contexthandler := get_best_context_handler;

  setlength(x, 0);
  loadedformpos := load_form_position(self, x);

  if length(x) >= 1 then
    panel1.Width := x[0];

  reg := Tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\TracerTree ' + IntToStr(
      screen.PixelsPerInch) + '\Font' + darkmodestring, False) then
      load_font_from_registry(lv_tracer.Font, reg);
  except
  end;

  reg.Free;

end;

procedure tfrm_tracer.register_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  s: string;
  i: integer;
  l: tlabel;
begin
  if button = mbright then
  begin
    if (Sender is TLabel) then
    begin
      s := tlabel(Sender).Caption;
      i := pos(' ', s);
      if i > 0 then
      begin
        s := copy(s, i + 1, length(s));
        clipboard.AsText := s;
      end;
    end;
  end;

  if button = mbMiddle then
  begin
    if (Sender is tlabel) then
    begin
      if tlabel(Sender).tag = 8 then exit;

      if fsItalic in tlabel(Sender).font.style then
      begin
        tlabel(Sender).font.style := tlabel(Sender).font.style - [fsItalic];
        register_compare_ignore[tlabel(Sender).tag] := False;
      end
      else
      begin
        tlabel(Sender).font.style := tlabel(Sender).font.style + [fsItalic];
        register_compare_ignore[tlabel(Sender).tag] := True;
      end;

      lv_tracer.refresh;
    end;
  end;
end;

procedure tfrm_tracer.mi_save_to_disk_click(Sender: TObject);
var
  z: TStringList;
  i, j: integer;
  t: t_trace_debug_info;
  c: Pointer;
  pref: string;
  ch: t_context_info;

  gp: p_context_element_register_list;
  flags: p_context_element_register_list;
begin

  if save_dialog_text.Execute then
  begin
    ch := get_best_context_handler;
    z := TStringList.Create;
    try

      for i := 0 to lv_tracer.Items.Count - 1 do
      begin

        z.add(lv_tracer.Items[i].Text);
        t := t_trace_debug_info(lv_tracer.Items[i].Data);
        if t <> nil then
        begin
          c := t.context;

          gp := ch.get_general_purpose_registers;

          if dereference then
          begin
            if t.referenced_address <> 0 then
              z.add(inttohex(t.referenced_address, 8) + ' = ' + DataToString(t.bytes,
                t.bytesize, t.datatype));
          end;

          for j := 0 to length(gp^) - 1 do
            z.add(uppercase(gp^[j].Name) + '=' + gp^[j].get_full_value_string(c));

          flags := ch.get_general_purpose_flags;
          if flags <> nil then
          begin
            z.add('');
            for j := 0 to length(flags^) - 1 do
              z.add(uppercase(flags^[j].Name) + '=' + flags^[j].get_value_string(c));
          end;
          z.add('');
          z.add('-');
        end;
      end;

      z.SaveToFile(save_dialog_text.filename);
    finally
      z.Free;
    end;
  end;
end;

procedure tfrm_tracer.btn_stop_search_click(Sender: TObject);
begin
  stopsearch := True;
end;

procedure tfrm_tracer.cb_fpuxmm_change(Sender: TObject);
begin
  lv_tracer.Refresh;
end;

procedure tfrm_tracer.cb_ignore_stack_pointers_change(Sender: TObject);
begin
  lv_tracer.Refresh;
end;

procedure tfrm_tracer.lv_tracer_advanced_custom_draw(Sender: TCustomTreeView;
  const ARect: TRect; Stage: TCustomDrawStage; var DefaultDraw: boolean);
begin

end;

procedure tfrm_tracer.lv_tracer_advanced_custom_draw_item(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
  var PaintImages, DefaultDraw: boolean);
var
  thisinfo: t_trace_debug_info;
  compareinfo: t_trace_debug_info;

  ignorestack: boolean;

  different: boolean;
  xmmcount: integer;
  gpr: p_context_element_register_list;
  fpu: p_context_element_register_list;
  i: integer;
begin
  if comparetv = nil then
  begin
    Sender.BackgroundColor := clWindow;
    Sender.canvas.font.color := clWindowText;
  end
  else
  begin
    thisinfo := t_trace_debug_info(node.Data);
    compareinfo := nil;

    if (thisinfo.compareindex >= 0) and (thisinfo.compareindex < comparetv.Items.Count) then
      compareinfo := t_trace_debug_info(comparetv.Items[thisinfo.compareindex].Data);

    if compareinfo <> nil then
    begin

      if contexthandler.instruction_pointer_register^.getValue(thisinfo.context) <>
        contexthandler.instruction_pointer_register^.getValue(compareinfo.context) then
      begin
        Sender.canvas.font.color := clWindowText;
        Sender.BackgroundColor := clRed;
      end
      else
      begin
        ignorestack := cb_ignore_stack_pointers.Checked;

        Sender.BackgroundColor := clWindow;

        gpr := contexthandler.get_general_purpose_registers;

        different := False;
        if length(register_compare_ignore) <> length(gpr^) then
          raise Exception.Create('registercompare doesn''t match gpr');
        for i := 0 to length(gpr^) - 1 do
        begin
          if contexthandler.instruction_pointer_register = @gpr^[i] then continue;

          if (not register_compare_ignore[i]) and
            (gpr^[i].getValue(compareinfo.context) <> gpr^[i].getValue(thisinfo.context)) then
          begin
            if ignorestack and ((contexthandler.frame_pointer_register = @gpr^[i]) or
              (contexthandler.stack_pointer_register = @gpr^[i])) then
              continue;

            different := True;
            break;
          end;
        end;

        if (not different) and cb_fpuxmm.Checked then
        begin
          fpu := contexthandler.get_floating_point_registers;
          for i := 0 to length(fpu^) - 1 do
          begin
            if not comparemem(fpu^[i].getPointer(compareinfo.context),
              fpu^[i].getPointer(compareinfo.context), fpu^[i].size) then
            begin
              different := False;
              break;
            end;
          end;
          if not different then
          begin
            fpu := contexthandler.get_alternate_floating_point_registers;
            if fpu <> nil then
            begin
              for i := 0 to length(fpu^) - 1 do
              begin
                if not comparemem(fpu^[i].getPointer(compareinfo.context),
                  fpu^[i].getPointer(compareinfo.context), fpu^[i].size) then
                begin
                  different := False;
                  break;
                end;
              end;
            end;
          end;
        end;

        if different then
          Sender.canvas.font.color := clRed
        else
          Sender.canvas.font.color := clWindowText;

      end;
    end
    else
    begin
      Sender.BackgroundColor := clWindow;
      Sender.canvas.font.color := clWindowText;
    end;
  end;

  DefaultDraw := True;

end;

procedure tfrm_tracer.lv_tracer_custom_draw_item(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; var DefaultDraw: boolean);
begin

end;

procedure tfrm_tracer.lv_tracer_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
begin

end;

procedure tfrm_tracer.menu_item5_click(Sender: TObject);
var
  t: ttreenode;
begin
  t := lv_tracer.Items.GetFirstNode;
  while t <> nil do
  begin
    t.Expand(True);
    t := t.GetNextSibling;
  end;
end;

procedure tfrm_tracer.menu_item6_click(Sender: TObject);
var
  t: ttreenode;
begin
  t := lv_tracer.Items.GetFirstNode;
  while t <> nil do
  begin
    t.Collapse(True);
    t := t.GetNextSibling;
  end;
end;

procedure tfrm_tracer.menu_item7_click(Sender: TObject);
var
  reg: TRegistry;
begin
  font_dialog1.Font.Assign(lv_tracer.font);
  if font_dialog1.Execute then
  begin
    lv_tracer.font.Assign(font_dialog1.font);

    reg := Tregistry.Create;
    try
      if reg.OpenKey('\Software\' + strDebloatEngine + '\TracerTree ' + IntToStr(
        screen.PixelsPerInch) + '\Font' + darkmodestring, True) then
        save_font_to_registry(lv_tracer.Font, reg);
    except
    end;

    reg.Free;
  end;
end;

procedure tfrm_tracer.deengvm_trace_done(Sender: TObject);
var
  desc: PTracerListDescriptor;
  listsize: integer;
  r: integer;
  Count, max: dword;
  startwait: qword;

  list: PPageEventExtendedArray;
  stacklist: PPageEventExtendedWithStackArray absolute list;

  err: string;

  i: integer;
  desciterator: integer;
  s, s2: string;

  basic: PPageEventBasic;
  fpu: PFXSAVE64;
  stack: PByteArray;

  a: ptruint;
  d: t_trace_debug_info;

  thisnode, thatnode, x: TTreenode;
begin
  OutputDebugString('DEENGVMTraceDone');
  deengvm_cloak_traceonbp_stoptrace;
  FreeAndNil(deengvm_status_updater);

  startwait := gettickcount64;
  while (deengvm_cloak_traceonbp_getstatus(Count, max) <> 3) and (gettickcount64 < startwait + 3000) do
    sleep(50);

  listsize := 0;
  r := deengvm_cloak_traceonbp_readlog(nil, listsize);
  if r = 2 then
  begin
    getmem(desc, listsize * 2);
    lv_tracer.Items.BeginUpdate;
    try
      r := deengvm_cloak_traceonbp_readlog(desc, listsize);

      if r = 0 then
      begin
        list := PPageEventExtendedArray(qword(desc) + sizeof(TTracerListDescriptor));

        if da = nil then
        begin
          da := t_disassembler.Create;
          da.showsymbols := symhandler.showsymbols;
          da.showmodules := symhandler.showmodules;
          da.showsections := symhandler.showsections;
        end;

        for desciterator := 0 to desc.Count - 1 do
        begin
          if desc.datatype = 1 then
          begin

            basic := @list[desciterator].basic;
            fpu := @list[desciterator].fpudata;
            stack := nil;
          end
          else
          begin

            basic := @stacklist[desciterator].basic;
            fpu := @stacklist[desciterator].fpudata;
            stack := @stacklist[desciterator].stack;
          end;

          a := basic^.RIP;
          s := da.disassemble(a, s2);
          i := posex('-', s);
          i := posex('-', s, i + 1);
          s := copy(s, i + 2, length(s));

          d := t_trace_debug_info.Create;
          d.instructionsize := a - basic^.RIP;
          {$ifdef cpu64}
          PContext(d.context)^.P1Home:=basic^.FSBASE;
          PContext(d.context)^.p2home:=basic^.GSBASE;
          PContext(d.context)^.p3home:=basic^.CR3;
          {$endif}
          PContext(d.context)^.EFlags := basic^.FLAGS;
          PContext(d.context)^.
          {$ifdef cpu32}
Eax
          {$else}
            Rax
          {$endif}
          := basic^.RAX;
          PContext(d.context)^.
          {$ifdef cpu32}
Ebx
          {$else}
            Rbx
          {$endif}
          := basic^.RBX;
          PContext(d.context)^.
          {$ifdef cpu32}
Ecx
          {$else}
            Rcx
          {$endif}
          := basic^.RCX;
          PContext(d.context)^.
          {$ifdef cpu32}
Edx
          {$else}
            Rdx
          {$endif}
          := basic^.RDX;
          PContext(d.context)^.
          {$ifdef cpu32}
Esi
          {$else}
            Rsi
          {$endif}
          := basic^.RSI;
          PContext(d.context)^.
          {$ifdef cpu32}
Edi
          {$else}
            Rdi
          {$endif}
          := basic^.RDI;
          {$ifdef cpu64}
          PContext(d.context)^.R8:=basic^.R8;
          PContext(d.context)^.R9:=basic^.R9;
          PContext(d.context)^.R10:=basic^.R10;
          PContext(d.context)^.R11:=basic^.R11;
          PContext(d.context)^.R12:=basic^.R12;
          PContext(d.context)^.R13:=basic^.R13;
          PContext(d.context)^.R14:=basic^.R14;
          PContext(d.context)^.R15:=basic^.R15;
          {$endif}
          PContext(d.context)^.
          {$ifdef cpu32}
Ebp
          {$else}
            Rbp
          {$endif}
          := basic^.RBP;
          PContext(d.context)^.
          {$ifdef cpu32}
Esp
          {$else}
            Rsp
          {$endif}
          := basic^.RSP;
          PContext(d.context)^.
          {$ifdef cpu32}
Eip
          {$else}
            Rip
          {$endif}
          := basic^.RIP;
          PContext(d.context)^.SegCs := basic^.CS;
          PContext(d.context)^.SegDs := basic^.DS;
          PContext(d.context)^.SegEs := basic^.ES;
          PContext(d.context)^.SegSs := basic^.SS;
          PContext(d.context)^.SegFs := basic^.FS;
          PContext(d.context)^.SegGs := basic^.GS;

          {$ifdef cpu64}
          copymemory(@PContext(d.context)^.FltSave, fpu,512);
          {$else}
          copymemory(@PContext(d.context)^.ext, fpu, 512);
          {$endif}

          d.instruction := s;
          d.referenced_address := 0;
          d.isfloat := False;
          d.bytes := nil;
          d.bytesize := 0;

          if stack <> nil then
          begin
            getmem(d.stack.stack, 4096);
            copymemory(d.stack.stack, stack, 4096);
            d.stack.savedsize := 4096;
          end;

          s := symhandler.get_name_from_address(basic^.rip) + ' - ' + s;

          if returnfromignore then
          begin

            returnfromignore := False;
            if (current_appendage <> nil) then
              current_appendage := current_appendage.Parent;
          end;

          if current_appendage <> nil then
            thisnode := lv_tracer.Items.AddChildObject(current_appendage, s, d)
          else
            thisnode := lv_tracer.Items.AddObject(nil, s, d);

          if not stepover and da.LastDisassembleData.iscall then
            current_appendage := thisnode;

          if (da.LastDisassembleData.isret) then
          begin
            returnfromignore := False;
            if current_appendage <> nil then
            begin
              current_appendage := current_appendage.Parent;

              if current_appendage <> nil then
              begin

                d := t_trace_debug_info(current_appendage.Data);

                if (contexthandler.instruction_pointer_register^.getValue(
                  d.context) + d.instructionsize <> a) then
                begin

                  x := current_appendage.Parent;
                  while x <> nil do
                  begin
                    d := t_trace_debug_info(x.Data);

                    if (contexthandler.instruction_pointer_register^.getValue(
                      d.context) + d.instructionsize = a) then
                    begin

                      current_appendage := x;
                      break;
                    end;

                    x := x.parent;
                  end;
                end;

              end;
            end
            else
            begin

              thisnode := lv_tracer.items.AddFirst(nil, '');

              thatnode := thisnode.GetNextSibling;
              while thatnode <> nil do
              begin
                thatnode.MoveTo(thisnode, naAddChild);
                thatnode := thisnode.GetNextSibling;
              end;
            end;
          end;

        end;

      end
      else
      begin
        case r of
          4: err := 'invalid address for buffer';
          6: err := 'offset too high';
          else
            err := 'unknown error ' + IntToStr(r);
        end;
        MessageDlg('Failure getting DEENGVM trace. : ' + err, mtError, [mbOK], 0);
      end;
    finally
      freemem(desc);
      lv_tracer.Items.EndUpdate;
    end;
  end
  else
    MessageDlg('Unexpected result from DEENGVM. deengvm_cloak_traceonbp_readlog returned ' +
      IntToStr(r), mtError, [mbOK], 0);

end;

procedure tfrm_tracer.mi_new_trace_click(Sender: TObject);
var
  tcount: integer;
  startcondition, stopcondition: string;
  testcontext: TContext;

  from_address: ptruint;
  to_address: ptruint;

  bp_trigger: t_breakpoint_trigger;
  b: byte;
  actual: SIZE_T;
  oldprotect: dword;
  v: boolean;
  r: integer;

  options: dword;
  Count: integer;
  i: integer;

  oldpages: qword;
  newpages: qword;

  memneeded: integer;
  stay_inside_module: boolean;
begin
  if (owner is t_memory_browser) then
    from_address := (owner as t_memory_browser).disassemblerview.selected_address
  else
    from_address := memory_browser.disassemblerview.selected_address;

  if frm_tracer_config = nil then
    frm_tracer_config := tfrm_tracer_config.Create(application);

  with frm_tracer_config do
  begin
    data_trace := f_data_trace;
    breakpoint_method := default_breakpoint_method;

    cb_stay_inside_initial_module.Enabled := symhandler.in_module(from_address);
    if not cb_stay_inside_initial_module.Enabled then
      cb_stay_inside_initial_module.Checked := False;

    if showmodal = mrOk then
    begin
      contexthandler := get_best_context_handler;

      current_appendage := nil;
      stopsearch := False;

      if comparetv <> nil then
      begin
        cleanuptv(comparetv);
        FreeAndNil(comparetv);
      end;
      cleanuptv(lv_tracer);
      lv_tracer.items.Clear;

      ignored_module_list_handler.load_ignored_modules;

      dereference := cb_dereference_addresses.Checked;
      savestack := cb_save_stack.Checked;

      tcount := StrToInt(edt_max_trace.Text);
      startcondition := edt_start_condition.Text;
      stopcondition := edt_stop_condition.Text;
      stepover := cb_step_over.Checked;
      stepoverrep := cb_step_over_rep.Checked;
      nosystem := cb_skip_system_modules.Checked;

      stay_inside_module := cb_stay_inside_initial_module.Checked;

      {$ifdef windows}
      if cb_deengvm_break_and_trace.checked then
      begin
        if not loaddeengvmifneeded(rs_deengvm_break_and_trace_needs_deengvm) then exit;

        if cb_deengvm_trigger_cow.checked then
        begin
          if ReadProcessMemory(processhandle, pointer(from_address), @b,1,actual) then
          begin
            v:=(not skip_virtual_protect_ex) and VirtualProtectEx(processhandle, pointer(from_address),1, PAGE_EXECUTE_READWRITE, oldprotect);
            WriteProcessMemory(processhandle,pointer(from_address),@b,1,actual);
            if v then
              VirtualProtectEx(processhandle,pointer(from_address),1,oldprotect,oldprotect);
          end;
        end;

        options:=1;
        if cb_save_stack.checked then options:=3;

        if not GetPhysicalAddress(processhandle,pointer(from_address), physicaladdress) then
          raise exception.create('Failure getting the physical address of this ');

        outputdebugstring(format('Calling deengvm_cloak_traceonbp(0x%x,%d,0x%x,0x%x)',[physicaladdress, tcount, options, from_address]));

        r:=deengvm_cloak_traceonbp(physicalAddress, tcount,options,from_address);
        count:=0;
        while (count<20) and (r<>0) do
        begin
          outputdebugstring('r='+inttostr(r)+' count='+inttostr(count));
          case r of
            1: raise exception.create('BP Cloak error');
            2:
            begin
              deengvm_cloak_traceonbp_stoptrace;

              if count>15 then
                deengvm_cloak_traceonbp_remove(0,true);
            end;
            3:
            begin

              if options=1 then memneeded:=sizeof(TTracerListDescriptor)+sizeof(TPageEventExtended)*tcount
              else memneeded:=sizeof(TTracerListDescriptor)+sizeof(TPageEventExtendedWithStack)*tcount;

              outputdebugstring('DEENGVM needs '+inttostr(memneeded)+' bytes free');

              memneeded:=1+(memneeded div 4096);
              deengvm_getMemory(oldpages);
              allocateMemoryForDEENGVM(memneeded);
              deengvm_getMemory(newpages);

              if newpages<=oldpages then raise exception.create('Failure allocating '+inttostr(memneeded)+' pages of physcal memory to DEENGVM');
            end;
          end;

          sleep(250);
          r:=deengvm_cloak_traceonbp(physicalAddress, tcount,options,from_address);
          inc(count);
        end;

        if r<>0 then
        begin
          outputdebugstring('r is still not 0. Error out');
          case r of
            1: raise exception.create('BP Cloak error');
            2: raise exception.create('Failure to kill previous trace');
            3: raise exception.create('Not enough DEENGVM memory free');
          end;
        end;

        OutputDebugString('after TDEENGVMStatusUpdater');
        deengvm_status_updater:=TDEENGVMStatusUpdater.create(Self);
        deengvm_status_updater.parent:=self;
        deengvm_status_updater.AnchorSideTop.control:=self;
        deengvm_status_updater.AnchorSideTop.side:=asrCenter;
        deengvm_status_updater.AnchorSideLeft.Control:=self;
        deengvm_status_updater.AnchorSideLeft.Side:=asrLeft;
        deengvm_status_updater.AnchorSideRight.Control:=self;
        deengvm_status_updater.AnchorSideRight.Side:=asrRight;
        deengvm_status_updater.anchors:=[aktop, akright, akLeft];
        deengvm_status_updater.on_trace_done:=deengvm_trace_done;

        OutputDebugString('after config of DEENGVMStatusUpdater');

        OutputDebugString('calling checkDEENGVMTracerStatus');
        deengvm_status_updater.check_deengvm_tracer_status(nil);
        OutputDebugString('after checkDEENGVMTracerStatus');

      end
      else
      {$endif}
      if startdebuggerifneeded then
      begin
        isdeengvminterface := current_debugger_interface is tdeengvm_debug_interface;

        if current_debugger_interface is tgdb_server_debugger_interface then
          breakpoint_method := bpm_gdb;

        if f_data_trace then
        begin

          if rb_break_on_access.Checked then
            bp_trigger := bpt_access
          else
            bp_trigger := bpt_write;

          if (owner is t_memory_browser) then
            (owner as t_memory_browser).hexview.get_selection_range(from_address, to_address)
          else
            memory_browser.hexview.get_selection_range(from_address, to_address);

          debuggerthread.set_break_and_trace_breakpoint(self, from_address,
            bp_trigger, breakpoint_method, 1 + (to_address - from_address), tcount, startcondition,
            stopcondition, stepover, stepoverrep, nosystem);
        end
        else
        begin
          if (owner is t_memory_browser) then
            debuggerthread.set_break_and_trace_breakpoint(self,
              (owner as t_memory_browser).disassemblerview.selected_address, bpt_execute,
              breakpoint_method, 1, tcount, startcondition, stopcondition, StepOver,
              stepoverrep, Nosystem, stay_inside_module)
          else
            debuggerthread.set_break_and_trace_breakpoint(self,
              memory_browser.disassemblerview.selected_address, bpt_execute, breakpoint_method,
              1, tcount, startcondition, stopcondition, StepOver, stepoverrep, nosystem, stay_inside_module);
        end;
      end;
    end;
  end;

  OutputDebugString('reached end of miNewTraceClick');
end;

procedure tfrm_tracer.cleanuptv(tv: TTreeview);
var
  i: integer;
  d: t_trace_debug_info;
begin
  for i := 0 to tv.Items.Count - 1 do
  begin
    if tv.Items[i].Data <> nil then
    begin
      d := t_trace_debug_info(tv.Items[i].Data);
      if d <> nil then
      begin
        tv.Items[i].Data := nil;
        d.Free;
      end;
    end;
  end;
end;

procedure tfrm_tracer.mi_open_trace_for_compare_click(Sender: TObject);
var
  f: tfilestream;
  temp: dword;
  version: integer;
  m: TMemoryStream;
  i, j: integer;
  ch: t_context_info;
begin
  if opendialog1.Execute then
  begin
    f := TFileStream.Create(opendialog1.filename, fmOpenRead or fmShareDenyNone);
    try
      f.ReadBuffer(temp, sizeof(temp));
      version := temp;

      f.readbuffer(temp, sizeof(temp));

      m := TMemoryStream.Create;
      if temp > 0 then
        m.CopyFrom(f, temp);

      m.Position := 0;

      if comparetv <> nil then
      begin
        cleanuptv(comparetv);
        FreeAndNil(comparetv);
      end;

      comparetv := ttreeview.Create(self);

      comparetv.LoadFromStream(m);
      m.Free;

      if version <>
      {$ifdef cpu64}
1
        {$else}
        0
      {$endif}
      then
        raise Exception.Create('This trace was made with the ' +
          {$ifdef cpu64}
'32'
          {$else}
          '64'
          {$endif}
          + '-bit version of ' + strDebloatEngine +
          '. You need to use that version to see the register values and stacktrace');

      ch := get_best_context_handler;
      for i := 0 to comparetv.Items.Count - 1 do
      begin
        comparetv.Items[i].Data := t_trace_debug_info.createFromStream(f, ch);
        if i < lv_tracer.items.Count then
          t_trace_debug_info(lv_tracer.items[i].Data).compareindex := i;
      end;

      mi_realign_compare.Enabled := True;
      mi_realign_compare.Visible := True;

      Caption := rs_tracer + ':' + current_tracefilename + ' - ' + extractfilename(opendialog1.filename);

      lv_tracer.Refresh;
    finally
      f.Free;
    end;
  end;
end;

procedure tfrm_tracer.miLoadClick(Sender: TObject);
var
  f: tfilestream;
  temp: dword;
  version: integer;
  i: integer;
  m: TMemoryStream;
  ch: t_context_info;
begin
  if opendialog1.Execute then
  begin
    savestack := True;

    f := TFileStream.Create(opendialog1.filename, fmOpenRead or fmShareDenyNone);
    try
      f.ReadBuffer(temp, sizeof(temp));
      version := temp;
      if not (version in [0, 1]) then
        raise Exception.Create('Unsupported tracefile');

      f.readbuffer(temp, sizeof(temp));

      m := TMemoryStream.Create;
      if temp > 0 then
        m.CopyFrom(f, temp);

      m.Position := 0;
      cleanuptv(lv_tracer);

      lv_tracer.LoadFromStream(m);
      m.Free;

      if version <>
      {$ifdef cpu64}
1
        {$else}
        0
      {$endif}
      then
        raise Exception.Create('This trace was made with the ' +
          {$ifdef cpu64}
'32'
          {$else}
          '64'
          {$endif}
          + '-bit version of ' + strDebloatEngine +
          '. You need to use that version to see the register values and stacktrace');

      dereference := False;
      ch := get_best_context_handler;

      for i := 0 to lv_tracer.Items.Count - 1 do
      begin
        lv_tracer.Items[i].Data := t_trace_debug_info.createFromStream(f, ch);
        if not dereference and (t_trace_debug_info(lv_tracer.Items[i].Data).bytesize > 0) then
          dereference := True;
      end;

      mi_open_trace_for_compare.Enabled := True;
      mi_open_trace_for_compare.Visible := True;

      current_tracefilename := extractfilename(opendialog1.filename);

      Caption := rs_tracer + ':' + current_tracefilename;
    finally
      f.Free;
    end;
  end;
end;

procedure tfrm_tracer.realign_tv_selection_changed(Sender: TObject);
var
  tdi, tdi2: t_trace_debug_info;
  i: integer;
  index: integer;
begin
  if l1.Selected <> nil then
  begin
    tdi := t_trace_debug_info(l1.selected.Data);

    reallignscanaddress := contexthandler.instruction_pointer_register^.getValue(tdi.context);
    l2.refresh;

    if (tdi.compareindex <> -1) and (tdi.compareindex < l2.items.Count) then
    begin
      tdi2 := t_trace_debug_info(l2.Items[tdi.compareindex].Data);
      if reallignscanaddress = contexthandler.instruction_pointer_register^.getValue(
        tdi2.context) then
      begin
        l2.Items[tdi.compareindex].MakeVisible;
        l2.refresh;
      end;
    end;
  end;
end;

procedure tfrm_tracer.realign_tv_address_scan(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
  var PaintImages, DefaultDraw: boolean);
begin
  defaultdraw := True;

  if contexthandler.instruction_pointer_register^.getValue(t_trace_debug_info(node.Data).context) =
    reallignscanaddress then
  begin
    Sender.BackgroundColor := clGreen;
    Sender.canvas.font.color := clWhite;
  end
  else
  begin
    Sender.BackgroundColor := clWindow;
    Sender.canvas.font.color := clWindowText;
  end;
end;

procedure tfrm_tracer.mi_realign_compare_click(Sender: TObject);
var
  frmrealign: TCustomForm;
  description: TLabel;
  tracerpanel: TPanel;
  btnpanel: TPanel;
  select: TButton;

  i: integer;
  newindex: integer;
  adjustment: integer;
begin

  frmRealign := TCustomForm.CreateNew(self);
  frmrealign.Caption := 'Realign compare';
  frmrealign.position := poScreenCenter;

  description := tlabel.Create(frmrealign);
  description.Caption :=
    'Select two spots that are the same address (It is possible the address does not exist. In that case, pick another. Tip: function end)';
  description.WordWrap := True;
  description.Align := alTop;
  description.parent := frmrealign;

  tracerpanel := tpanel.Create(frmrealign);
  tracerpanel.align := alClient;
  tracerpanel.parent := frmrealign;

  tracerpanel.ChildSizing.ControlsPerLine := 2;
  tracerpanel.ChildSizing.layout := cclLeftToRightThenTopToBottom;
  tracerpanel.ChildSizing.EnlargeVertical := crsScaleChilds;
  tracerpanel.ChildSizing.EnlargeHorizontal := crsHomogenousChildResize;

  l1 := ttreeview.Create(frmrealign);
  l1.ReadOnly := True;
  l1.parent := tracerpanel;
  l1.Items.Assign(lv_tracer.Items);
  for i := 0 to l1.items.Count - 1 do
  begin
    l1.items[i].Data := lv_tracer.Items[i].Data;
    if l1.Items[i].HasChildren then
      l1.items[i].Expand(False);
  end;

  l1.Options := l1.Options - [tvoThemedDraw];
  l1.OnAdvancedCustomDrawItem := lv_tracer_advanced_custom_draw_item;
  l1.OnSelectionChanged := realign_tv_selection_changed;

  l2 := ttreeview.Create(frmrealign);
  l2.ReadOnly := True;
  l2.parent := tracerpanel;
  l2.items.Assign(comparetv.items);
  l2.Options := l2.Options - [tvoThemedDraw];
  l2.OnAdvancedCustomDrawItem := realign_tv_address_scan;

  for i := 0 to l2.items.Count - 1 do
  begin
    l2.items[i].Data := comparetv.items[i].Data;
    if l2.Items[i].HasChildren then
      l2.items[i].Expand(False);
  end;

  btnpanel := tpanel.Create(frmrealign);
  btnpanel.align := albottom;
  btnpanel.parent := frmrealign;
  btnpanel.autosize := True;
  btnpanel.BorderSpacing.Top := 4;
  btnpanel.BorderSpacing.Bottom := 4;

  select := TButton.Create(frmrealign);
  select.parent := btnpanel;
  select.AnchorSideLeft.Control := btnpanel;
  select.AnchorSideLeft.Side := asrCenter;
  select.modalresult := mrOk;
  select.Caption := 'Match up';
  select.autosize := True;

  frmrealign.Width := frmrealign.canvas.TextWidth(
    'XXXXXXXX XXXXXXXX XXXXXXXX XXXXXXXX XXXXXXXX XXXXXXXX XXXX');

  if frmrealign.ShowModal = mrOk then
  begin
    if (l1.Selected = nil) or (l2.selected = nil) then
    begin
      errorbeep;
      FreeAndNil(l1);
      FreeAndNil(l2);
      exit;
    end;

    newindex := l2.selected.AbsoluteIndex;
    adjustment := newindex - l1.selected.AbsoluteIndex;
    for i := l1.selected.AbsoluteIndex to l1.items.Count - 1 do
      Inc(t_trace_debug_info(l1.items[i].Data).compareindex, adjustment);

    lv_tracer.Refresh;

    FreeAndNil(l1);
    FreeAndNil(l2);
  end;
end;

procedure tfrm_tracer.mi_save_click(Sender: TObject);
var
  i: integer;
  t: t_trace_debug_info;
  c: PContext;
  pref: string;

  f: tfilestream;

  m: tmemorystream;
  temp: dword;
  emptytracedebug: t_trace_debug_info;
begin

  if savedialog1.Execute then
  begin
    emptytracedebug := t_trace_debug_info.Create;
    f := tfilestream.Create(savedialog1.filename, fmCreate);
    try

      {$ifdef cpu64}
      temp:=1;
      {$else}
      temp := 0;
      {$endif}
      f.writebuffer(temp, sizeof(temp));

      m := tmemorystream.Create;
      lv_tracer.SaveToStream(m);

      temp := m.Size;
      f.writebuffer(temp, sizeof(temp));
      m.SaveToStream(f);
      m.Free;

      for i := 0 to lv_tracer.Items.Count - 1 do
      begin
        t := t_trace_debug_info(lv_tracer.Items[i].Data);
        if t <> nil then
          t.saveToStream(f)
        else
          emptytracedebug.saveToStream(f);
      end;

      beep;

      current_tracefilename := extractfilename(savedialog1.filename);

      Caption := rs_tracer + ':' + current_tracefilename;
    finally
      f.Free;
      emptytracedebug.Free;
    end;
  end;
end;

function bytes_to_lua_byte_table_string(bytes: PByteArray; size: integer): string;
var
  i: integer;
begin
  Result := '{';
  for i := 0 to size - 1 do
  begin
    if i > 0 then
      Result := Result + ',' + IntToStr(bytes[i])
    else
      Result := Result + IntToStr(bytes[i]);
  end;

  Result := Result + '}';
end;

procedure tfrm_tracer.MenuItem4Click(Sender: TObject);
var
  i: integer;
  c: pointer;
  check: boolean;
  searchstring: string;

  script: TStringList = nil;
  uses_referenced_address: boolean = False;
  uses_referenced_bytes: boolean = False;
  uses_instruction: boolean = False;
begin
  if find_dialog = nil then
  begin
    find_dialog := tfrm_find_dialog.Create(Self);
    find_dialog.show_case_sensitive := False;
  end;

  if (Sender = mi_search_next) then
    check := True
  else
  begin
    find_dialog.FindText := lastsearchstring;
    find_dialog.Description := rs_type_the_lua_condition_you_want_to_search_for_example_eax0x1;
    check := find_dialog.Execute;

    lastsearchstring := find_dialog.FindText;
  end;

  if check then
  begin
    searchstring := 'return ' + lastsearchstring;
    uses_referenced_address := searchstring.Contains('referencedAddress');
    uses_referenced_bytes := searchstring.Contains('referencedBytes');
    uses_instruction := searchstring.Contains('instruction');

    script := TStringList.Create;
    script.Text := searchstring;

    script.Insert(0, '');
    script.Insert(1, '');
    script.Insert(2, '');

    stopsearch := False;
    progressbar1.Position := 0;
    progressbar1.Max := lv_tracer.items.Count;
    pnl_search.Visible := True;

    if find_dialog.direction = fd_down then
    begin
      if lv_tracer.Selected = nil then
        i := 0
      else
        i := lv_tracer.Selected.AbsoluteIndex + 1;

      while (i < lv_tracer.items.Count) and (not stopsearch) do
      begin
        c := t_trace_debug_info(lv_tracer.Items[i].Data).context;
        if c <> nil then
        begin
          if uses_referenced_address then
            script[0] := 'local referencedAddress=0x' + inttohex(
              t_trace_debug_info(lv_tracer.Items[i].Data).referenced_address, 8);

          if uses_referenced_bytes then
            script[1] := 'local referencedBytes=' + bytes_to_lua_byte_table_string(
              t_trace_debug_info(lv_tracer.Items[i].Data).bytes,
              t_trace_debug_info(lv_tracer.Items[i].Data).bytesize);

          if uses_instruction then
            script[2] := 'local instruction=[[' + t_trace_debug_info(
              lv_tracer.Items[i].Data).instruction + ' ]]';

          if check_if_condition_is_met_context(0, c, script.Text) then
          begin
            lv_tracer.Items[i].Selected := True;
            lv_tracer.MakeSelectionVisible;
            lv_tracer_click(lv_tracer);
            break;
          end;

          Inc(i);
          if (i mod 50) = 0 then application.ProcessMessages;

        end;
      end;
    end
    else
    begin
      if lv_tracer.Selected = nil then
        i := lv_tracer.items.Count - 1
      else
        i := lv_tracer.Selected.AbsoluteIndex - 1;

      while (i >= 0) and (not stopsearch) do
      begin
        c := t_trace_debug_info(lv_tracer.Items[i].Data).context;
        if c <> nil then
        begin
          if uses_referenced_address then
            script[0] := 'local referencedAddress=0x' + inttohex(
              t_trace_debug_info(lv_tracer.Items[i].Data).referenced_address, 8);

          if uses_referenced_bytes then
            script[1] := 'local referencedBytes=' + bytes_to_lua_byte_table_string(
              t_trace_debug_info(lv_tracer.Items[i].Data).bytes,
              t_trace_debug_info(lv_tracer.Items[i].Data).bytesize);

          if uses_instruction then
            script[2] := 'local instruction=[[' + t_trace_debug_info(
              lv_tracer.Items[i].Data).instruction + ']]';

          if check_if_condition_is_met_context(0, c, script.Text) then
          begin
            lv_tracer.Items[i].Selected := True;
            lv_tracer.MakeSelectionVisible;
            lv_tracer_click(lv_tracer);
            break;
          end;

          Dec(i);
          if (i mod 50) = 0 then application.ProcessMessages;

        end;
      end;
    end;

    pnl_search.Visible := False;
  end;

  if script <> nil then
    FreeAndNil(script);
end;

procedure tfrm_tracer.panel1_click(Sender: TObject);
begin

end;

procedure tfrm_tracer.FormClose(Sender: TObject; var Action: TCloseAction);
var
  i: integer;
begin

  if debuggerthread <> nil then
    debuggerthread.stop_break_and_trace(self);

  if comparetv <> nil then
  begin
    cleanuptv(comparetv);
    FreeAndNil(comparetv);
  end;

  cleanuptv(lv_tracer);

  action := cafree;

  if deengvm_status_updater <> nil then
  begin
    deengvm_cloak_traceonbp_stoptrace;
    FreeAndNil(deengvm_status_updater);
  end;

  if physicaladdress <> 0 then
    deengvm_cloak_traceonbp_remove(physicaladdress);
end;

procedure tfrm_tracer.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_tracer.FormDestroy(Sender: TObject);
var
  x: array of integer;
begin

  if da <> nil then
    da.Free;

  {$ifdef windows}
  if dacr3<>nil then
    dacr3.free;
  {$endif}

  setlength(x, 1);
  x[0] := panel1.Width;

  saveformposition(self, x);
end;

procedure tfrm_tracer.configuredisplay;
var
  i: integer;
  l: tlabel;
  gpr: p_context_element_register_list;
  specialized: p_context_element_register_list;
  flags: p_context_element_register_list;
  pcindex: integer;
begin
  pcindex := -1;
  if not isConfigured then
  begin

    while pnl_registers.ControlCount > 0 do
      pnl_registers.Controls[0].Free;

    while pnl_flags.ControlCount > 0 do
      pnl_flags.Controls[0].Free;

    while pnl_segments.ControlCount > 0 do
      pnl_segments.Controls[0].Free;

    gpr := contexthandler.get_general_purpose_registers;
    setlength(gp_rlabels, length(gpr^));
    for i := 0 to length(gpr^) - 1 do
    begin
      l := tlabel.Create(self);
      gp_rlabels[i] := l;
      l.parent := pnl_registers;
      l.parentfont := True;
      l.parentcolor := False;
      l.cursor := crHandPoint;
      l.tag := ptruint(@gpr^[i]);
      l.OnDblClick := eax_label_dbl_click;
      l.OnMouseDown := register_mouse_down;

      if contexthandler.instruction_pointer_register = @gpr^[i] then
        pcindex := i;
    end;

    specialized := contexthandler.get_specialized_registers;
    if specialized <> nil then
    begin
      setlength(Specializedlabels, length(specialized^));
      for i := 0 to length(specialized^) - 1 do
      begin
        l := tlabel.Create(self);
        Specializedlabels[i] := l;
        l.parent := pnl_segments;
        l.parentfont := True;
        l.parentcolor := False;
        l.tag := ptruint(@specialized^[i]);
      end;
    end;

    flags := contexthandler.get_general_purpose_flags;
    if flags <> nil then
    begin
      setlength(Flagslabels, length(flags^));
      for i := 0 to length(flags^) - 1 do
      begin
        l := tlabel.Create(self);
        Flagslabels[i] := l;
        l.parent := pnl_flags;
        l.parentfont := True;
        l.parentcolor := False;
        l.tag := ptruint(@flags^[i]);
      end;
    end;

    isConfigured := True;
  end;
end;

procedure tfrm_tracer.lv_tracer_click(Sender: TObject);
var
  temp: string;
  context: pointer;
  t: t_trace_debug_info;
  prefix: char;

  t2: t_trace_debug_info;
  c: tcontrol;
  r: p_context_element_register;
  i: integer;
begin
  configuredisplay;

  if lv_tracer.selected <> nil then
  begin
    t := t_trace_debug_info(lv_tracer.selected.Data);
    if t <> nil then
    begin
      t2 := nil;
      if (comparetv <> nil) and (t.compareindex <> -1) and (t.compareindex < comparetv.Items.Count) then
        t2 := t_trace_debug_info(comparetv.items[t.compareindex].Data);

      lbl_instruction.Caption := t.instruction;
      if dereference then
      begin
        if t.referenced_address <> 0 then
          lbl_addressed.Caption := inttohex(t.referenced_address, 8) + ' = ' +
            DataToString(t.bytes, t.bytesize, t.datatype)
        else
          lbl_addressed.Caption := ' ';
      end else
        lbl_addressed.Caption := ' ';

      context := t.context;
      for i := 0 to pnl_registers.ControlCount - 1 do
      begin
        c := pnl_registers.Controls[i];

        if c is TLabel then
        begin
          r := p_context_element_register(c.Tag);
          temp := padleft(r^.Name, contexthandler.general_purpose_register_max_char_count) + ' ' +
            r^.get_full_value_string(context);
          if (t2 <> nil) and (r^.getValue(t2.context) <> r^.getValue(t.context)) then
            temp := temp + ' <> ' + r^.get_full_value_string(t2.context);

          if temp <> c.Caption then
          begin
            c.font.color := clred;
            c.Caption := temp;
          end
          else
            c.font.color := clWindowtext;
        end;
      end;

      for i := 0 to pnl_flags.ControlCount - 1 do
      begin
        c := pnl_flags.Controls[i];

        if c is TLabel then
        begin
          r := p_context_element_register(c.Tag);
          temp := padleft(r^.Name, contexthandler.general_purpose_flag_max_char_count) +
            ' ' + r^.get_full_value_string(context);
          if (t2 <> nil) and (r^.getValue(t2.context) <> r^.getValue(t.context)) then
            temp := temp + ' <> ' + r^.get_full_value_string(t2.context);

          if temp <> c.Caption then
          begin
            c.font.color := clred;
            c.Caption := temp;
          end
          else
            c.font.color := clWindowtext;
        end;
      end;

      for i := 0 to pnl_segments.ControlCount - 1 do
      begin
        c := pnl_segments.Controls[i];

        if c is TLabel then
        begin
          r := p_context_element_register(c.Tag);
          temp := r^.Name + ' ' + r^.get_full_value_string(context);
          if temp <> c.Caption then
          begin
            c.font.color := clred;
            c.Caption := temp;
          end
          else
            c.font.color := clWindowtext;
        end;
      end;

      if fpp <> nil then
        fpp.set_context_pointer(context);

      if Stackview <> nil then
        updatestackview;

    end;

  end;
end;

procedure tfrm_tracer.updatestackview;
var
  di: t_trace_debug_info;
begin
  if (Stackview <> nil) and (lv_tracer.selected <> nil) and (Stackview.Visible) then
  begin

    di := t_trace_debug_info(lv_tracer.selected.Data);
    if (di <> nil) and (di.stack.stack <> nil) then
      StackView.set_context_pointer(di.context, di.stack.stack, di.stack.savedsize);
  end;
end;

procedure tfrm_tracer.eax_label_dbl_click(Sender: TObject);
var
  s: string;
begin
  s := tlabel(Sender).Caption;
  s := copy(s, 5, length(s) - 4);

  memory_browser.memoryaddress := str_to_q_word_ex('$' + s);
end;

procedure tfrm_tracer.lv_tracer_dbl_click(Sender: TObject);
var
  a: ptruint;
  syma: ptruint;
  sym: string;
  i: integer;
  e: boolean;
begin

  if (lv_tracer.selected <> nil) and (lv_tracer.selected.Data <> nil) then
  begin
    syma := 0;
    a := contexthandler.instruction_pointer_register^.getValue(
      t_trace_debug_info(lv_tracer.selected.Data).context);
    e := True;
    i := RPos(' - ', lv_tracer.Selected.Text);
    if i > 0 then
    begin
      sym := copy(lv_tracer.Selected.Text, 1, i);
      sym := trim(sym);

      if sym <> '' then
        syma := symhandler.get_address_from_name(sym, False, e);
    end;

    if not e then
      memory_browser.disassemblerview.selected_address := syma
    else
      memory_browser.disassemblerview.selected_address := a;
  end;
end;

procedure tfrm_tracer.panel1_resize(Sender: TObject);
begin
  panel7.Top := (panel1.ClientHeight div 2) - panel7.Height;
  if panel7.top < (pnl_flags.top + pnl_flags.Height) then
    panel7.top := pnl_flags.top + pnl_flags.Height;
end;

procedure tfrm_tracer.sb_show_floats_click(Sender: TObject);
begin
  if (lv_tracer.selected = nil) or (lv_tracer.selected.Data = nil) then exit;

  if fpp = nil then
  begin
    fpp := frmFloatingPointPanelUnit.tfrm_floating_point_panel.Create(self);
  end;

  fpp.Left := self.left + self.Width;
  fpp.Top := self.top;
  fpp.set_context_pointer(t_trace_debug_info(lv_tracer.selected.Data).context);
  fpp.Show;
end;

procedure apply_font_color(control: TControl; color: TColor);
var
  i: integer;
  wc: twincontrol;
begin
  control.font.color := color;
  if control is TWinControl then
  begin
    wc := TWinControl(control);
    for i := 0 to wc.ControlCount - 1 do
      apply_font_color(wc.Controls[i], color);
  end;

end;

procedure tfrm_tracer.FormShow(Sender: TObject);
var
  minwidth: integer;
begin
  panel1.Font.Size := 10;

  lbl_instruction.font.size := 10;
  sb_show_floats.font.size := 10;
  sb_show_stack.font.size := 10;
  button1.Font.size := 10;
  pnl_registers.font.size := 10;
  pnl_flags.Font.size := 10;
  pnl_segments.font.size := 10;

  apply_font_color(Panel1, font.color);

  panel1_resize(panel1);

  if not loadedformpos then
  begin
    minwidth := panel1.Canvas.TextWidth(' XXX XXXXXXXXXXXXXXXX   XX X ');
    if panel1.Width < minwidth then
      panel1.Width := minwidth + 4;

    minwidth := lv_tracer.canvas.textwidth('XXXXXXXX - XXX XXX XXXXXXXXXXXXX');
    if lv_tracer.Width < minwidth then
      Width := Width + (minwidth - lv_tracer.Width);

  end;
end;

procedure tfrm_tracer.sb_show_stack_click(Sender: TObject);
begin
  if Stackview = nil then
    stackview := tfrm_stack_view.Create(self);

  stackview.Show;

  updatestackview;
end;

function frm_tracer_get_entry(L: PLua_state): integer; cdecl;
var
  f: tfrm_tracer;
  i: integer;

  e: t_trace_debug_info;
  t: integer;

  ct: integer;
  ch: t_context_info;
begin
  f := luaclass_get_class_object(L);
  i := lua_tointeger(L, 1);

  Result := 0;
  e := f.Entry[i];
  if e = nil then
    exit(0);

  lua_newtable(L);
  t := lua_gettop(L);

  lua_pushstring(L, 'address');

  lua_pushinteger(L, e.contexthandler.instruction_pointer_register^.getValue(e.context));
  lua_settable(L, t);

  lua_pushstring(L, 'selected');
  if (i >= 0) and (i < f.lv_tracer.Items.Count) then
    lua_pushboolean(L, f.lv_tracer.Items[i].Selected)
  else
    lua_pushboolean(L, False);
  lua_settable(L, t);

  lua_pushstring(L, 'instruction');
  lua_pushstring(L, e.instruction);
  lua_settable(L, t);

  lua_pushstring(L, 'instructionSize');
  lua_pushinteger(L, e.instructionsize);
  lua_settable(L, t);

  lua_pushstring(L, 'referencedAddress');
  lua_pushinteger(L, e.referenced_address);
  lua_settable(L, t);

  lua_pushstring(L, 'context');
  lua_pushcontext(L, e.context);
  lua_settable(L, t);

  lua_pushstring(L, 'referencedData');
  create_byte_table_from_pointer(L, e.bytes, e.bytesize);
  lua_settable(L, t);

  lua_pushstring(L, 'hasStackSnapshot');
  lua_pushboolean(L, e.stack.stack <> nil);
  lua_settable(L, t);

  Result := 1;
end;

function frm_tracer_get_stack(L: PLua_state): integer; cdecl;
var
  f: tfrm_tracer;
  i: integer;

  e: t_trace_debug_info;
begin
  f := luaclass_get_class_object(L);
  i := lua_tointeger(L, 1);

  Result := 0;
  e := f.Entry[i];
  if (e = nil) or (e.stack.stack = nil) then
    exit(0);

  create_byte_table_from_pointer(L, pbytearray(e.stack.stack), e.stack.savedsize);
  Result := 1;
end;

procedure frm_tracer_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  custom_form_add_meta_data(L, metatable, userdata);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Entry', frm_tracer_get_entry, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'StackEntry',
    frm_tracer_get_stack, nil);

end;

initialization
  registerclass(tfrm_tracer);
  luaclass_register(tfrm_tracer, frm_tracer_add_meta_data);

  {$i frmTracerUnit.lrs}

end.
