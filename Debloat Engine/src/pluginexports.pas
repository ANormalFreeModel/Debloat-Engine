unit pluginexports;

{$MODE Delphi}

interface

uses {$ifdef darwin}macport,macportdefines,{$endif}
  {$ifdef windows}jwawindows, windows,{$endif}
  ExtCtrls, ComCtrls, Graphics, Forms, StdCtrls, SysUtils, Controls,
  SyncObjs, Dialogs, LCLIntf, Classes, autoassembler,
  CEFuncProc, NewKernelHandler, CEDebugger, plugin, Math,
  debugHelper, debuggertypedefinitions, typinfo, ceguicomponents, strutils,
  commonTypeDefs, luahandler, lua, betterControls;

type
  t_plugin_func = function(parameters: pointer): pointer;

function plugin_sync(func: t_plugin_func; parameters: pointer): pointer; stdcall;

procedure ce_showmessage(s: pchar); stdcall;
function ce_registerfunction(pluginid, functiontype: integer; init: pointer): integer; stdcall;
function ce_unregisterfunction(pluginid, functionid: integer): BOOL; stdcall;
function ce_auto_assemble(s: pchar): BOOL; stdcall;
function ce_get_main_window_handle: thandle; stdcall;
function ce_change_registers_at_address(address: ptrUint;
  changereg: p_register_modification_bp): BOOL; stdcall;

function ce_assembler(address: ptrUint; instruction: pchar; output: PByteArray;
  maxlength: integer; actualsize: pinteger): BOOL; stdcall;
function ce_disassembler(address: ptrUint; output: pchar; maxsize: integer): BOOL; stdcall;
function ce_disassemble(address: pptrUint; output: pchar; maxsize: integer): BOOL; stdcall;
function ce_previous_opcode(address: ptrUint): ptrUint; stdcall;
function ce_next_opcode(address: ptrUint): ptrUint; stdcall;
function ce_inject_dll(dllname: pchar; function_to_call: pchar): BOOL; stdcall;
function ce_processlist(listbuffer: pchar; listsize: integer): BOOL; stdcall;
function ce_reloadsettings: BOOL; stdcall;
function ce_getaddressfrompointer(baseaddress: ptrUint; offset_count: integer;
  offsets: PDwordArray): dword; stdcall;

function ce_freezemem(address: ptrUint; size: integer): integer; stdcall;
function ce_unfreezemem(id: integer): BOOL; stdcall;

function ce_sym_address_to_name(address: ptrUint; Name: pchar; maxnamesize: integer): BOOL; stdcall;
function ce_sym_name_to_address(Name: pchar; address: PPtrUInt): BOOL; stdcall;
function ce_generate_api_hook_script(address, addresstojumpto, addresstogetnewcalladdress,
  script: pchar; maxscriptsize: integer): BOOL; stdcall;

function ce_load_module(modulepath: pchar; exportlist: pchar; maxsize: pinteger): BOOL; stdcall;
function ce_create_table_entry: pointer; stdcall;
function ce_get_table_entry(description: pchar): pointer; stdcall;
function ce_memrec_set_description(memrec: pointer; description: pchar): BOOL; stdcall;
function ce_memrec_get_description(memrec: pointer): pchar; stdcall;
function ce_memrec_get_address(memrec: pointer; address: pptruint; offsets: PDwordArray;
  maxoffsets: integer; needed_offsets: pinteger): BOOL; stdcall;
function ce_memrec_set_address(memrec: pointer; address: pchar; offsets: PDwordArray;
  offset_count: integer): BOOL; stdcall;
function ce_memrec_get_type(memrec: pointer): integer; stdcall;
function ce_memrec_set_type(memrec: pointer; vtype: integer): BOOL; stdcall;
function ce_memrec_get_value(memrec: pointer; Value: pchar; maxsize: integer): BOOL; stdcall;
function ce_memrec_set_value(memrec: pointer; Value: pchar): BOOL; stdcall;
function ce_memrec_get_script(memrec: pointer): pchar; stdcall;
function ce_memrec_set_script(memrec: pointer; script: pchar): BOOL; stdcall;
function ce_memrec_is_selected(memrec: pointer): BOOL; stdcall;
function ce_memrec_is_frozen(memrec: pointer): BOOL; stdcall;
function ce_memrec_freeze(memrec: pointer; direction: integer): BOOL; stdcall;
function ce_memrec_unfreeze(memrec: pointer): BOOL; stdcall;
function ce_memrec_set_color(memrec: pointer; color: TColor): BOOL; stdcall;
function ce_memrec_append_to_entry(memrec1: pointer; memrec2: pointer): BOOL; stdcall;
function ce_memrec_delete(memrec: pointer): BOOL; stdcall;
function ce_get_process_id_from_process_name(Name: pchar): DWORD; stdcall;
function ce_open_process(pid: dword): BOOL; stdcall;
function ce_debug_process(debuggerinterface: integer): BOOL; stdcall;
procedure ce_pause; stdcall;
procedure ce_unpause; stdcall;

function ce_debug_set_breakpoint(address: ptruint; size: integer;
  trigger: t_breakpoint_trigger): BOOL; stdcall;
function ce_debug_remove_breakpoint(address: ptruint): BOOL; stdcall;
function ce_debug_continue_from_breakpoint(continue_option: t_continue_option): BOOL; stdcall;

procedure ce_close_ce; stdcall;
procedure ce_hide_all_ce_windows; stdcall;
procedure ce_unhide_main_c_ewindow; stdcall;
function ce_create_form(Visible: boolean): pointer; stdcall;
procedure ce_form_center_screen(f: pointer); stdcall;
procedure ce_form_hide(f: pointer); stdcall;
procedure ce_form_show(f: pointer); stdcall;
procedure ce_form_on_close(frm: pointer; f: pointer); stdcall;
procedure ce_form_on_close_lua(frm: pointer; f: integer);

function ce_create_panel(owner: pointer): pointer; stdcall;
function ce_create_group_box(owner: pointer): pointer; stdcall;
function ce_create_button(owner: pointer): pointer; stdcall;
function ce_create_image(owner: pointer): pointer; stdcall;
function ce_image_load_image_from_file(image: pointer; filename: pchar): BOOL; stdcall;
procedure ce_image_transparent(image: pointer; transparent: boolean); stdcall;
procedure ce_image_stretch(image: pointer; stretch: boolean); stdcall;

function ce_create_label(owner: pointer): pointer; stdcall;
function ce_create_edit(owner: pointer): pointer; stdcall;
function ce_create_memo(owner: pointer): pointer; stdcall;
function ce_create_timer(owner: pointer): pointer; stdcall;
procedure ce_timer_set_interval(timer: pointer; interval: integer); stdcall;
procedure ce_timer_on_timer(t: pointer; f: pointer); stdcall;
procedure ce_timer_on_timer_lua(t: pointer; f: integer);
procedure ce_control_set_caption(control: pointer; Caption: pchar); stdcall;
function ce_control_get_caption(control: pointer; Caption: pchar; maxsize: integer): BOOL; stdcall;
procedure ce_control_set_position(control: pointer; x, y: integer); stdcall;
function ce_control_get_x(control: pointer): integer; stdcall;
function ce_control_get_y(control: pointer): integer; stdcall;
procedure ce_control_set_size(control: pointer; Width, Height: integer); stdcall;
function ce_control_get_width(control: pointer): integer; stdcall;
function ce_control_get_height(control: pointer): integer; stdcall;
procedure ce_control_set_align(control: pointer; align: integer); stdcall;
procedure ce_control_on_click(c: pointer; f: pointer); stdcall;
procedure ce_control_on_click_lua(c: pointer; f: integer); stdcall;

procedure ce_object_destroy(o: pointer); stdcall;
function ce_message_dialog(message: pchar; messagetype: integer;
  buttoncombination: integer): integer; stdcall;
function ce_message_dialog_lua(message: pchar; messagetype: integer;
  buttoncombination: TMsgDlgButtons): integer;
function ce_speedhack_set_speed(speed: single): BOOL; stdcall;

function ce_get_auto_attach_list: pointer; stdcall;
function ce_stringlist_get_count(c: pointer): integer; stdcall;
procedure ce_stringlist_add(c: pointer; s: pchar); stdcall;
procedure ce_stringlist_remove(c: pointer; s: pchar); stdcall;

function ce_create_process(path, params: pchar; debug, breakonentry: BOOL): BOOL; stdcall;

function ce_get_propertylist(c: TObject): pointer; stdcall;
function ce_set_property(c: TObject; propertyname: pchar; Value: pchar): BOOL; stdcall;
function ce_get_property(c: TObject; propertyname: pchar; Value: pchar;
  maxsize: integer): integer; stdcall;

function plugin_checksynchronize(timeout: integer): boolean; stdcall;
procedure plugin_processmessages; stdcall;
function plugin_getluastate: Plua_State; stdcall;

implementation

uses MainUnit, MainUnit2, AdvancedOptionsUnit, Assemblerunit, disassembler,
  frmModifyRegistersUnit, formsettingsunit, symbolhandler, frmautoinjectunit,
  {$ifdef windows}manualModuleLoader,{$endif} MemoryRecordUnit, MemoryBrowserFormUnit,
  ProcessHandlerUnit, ProcessList, BreakpointTypeDef;

resourcestring
  rs_load_module_failed = 'LoadModule failed';
  rs_plugin_address = 'Plugin Address';

var
  plugindisassembler: t_disassembler;

type
  t_notify_call2 = procedure(Sender: TObject); stdcall;

type
  t_component_function_handler_class = class
  private
    lowestfreetag: integer;
    Components: array of record
      Component: TObject;
      OnClick: t_notify_call2;
      OnClose: t_notify_call2;
      OnTimer: t_notify_call2;
      lua_on_click: integer;
      lua_on_close: integer;
      lua_on_timer: integer;
      end;
    procedure OnClick(Sender: TObject);
    procedure OnClose(Sender: TObject; var Action: TCloseAction);
    procedure OnTimer(Sender: TObject);
  public
    function input_component(c: TComponent): integer;
    procedure removeComponent(c: TComponent);
    procedure default_on_close(Sender: TObject; var Action: TCloseAction);

    procedure setOnClick(control: Tcontrol; function_to_call: pointer; luafunction: integer);
    procedure setOnClose(control: TForm; function_to_call: pointer; luafunction: integer);
    procedure setOnTimer(control: TTimer; function_to_call: pointer; luafunction: integer);
    constructor Create;
  end;

var
  component_function_handler_class: t_component_function_handler_class;

constructor t_component_function_handler_class.Create;
var
  i: integer;
begin
  lowestfreetag := 0;
  setlength(Components, 16);

  for i := 0 to 15 do
    Components[i].component := nil;
end;

procedure t_component_function_handler_class.removeComponent(c: TComponent);
begin
  if c <> nil then
  begin
    if lowestfreetag > c.tag then
      lowestfreetag := c.tag;

    Components[c.Tag].Component := nil;
  end;

end;

function t_component_function_handler_class.input_component(c: TComponent): integer;
var
  i, j: integer;
begin

  for i := lowestfreetag to length(Components) - 1 do
    if Components[i].Component = nil then
    begin
      Components[i].component := c;
      c.tag := i;
      Result := i;
      if lowestfreetag >= i then
        lowestfreetag := i + 1;
      exit;
    end;

  j := length(Components);
  setlength(Components, length(Components) * 2);
  for i := j to length(Components) - 1 do
    Components[i].component := nil;

  Components[j].component := c;
  c.tag := j;
  Result := j;
  if lowestfreetag >= j then
    lowestfreetag := j + 1;
end;

procedure t_component_function_handler_class.OnClick(Sender: TObject);
begin
  if assigned(Components[TControl(Sender).tag].onclick) then
    Components[TControl(Sender).tag].onclick(Sender)
  else
    lua_on_notify(Components[TControl(Sender).tag].lua_on_click, Sender);
end;

procedure t_component_function_handler_class.OnClose(Sender: TObject; var Action: TCloseAction);
begin
  if assigned(Components[TControl(Sender).tag].onClose) then
    Components[TControl(Sender).tag].onClose(Sender)
  else
    lua_on_notify(Components[TControl(Sender).tag].lua_on_close, Sender);

  action := caFree;
end;

procedure t_component_function_handler_class.default_on_close(Sender: TObject;
  var Action: TCloseAction);
begin
  Action := cafree;
end;

procedure t_component_function_handler_class.OnTimer(Sender: TObject);
begin
  if assigned(Components[TControl(Sender).tag].onTimer) then
    Components[TControl(Sender).tag].onTimer(Sender)
  else
    lua_on_notify(Components[TControl(Sender).tag].lua_on_timer, Sender);
end;

procedure t_component_function_handler_class.setOnClick(control: TControl;
  function_to_call: pointer; luafunction: integer);
begin
  control.OnClick := OnClick;
  if function_to_call <> nil then
    Components[control.tag].OnClick := function_to_call
  else
  begin
    Components[control.tag].OnClick := nil;
    Components[control.tag].lua_on_click := luafunction;
  end;

end;

procedure t_component_function_handler_class.setOnClose(control: TForm;
  function_to_call: pointer; luafunction: integer);
begin
  control.OnClose := OnClose;
  if function_to_call <> nil then
    Components[control.tag].OnClose := function_to_call
  else
  begin
    Components[control.tag].OnClose := nil;
    Components[control.tag].lua_on_close := luafunction;
  end;

end;

procedure t_component_function_handler_class.setOnTimer(control: TTimer;
  function_to_call: pointer; luafunction: integer);
begin
  control.OnTimer := OnTimer;
  control.Enabled := True;

  if function_to_call <> nil then
    Components[control.tag].OnTimer := function_to_call
  else
  begin
    Components[control.tag].OnTimer := nil;
    Components[control.tag].lua_on_timer := luafunction;
  end;

end;

type
  t_freeze_mem_entry = record
    id: integer;
    address: ptrUint;
    originalbytes: array of byte;
  end;

type
  t_freeze_mem = class(tthread)
  private
  public
    addresslist: array of t_freeze_mem_entry;
    interval: integer;
    cs: TCriticalSection;
    constructor Create(suspended: boolean);
    procedure Execute; override;
  end;

procedure t_freeze_mem.Execute;
var
  i: integer;
  x: ptruint;
begin
  while not terminated do
  begin
    cs.Enter;
    for i := 0 to length(addresslist) - 1 do
      writeprocessmemory(processhandle, pointer(addresslist[i].address),
        @addresslist[i].originalbytes[0], length(addresslist[i].originalbytes), x);
    cs.Leave;

    sleep(interval);
  end;
end;

constructor t_freeze_mem.Create(suspended: boolean);
begin
  cs := TCriticalSection.Create;
  inherited Create(suspended);
end;

var
  freeze_mem: t_freeze_mem;

function ce_showmessage2(params: pointer): pointer;
begin

  if params <> nil then
  begin
    ShowMessage(PChar(params));
    Result := pointer(1);
  end
  else
    Result := pointer(0);
end;

procedure ce_showmessage(s: pchar); stdcall;
begin
  plugin_sync(ce_showmessage2, s);

end;

function ce_generate_api_hook_script(address, addresstojumpto, addresstogetnewcalladdress,
  script: pchar; maxscriptsize: integer): BOOL; stdcall;
var
  s: TStringList;
begin

  Result := False;
  s := TStringList.Create;
  try
    try
      generate_api_hook_script(s, address, addresstojumpto, addresstogetnewcalladdress);

      if (length(s.Text) + 1) > maxscriptsize then
      begin
        CopyMemory(script, s.GetText, maxscriptsize);
      end
      else
        CopyMemory(script, s.GetText, length(s.Text) + 1);

      script[maxscriptsize - 1] := #0;

      Result := True;
    except

    end;
  finally
    s.Free;
  end;
end;

function ce_sym_address_to_name(address: ptrUint; Name: pchar; maxnamesize: integer): BOOL; stdcall;
var
  s: string;
  l: integer;
begin
  Result := False;
  try
    s := symhandler.get_name_from_address(address, True, True, False);

    l := min(maxnamesize - 1, length(s));
    copymemory(Name, @s[1], l);

    Name[l] := #0;

    Result := True;
  except

  end;
end;

function ce_sym_name_to_address(Name: pchar; address: PPtrUInt): BOOL; stdcall;
var
  haserror: boolean;
begin
  address^ := symhandler.get_address_from_name(Name, False, haserror);
  Result := not haserror;
end;

function ce_reloadsettings: BOOL; stdcall;
begin
  mainunit2.load_settings_from_registry;
  Result := True;
end;

function ce_getaddressfrompointer(baseaddress: ptrUint; offset_count: integer;
  offsets: PDwordArray): dword; stdcall;
var
  a, b: ptrUint;
  x: ptruint;
  i: integer;
begin
  Result := 0;
  a := baseaddress;
  i := 0;
  while (i < offset_count) do
  begin
    b := 0;
    if not readprocessmemory(processhandle, pointer(a), @b, processhandler.pointersize, x) then exit;
    a := b;

    Inc(a, offsets[i]);
    Inc(i);
  end;

  Result := a;
end;

function ce_freezemem(address: ptrUint; size: integer): integer; stdcall;
var
  b: array of byte;
  x: ptruint;
  i, j: integer;
  maxid: integer;
begin
  Result := -1;

  if freeze_mem = nil then
  begin
    freeze_mem := t_freeze_mem.Create(True);
    freeze_mem.interval := mainform.freeze_timer.Interval;
    freeze_mem.start;
  end;

  setlength(b, size);
  if readprocessmemory(processhandle, pointer(address), @b[0], size, x) then
  begin
    maxid := 1;
    freeze_mem.cs.Enter;

    for i := 0 to length(freeze_mem.addresslist) - 1 do
      if maxid <= freeze_mem.addresslist[i].id then maxid := freeze_mem.addresslist[i].id + 1;

    i := length(freeze_mem.addresslist);
    setlength(freeze_mem.addresslist, i + 1);

    freeze_mem.addresslist[i].id := maxid;
    freeze_mem.addresslist[i].address := address;
    setlength(freeze_mem.addresslist[i].originalbytes, size);
    for j := 0 to size - 1 do
      freeze_mem.addresslist[i].originalbytes[j] := b[j];

    freeze_mem.cs.Leave;

    Result := maxid;
  end;

  setlength(b, 0);

end;

function ce_unfreezemem(id: integer): BOOL; stdcall;
var
  i, j: integer;
begin
  Result := False;
  if freeze_mem = nil then exit;

  freeze_mem.cs.Enter;
  for i := 0 to length(freeze_mem.addresslist) - 1 do
    if freeze_mem.addresslist[i].id = id then
    begin
      setlength(freeze_mem.addresslist[i].originalbytes, 0);
      for j := i to length(freeze_mem.addresslist) - 2 do
        freeze_mem.addresslist[j] := freeze_mem.addresslist[j + 1];

      setlength(freeze_mem.addresslist, length(freeze_mem.addresslist) - 1);
      Result := True;
      break;
    end;

  freeze_mem.cs.Leave;
end;

function ce_processlist(listbuffer: pchar; listsize: integer): BOOL; stdcall;
var
  snap_handle: THandle;
  process_entry: ProcessEntry32;
  Check: boolean;
  s: string;
  s2: string;

  {$ifdef darwin}
    pl: tstringstream;
  {$endif}
begin
  {$ifdef windows}
  result:=true;
  s2:='';

  snap_handle:=CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0);
  try
    If snap_handle>0 then
    begin
      process_entry.dwSize:=SizeOf(process_entry);
      Check:=Process32First(snap_handle,process_entry);
      while check do
      begin
        if process_entry.th32ProcessID<>0 then
        begin
          s:=inttohex(process_entry.th32ProcessID,8)+'-'+ExtractFilename(process_entry.szExeFile);
          if (length(s)+2)<(listsize-length(s2)) then
          begin
            if s2='' then s2:=s else s2:=s2+#13#10+s;
          end
          else
          begin
            result:=false;
            break;
          end;
        end;

        check:=Process32Next(snap_handle,process_entry);
      end;

      if (listsize-length(s2))>=0 then
      begin
        copymemory(listbuffer,@s2[1],length(s2));
        listbuffer[length(s2)]:=#0;
      end;
    end;
  finally
    closehandle(snap_handle);
  end;
  {$else}
  Result := False;
  {$endif}

end;

function ce_inject_dll(dllname: pchar; function_to_call: pchar): BOOL; stdcall;
var
  dllname_s, functiontocall_s: string;
begin
  try
    dllname_s := dllname;
    functiontocall_s := function_to_call;
    inject_dll(dllname_s, functiontocall_s);
    symhandler.reinitialize;
    symhandler.waitforsymbolsloaded;
    Result := True;
  except
    on e: Exception do
    begin
      outputdebugstring('ce_InjectDLL(''' + dllname + ''',''' + function_to_call +
''') error: ' + e.Message);
      Result := False;
    end;

  end;
end;

function ce_change_registers_at_address(address: ptrUint;
  changereg: p_register_modification_bp): BOOL; stdcall;
var
  frm_modify_registers: tfrm_modify_registers;
begin
  Result := False;

  if (not startdebuggerifneeded) then exit;

  frm_modify_registers := tfrm_modify_registers.Create(nil, address);

  with frm_modify_registers do
  begin
    if changereg.change_eax then
      edt_eax.Text := inttohex(changereg.new_eax, 8);

    if changereg.change_ebx then
      edt_ebx.Text := inttohex(changereg.new_ebx, 8);

    if changereg.change_ecx then
      edt_ecx.Text := inttohex(changereg.new_ecx, 8);

    if changereg.change_edx then
      edt_edx.Text := inttohex(changereg.new_edx, 8);

    if changereg.change_esi then
      edt_esi.Text := inttohex(changereg.new_esi, 8);

    if changereg.change_edi then
      edt_edi.Text := inttohex(changereg.new_edi, 8);

    if changereg.change_ebp then
      edt_ebp.Text := inttohex(changereg.new_ebp, 8);

    if changereg.change_esp then
      edt_esp.Text := inttohex(changereg.new_esp, 8);

    if changereg.change_eip then
      edt_eip.Text := inttohex(changereg.new_eip, 8);
    {$ifdef cpu64}
    if changereg.change_r8 then
      edt_r8.Text:=inttohex(changereg.new_r8,8);

    if changereg.change_r9 then
      edt_r9.Text:=inttohex(changereg.new_r9,8);

    if changereg.change_r10 then
      edt_r10.Text:=inttohex(changereg.new_r10,8);

    if changereg.change_r11 then
      edt_r11.Text:=inttohex(changereg.new_r11,8);

    if changereg.change_r12 then
      edt_r12.Text:=inttohex(changereg.new_r12,8);

    if changereg.change_r13 then
      edt_r13.Text:=inttohex(changereg.new_r13,8);

    if changereg.change_r14 then
      edt_r14.Text:=inttohex(changereg.new_r14,8);

    if changereg.change_r15 then
      edt_r15.Text:=inttohex(changereg.new_r15,8);
    {$endif}

    if changereg.change_cf then
      cb_cf.Checked := changereg.new_cf;

    if changereg.change_pf then
      cb_pf.Checked := changereg.new_pf;

    if changereg.change_af then
      cb_af.Checked := changereg.new_af;

    if changereg.change_zf then
      cb_zf.Checked := changereg.new_zf;

    if changereg.change_sf then
      cb_sf.Checked := changereg.new_sf;

    if changereg.change_of then
      cb_of.Checked := changereg.new_of;

  end;

  changereg.address := address;

  frm_modify_registers.Button1.Click;

  Result := True;
end;

function ce_auto_assemble(s: pchar): BOOL; stdcall;
var
  script: TStringList;
begin
  Result := True;
  script := TStringList.Create;
  try
    script.Text := s;
    auto_assemble(script, False);
  except
    Result := False;
  end;
  script.Free;

end;

function ce_get_main_window_handle: thandle; stdcall;
begin
  Result := mainform.handle;
end;

function ce_registerfunction(pluginid, functiontype: integer; init: pointer): integer; stdcall;
begin
  Result := pluginhandler.registerfunction(pluginid, functiontype, init);
end;

function ce_unregisterfunction(pluginid, functionid: integer): BOOL; stdcall;
begin
  Result := pluginhandler.unregisterfunction(pluginid, functionid);
end;

function ce_assembler(address: ptrUint; instruction: pchar; output: PByteArray;
  maxlength: integer; actualsize: pinteger): BOOL; stdcall;
var
  x: t_assembler_bytes;
  i: integer;
begin
  setlength(x, 0);
  assemble(instruction, address, x);
  if length(x) > maxlength then
  begin
    setlasterror(ERROR_NOT_ENOUGH_MEMORY);
    Result := False;
    exit;
  end;

  for i := 0 to length(x) - 1 do
    output[i] := x[i];

  actualsize^ := length(x);

  setlength(x, 0);

  setlasterror(NO_ERROR);
  Result := True;
end;

function ce_disassembler(address: ptrUint; output: pchar; maxsize: integer): BOOL; stdcall;
var
  s: string;
  p: pchar;
  extra: string;
begin
  s := plugindisassembler.disassemble(address, extra);
  if length(s) > maxsize then
  begin
    setlasterror(ERROR_NOT_ENOUGH_MEMORY);
    Result := False;
    exit;
  end;

  p := PChar(s);
  StrCopy(output, p);
  Result := True;
end;

function ce_disassemble(address: pptrUint; output: pchar; maxsize: integer): BOOL; stdcall;
var
  s: string;
  p: pchar;
  extra: string;
  a: ptrUint;
begin
  a := address^;
  s := plugindisassembler.disassemble(a, extra);
  if length(s) > maxsize then
  begin
    setlasterror(ERROR_NOT_ENOUGH_MEMORY);
    Result := False;
    exit;
  end;

  address^ := a;

  p := PChar(s);
  StrCopy(output, p);
  Result := True;
end;

function ce_previous_opcode(address: ptrUint): ptrUint; stdcall;
begin
  Result := previous_opcode(address);
end;

function ce_next_opcode(address: ptrUint): ptrUint; stdcall;
var
  x: string;
begin
  plugindisassembler.disassemble(address, x);
  Result := address;
end;

function ce_load_module(modulepath: pchar; exportlist: pchar; maxsize: pinteger): BOOL; stdcall;
  {$ifdef windows}
var
  ml: TModuleLoader;
  s: string;
  i: integer;
  {$endif}
begin
  {$ifdef windows}
  result:=false;
  try
    ml:=TModuleLoader.create(modulepath);
    if ml.loaded then
    begin
      s:=ml.Exporttable.Text;
      i:=min(maxsize^, length(s));
      CopyMemory(exportlist, @s[1], i);
      maxsize^:=i;

      result:=true;
    end;

  except
    on e: exception do
    begin

      messagebox(0, pchar(e.Message), pchar(rs_load_module_failed), MB_OK);
    end;
  end;
  {$else}
  Result := False;
  {$endif}

end;

function plugin_sync(func: t_plugin_func; parameters: pointer): pointer; stdcall;
begin
  if GetCurrentThreadId = MainThreadID then
    Result := func(parameters)
  else
    Result := pointer(SendMessage(mainform.handle, wm_pluginsync, ptruint(@func),
      ptruint(parameters)));
end;

function ce_create_table_entry2(parameters: pointer): pointer;
begin
  Result := MainForm.addresslist.addaddress(rs_plugin_address, '0', [], 0, vt_dword);
end;

function ce_create_table_entry: pointer; stdcall;
begin
  Result := plugin_sync(ce_create_table_entry2, nil);
end;

function ce_get_table_entry2(description: pointer): pointer;
begin
  Result := mainform.addresslist.get_record_with_description(PChar(description));
end;

function ce_get_table_entry(description: pchar): pointer; stdcall;
begin
  Result := plugin_sync(ce_get_table_entry2, description);
end;

type
  t_set_description = record
    memrec: t_memory_record;
    description: pchar;
  end;
  p_set_description = ^t_set_description;

function ce_memrec_set_description2(params: pointer): pointer;
var
  memrec: t_memory_record;
begin
  Result := nil;
  memrec := p_set_description(params).memrec;

  try
    if (memrec is t_memory_record) then
    begin
      memrec.Description := p_set_description(params).description;
      memrec.refresh;
    end;

    Result := pointer(1);
  except
  end;
end;

function ce_memrec_set_description(memrec: pointer; description: pchar): BOOL; stdcall;
var
  d: t_set_description;
begin
  d.memrec := memrec;
  d.description := description;
  Result := plugin_sync(ce_memrec_set_description2, @d) <> nil;
end;

function ce_memrec_get_description(memrec: pointer): pchar; stdcall;
var
  m: t_memory_record;
begin
  Result := nil;
  try
    m := memrec;
    if (m is t_memory_record) then
      Result := PChar(m.Description);
  except
  end;

end;

function ce_memrec_get_address(memrec: pointer; address: pptruint; offsets: PDwordArray;
  maxoffsets: integer; needed_offsets: pinteger): BOOL; stdcall;
var
  m: t_memory_record;
  i: integer;
begin
  Result := False;
  try
    m := memrec;
    if (m is t_memory_record) then
    begin

      if needed_offsets <> nil then
        needed_offsets^ := m.offset_count;

      if address <> nil then
        address^ := m.get_real_address;

      if offsets <> nil then
      begin
        for i := 0 to maxoffsets - 1 do
          offsets[i] := m.offsets[i].offset;
      end;

      Result := True;
    end;
  except
  end;
end;

type
  t_set_address = record
    memrec: t_memory_record;
    address: pchar;
    offsets: pdwordarray;
    offset_count: integer;
  end;
  p_set_address = ^t_set_address;

function ce_memrec_set_address2(params: pointer): pointer;
var
  p: p_set_address;
  i: integer;
begin
  Result := nil;
  try
    p := params;
    if (p.memrec is t_memory_record) then
    begin
      p.memrec.offset_count := p.offset_count;

      p.memrec.interpretableaddress := p.address;
      for i := 0 to p.offset_count - 1 do
        p.memrec.offsets[i].offset := p.offsets[i];

      Result := pointer(1);

      p.memrec.reinterpret_address;
      p.memrec.refresh;
    end;
  except
  end;
end;

function ce_memrec_set_address(memrec: pointer; address: pchar; offsets: PDwordArray;
  offset_count: integer): BOOL; stdcall;
var
  a: t_set_address;
begin
  Result := False;
  a.memrec := memrec;
  a.address := address;
  a.offsets := offsets;
  a.offset_count := offset_count;
  Result := plugin_sync(ce_memrec_set_address2, @a) <> nil;
end;

function ce_memrec_get_type(memrec: pointer): integer; stdcall;
var
  m: t_memory_record;
begin
  Result := -1;
  try
    m := memrec;
    if (m is t_memory_record) then
      Result := integer(m.VarType);
  except
  end;
end;

type
  t_set_type = record
    memrec: t_memory_record;
    vtype: integer;
  end;
  p_set_type = ^t_set_type;

function ce_memrec_set_type2(params: pointer): pointer;
var
  p: p_set_type;
begin
  Result := nil;
  p := params;
  try
    if p.memrec is t_memory_record then
    begin
      p.memrec.VarType := t_variable_type(p.vtype);
      p.memrec.refresh;

      Result := pointer(1);
    end;
  except
  end;
end;

function ce_memrec_set_type(memrec: pointer; vtype: integer): BOOL; stdcall;
var
  p: t_set_type;
begin
  Result := False;
  p.memrec := memrec;
  p.vtype := vtype;
  Result := plugin_sync(ce_memrec_set_type2, @p) <> nil;
end;

function ce_memrec_get_value(memrec: pointer; Value: pchar; maxsize: integer): BOOL; stdcall;
var
  m: t_memory_record;
  v: string;
  i: integer;
begin
  Result := False;
  try
    m := memrec;
    if (m is t_memory_record) then
    begin
      v := m.Value;

      for i := 0 to min(length(v), maxsize - 1) do
        Value[i] := v[i + 1];

      if maxsize > 0 then
        Value[maxsize - 1] := #0;

      if maxsize > length(v) then
        Value[length(v)] := #0;

      Result := True;
    end;

    Result := True;
  except
  end;
end;

function ce_memrec_set_value(memrec: pointer; Value: pchar): BOOL; stdcall;
var
  m: t_memory_record;
begin
  Result := False;
  try
    m := memrec;
    if (m is t_memory_record) then
    begin
      m.Value := Value;
      Result := True;
    end;
  except
  end;

end;

function ce_memrec_get_script(memrec: pointer): pchar; stdcall;
var
  m: t_memory_record;
begin
  Result := nil;
  try
    m := memrec;
    if (m is t_memory_record) then
    begin
      if m.VarType = vt_auto_assembler then
        Result := PChar(m.auto_assembler_data.script.Text);
    end;
  except
  end;
end;

function ce_memrec_set_script(memrec: pointer; script: pchar): BOOL; stdcall;
var
  m: t_memory_record;
begin
  Result := False;
  try
    m := memrec;
    if (m is t_memory_record) then
    begin
      if m.VarType = vt_auto_assembler then
      begin
        if m.auto_assembler_data.script = nil then
          m.auto_assembler_data.script := TStringList.Create;

        m.auto_assembler_data.script.Text := script;
        Result := True;
      end;

    end;
  except
  end;
end;

function ce_memrec_is_selected(memrec: pointer): BOOL; stdcall;
var
  m: t_memory_record;
begin
  Result := False;
  try
    m := memrec;
    if (m is t_memory_record) then
      Result := m.isSelected;
  except
  end;
end;

function ce_memrec_is_frozen(memrec: pointer): BOOL; stdcall;
var
  m: t_memory_record;
begin
  Result := False;
  try
    m := memrec;
    if (m is t_memory_record) then
      Result := m.active;
  except
  end;
end;

type
  t_freezeparams = record
    memrec: t_memory_record;
    direction: integer;
  end;
  p_freeze_params = ^t_freezeparams;

function ce_memrec_freeze2(params: pointer): pointer;
var
  m: t_memory_record;
  p: p_freeze_params;
begin
  p := params;

  Result := nil;
  try
    m := p.memrec;
    if (m is t_memory_record) then
    begin
      m.active := True;

      m.allow_increase := p.direction = 1;
      m.allow_decrease := p.direction = 2;
      Result := pointer(1);

      m.refresh;
    end;

  except
  end;
end;

function ce_memrec_freeze(memrec: pointer; direction: integer): BOOL; stdcall;
var
  p: t_freezeparams;
begin
  p.memrec := memrec;
  p.direction := direction;
  Result := plugin_sync(ce_memrec_freeze2, @p) <> nil;

end;

function ce_memrec_unfreeze2(params: pointer): pointer;
var
  m: t_memory_record;
begin
  Result := nil;
  try
    m := params;
    if (m is t_memory_record) then
    begin
      m.active := False;
      m.refresh;
      Result := pointer(1);
    end;

  except
  end;
end;

function ce_memrec_unfreeze(memrec: pointer): BOOL; stdcall;
begin
  Result := plugin_sync(ce_memrec_unfreeze2, memrec) <> nil;
end;

type
  t_set_colorparams = record
    memrec: t_memory_record;
    color: TColor;
  end;
  p_set_colorparams = ^t_set_colorparams;

function ce_memrec_set_color2(params: pointer): pointer;
var
  m: t_memory_record;
  p: p_set_colorparams;
begin
  p := params;

  Result := nil;
  try
    m := p.memrec;
    if (m is t_memory_record) then
    begin
      m.Color := p.color;
      m.refresh;
      Result := pointer(1);
    end;

  except
  end;
end;

function ce_memrec_set_color(memrec: pointer; color: TColor): BOOL; stdcall;
var
  p: t_set_colorparams;
begin
  p.memrec := memrec;
  p.color := color;
  Result := plugin_sync(ce_memrec_set_color2, @p) <> nil;

end;

type
  t_append_params = record
    memrec1: t_memory_record;
    memrec2: t_memory_record;
  end;
  p_append_params = ^t_append_params;

function ce_memrec_append_to_entry2(params: pointer): pointer;
var
  m1, m2: t_memory_record;
  p: p_append_params;
begin
  p := params;

  Result := nil;
  try
    m1 := p.memrec1;
    m2 := p.memrec2;
    if (m1 is t_memory_record) and (m2 is t_memory_record) then
    begin
      m1.treenode.MoveTo(m2.treenode, naAddChild);
      Result := pointer(1);

      m2.set_visible_children_state;
    end;

  except
  end;
end;

function ce_memrec_append_to_entry(memrec1: pointer; memrec2: pointer): BOOL; stdcall;
var
  p: t_append_params;
begin
  p.memrec1 := memrec1;
  p.memrec2 := memrec2;
  Result := plugin_sync(ce_memrec_append_to_entry2, @p) <> nil;

end;

function ce_memrec_delete2(params: pointer): pointer;
var
  m: t_memory_record;
begin
  Result := nil;
  try
    m := params;
    if (m is t_memory_record) then
      m.Free;
  except
  end;
end;

function ce_memrec_delete(memrec: pointer): BOOL; stdcall;
begin
  Result := plugin_sync(ce_memrec_delete2, memrec) <> nil;
end;

function ce_get_process_id_from_process_name(Name: pchar): DWORD; stdcall;
var
  plist: TStringList;
  i, j: integer;
  pname: string;
  compareto: string;
  {$IFDEF WINDOWS}
  process_list_info: p_process_list_info;
  {$ENDIF}

  bestpick: record
    i: integer;
    pos: integer;
    end;
begin
  Result := 0;
  if Name = nil then exit;
  compareto := uppercase(Name);

  plist := TStringList.Create;
  try
    GetProcessList(plist);

    for i := plist.Count - 1 downto 0 do
    begin
      pname := plist[i];
      j := Pos('-', pname);

      pname := uppercase(copy(pname, j + 1, length(pname)));

      if compareto = pname then
      begin
        {$IFDEF WINDOWS}
        process_list_info:=p_process_list_info(plist.Objects[i]);
        result:=process_list_info.processID;
        {$ELSE}
        Result := StrToInt('$' + copy(plist[i], 1, j - 1));
        {$endif}
        exit;
      end;
    end;

    bestpick.i := -1;
    bestpick.pos := 65535;
    for i := plist.Count - 1 downto 0 do
    begin
      pname := plist[i];
      j := Pos('-', pname);
      pname := uppercase(copy(pname, j + 1, length(pname)));

      j := pos(compareto, pname);
      if j > 0 then
      begin
        if j = 1 then
        begin
          {$IFDEF WINDOWS}
          process_list_info:=p_process_list_info(plist.Objects[i]);
          result:=process_list_info.processID;
          {$ELSE}
          Result := StrToInt('$' + copy(plist[i], 1, j - 1));
          {$ENDIF}
          exit;
        end;

        if j < bestpick.pos then
        begin
          bestpick.i := i;
          bestpick.pos := j;
        end;

      end;

      if bestpick.i <> -1 then
      begin
        {$IFDEF WINDOWS}
        process_list_info:=p_process_list_info(plist.Objects[bestpick.i]);
        result:=process_list_info.processID;
        {$ELSE}
        Result := StrToInt('$' + copy(plist[i], 1, j - 1));
        {$ENDIF}
        exit;
      end;
    end;

  finally
    clean_process_list(plist);
    plist.Free;
  end;
end;

function ce_open_process2(pid: pointer): pointer;
var
  p: ptruint;
  oldprocessname: string;
  oldprocess: dword;
  oldprocesshandle: thandle;
begin
  p := ptruint(pid);

  Result := nil;
  try
    if not mainform.openprocess_prologue then exit;

    detach_if_possible;

    oldprocessname := copy(mainform.ProcessLabel.Caption, pos('-', mainform.ProcessLabel.Caption) +
      1, length(mainform.ProcessLabel.Caption));
    oldprocess := processID;
    oldprocesshandle := processhandle;

    processhandler.processid := p;
    Open_Process;

    if processhandle <> 0 then
    begin
      MainForm.ProcessLabel.Caption := inttohex(ptruint(pid), 8) +
        '-' + get_processname_from_process_id(ptruint(pid));
      mainform.open_process_epilogue(oldprocessname, oldprocess, oldprocesshandle, True);
    end;

    Result := pointer(1);
  except
  end;
end;

function ce_open_process(pid: dword): BOOL; stdcall;
begin
  Result := plugin_sync(ce_open_process2, pointer(PtrUInt(pid))) <> nil;
end;

function ce_pause2(params: pointer): pointer;
begin
  if advanced_options = nil then
    advanced_options := t_advanced_options.Create(application);

  advanced_options.Pausebutton.Down := True;
  advanced_options.Pausebutton.Click;
  Result := nil;
end;

procedure ce_pause; stdcall;
begin
  plugin_sync(ce_pause2, nil);
end;

function ce_unpause2(params: pointer): pointer;
begin
  advanced_options.Pausebutton.Down := False;
  advanced_options.Pausebutton.Click;
  Result := nil;
end;

procedure ce_unpause; stdcall;
begin
  plugin_sync(ce_unpause2, nil);
end;

function ce_debug_process2(params: pointer): pointer;
var
  debuggerinterface: integer;
begin
  debuggerinterface := PtrUInt(params);
  case debuggerinterface of
    1: form_settings.cb_use_windows_debugger.Checked := True;
    2: form_settings.cb_use_veh_debugger.Checked := True;
  end;

  if startdebuggerifneeded(False) then
    Result := pointer(1)
  else
    Result := nil;
end;

function ce_debug_process(debuggerinterface: integer): BOOL; stdcall;
begin
  Result := plugin_sync(ce_debug_process2, pointer(PtrUInt(debuggerinterface))) <> nil;
end;

type
  tset_breakpoint_params = record
    address: ptruint;
    size: integer;
    trigger: t_breakpoint_trigger;
  end;
  p_set_breakpoint_params = ^tset_breakpoint_params;

function ce_debug_set_breakpoint2(params: pointer): pointer;
var
  p: p_set_breakpoint_params;
begin
  p := params;
  if startdebuggerifneeded(False) then
  begin
    case p.trigger of
      bpt_access: debuggerthread.set_on_access_breakpoint(p.address, p.size);
      bpt_write: debuggerthread.set_on_write_breakpoint(p.address, p.size);
      bpt_execute: debuggerthread.set_on_execute_breakpoint(p.address);
    end;

    memory_browser.hexview.update;
    memory_browser.disassemblerview.Update;
  end;

  Result := pointer(1);
end;

function ce_debug_set_breakpoint(address: ptruint; size: integer;
  trigger: t_breakpoint_trigger): BOOL; stdcall;
var
  p: tset_breakpoint_params;
begin
  p.address := address;
  p.size := size;
  p.trigger := trigger;
  Result := plugin_sync(ce_debug_set_breakpoint2, pointer(@p)) <> nil;
end;

function ce_debug_remove_breakpoint(address: ptruint): BOOL; stdcall;
var
  bp: PBreakpoint;
begin
  Result := False;
  if debuggerthread <> nil then
  begin
    debuggerthread.lock_bp_list;
    try
      bp := debuggerthread.is_breakpoint(address);
      if bp <> nil then
      begin
        debuggerthread.remove_breakpoint(bp);
        Result := True;
      end;
    finally
      debuggerthread.unlock_bp_list;
    end;
  end;
end;

function ce_debug_continue_from_breakpoint2(params: pointer): pointer;
var
  continue_option: t_continue_option;
begin
  continue_option := t_continue_option(ptruint(params));

  if debuggerthread <> nil then
  begin
    {$ifdef windows}
    if continue_option=co_stepover then
    begin
      memory_browser.mi_debug_step_over.OnClick(memory_browser.mi_debug_step_over);

    end
    else
    {$endif}
    debuggerthread.continue_debugging(continue_option);

    Result := pointer(1);
  end
  else
    Result := nil;
end;

function ce_debug_continue_from_breakpoint(continue_option: t_continue_option): BOOL; stdcall;
begin
  Result := plugin_sync(ce_debug_continue_from_breakpoint2, pointer(PtrUInt(continue_option))) <> nil;
end;

function ce_close_ce2(params: pointer): pointer;
begin
  mainform.mustClose := True;
  mainform.Close;
  Result := nil;
end;

procedure ce_close_ce; stdcall;
begin

  plugin_sync(ce_close_ce2, nil);

end;

function ce_hide_all_ce_windows2(params: pointer): pointer;
var
  i: integer;
begin
  for i := 0 to screen.FormCount - 1 do
  begin
    if (copy(screen.Forms[i].Name, 1, 4) <> 'UDF_') and ((screen.Forms[i] is tce_form) = False) then
      screen.Forms[i].Visible := False;
  end;

  mainform.Visible := False;
  memory_browser.Visible := False;
  Result := nil;
end;

procedure ce_hide_all_ce_windows; stdcall;
begin
  plugin_sync(ce_hide_all_ce_windows2, nil);

end;

function ce_unhide_main_c_ewindow2(params: pointer): pointer;
begin
  Mainform.Show;
  Result := nil;
end;

procedure ce_unhide_main_c_ewindow; stdcall;
begin
  plugin_sync(ce_unhide_main_c_ewindow2, nil);

end;

function ce_create_form2(params: pointer): pointer;
var
  f: tce_form;
  Visible: ^boolean;
begin
  Visible := params;

  f := tce_form.CreateNew(nil);
  f.borderstyle := bsSingle;

  if Visible^ then f.Show;

  Result := f;
  component_function_handler_class.input_component(Result);
  f.Name := 'UDF_' + IntToStr(f.tag);
  f.onclose := component_function_handler_class.default_on_close;
end;

function ce_create_form(Visible: boolean): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_form2, @Visible);

end;

function ce_form_center_screen2(params: pointer): pointer;
var
  f: Tcustomform;
begin
  f := Tcustomform(params);

  try
    if (f is Tcustomform) then
      f.Position := poScreenCenter;

  except
  end;
  Result := nil;
end;

procedure ce_form_center_screen(f: pointer); stdcall;
begin
  plugin_sync(ce_form_center_screen2, f);
end;

function ce_form_hide2(params: pointer): pointer;
begin
  Tcustomform(params).Hide;
  Result := nil;
end;

procedure ce_form_hide(f: pointer); stdcall;
begin
  plugin_sync(ce_form_hide2, f);
end;

function ce_form_show2(params: pointer): pointer;
begin
  Tcustomform(params).Show;
  Result := nil;
end;

procedure ce_form_show(f: pointer); stdcall;
begin
  plugin_sync(ce_form_show2, f);
end;

function ce_create_panel2(params: pointer): pointer;
var
  p: tce_panel;
begin
  p := tce_panel.Create(tcontrol(params));
  p.parent := twincontrol(params);
  Result := p;
  component_function_handler_class.input_component(Result);
end;

function ce_create_panel(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_panel2, owner);
end;

function ce_create_group_box2(params: pointer): pointer;
var
  g: tce_group_box;
begin
  g := tce_group_box.Create(tcontrol(params));
  g.parent := twincontrol(params);
  Result := g;
  component_function_handler_class.input_component(Result);
end;

function ce_create_group_box(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_group_box2, owner);
end;

function ce_create_button2(params: pointer): pointer;
var
  b: tce_button;
begin
  b := tce_button.Create(tcontrol(params));
  b.parent := twincontrol(params);
  Result := b;
  component_function_handler_class.input_component(Result);
end;

function ce_create_button(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_button2, owner);
end;

function ce_create_image2(params: pointer): pointer;
var
  i: tce_image;
begin
  i := tce_image.Create(tcontrol(params));
  i.parent := twincontrol(params);
  Result := i;
  component_function_handler_class.input_component(Result);
end;

function ce_create_image(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_image2, owner);
end;

function ce_image_load_image_from_file2(params: pointer): pointer;
type
  tp = record
    image: TImage;
    filename: pchar;
  end;
var
  p: ^tp;
begin
  Result := nil;
  p := params;
  try
    p.image.Picture.LoadFromFile(p.filename);
    Result := pointer(1);
  except
  end;
end;

function ce_image_load_image_from_file(image: pointer; filename: pchar): BOOL; stdcall;
var
  p: record
    image: TImage;
    filename: pchar;
    end;
begin
  p.image := image;
  p.filename := filename;
  Result := plugin_sync(ce_image_load_image_from_file2, @p) <> nil;
end;

function ce_image_stretch2(params: pointer): pointer;
type
  tp = record
    image: TImage;
    stretch: boolean;
  end;
var
  p: ^tp;
begin
  Result := nil;
  p := params;
  try
    p.image.Stretch := p.stretch;
  except
  end;
end;

procedure ce_image_stretch(image: pointer; stretch: boolean); stdcall;
var
  p: record
    image: TImage;
    stretch: boolean;
    end;
begin
  p.image := image;
  p.stretch := stretch;
  plugin_sync(ce_image_stretch2, @p);
end;

function ce_image_transparent2(params: pointer): pointer;
type
  tp = record
    image: TImage;
    transparent: boolean;
  end;
var
  p: ^tp;
begin
  Result := nil;
  p := params;
  try
    p.image.transparent := p.transparent;
  except
  end;
end;

procedure ce_image_transparent(image: pointer; transparent: boolean); stdcall;
var
  p: record
    image: TImage;
    transparent: boolean;
    end;
begin
  p.image := image;
  p.transparent := transparent;
  plugin_sync(ce_image_transparent2, @p);
end;

function ce_create_label2(params: pointer): pointer;
var
  i: TLabel;
begin
  i := TLabel.Create(tcontrol(params));
  i.parent := twincontrol(params);
  Result := i;
  component_function_handler_class.input_component(Result);
end;

function ce_create_label(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_label2, owner);
end;

function ce_create_edit2(params: pointer): pointer;
var
  i: TEdit;
begin
  i := TEdit.Create(tcontrol(params));
  i.parent := twincontrol(params);
  Result := i;
  component_function_handler_class.input_component(Result);
end;

function ce_create_edit(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_edit2, owner);
end;

function ce_create_memo2(params: pointer): pointer;
var
  i: tce_memo;
begin
  i := tce_memo.Create(tcontrol(params));
  i.parent := twincontrol(params);
  Result := i;
  component_function_handler_class.input_component(Result);
end;

function ce_create_memo(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_memo2, owner);
end;

function ce_create_timer2(params: pointer): pointer;
var
  i: tce_timer;
begin
  i := tce_timer.Create(tcontrol(params));

  Result := i;
  component_function_handler_class.input_component(Result);
end;

function ce_create_timer(owner: pointer): pointer; stdcall;
begin
  Result := plugin_sync(ce_create_timer2, owner);
end;

function ce_timer_set_interval2(params: pointer): pointer;
type
  tp = record
    timer: tce_timer;
    interval: integer;
  end;
var
  p: ^tp;
begin
  p := params;
  p.timer.interval := p.interval;
  Result := nil;
end;

procedure ce_timer_set_interval(timer: pointer; interval: integer); stdcall;
var
  p: record
    timer: tce_timer;
    interval: integer;
    end;
begin
  p.timer := timer;
  p.interval := interval;
  plugin_sync(ce_timer_set_interval2, @p);
end;

type
  TOnTimer = record
    t: pointer;
    f: pointer;
    luafunction: integer;
  end;
  p_on_timer = ^TOnTimer;

function ce_timer_on_timer2(params: pointer): pointer;
var
  p: p_on_timer;
  t: tce_timer;
begin
  p := params;
  t := p.t;
  if (p.f = nil) and (p.luafunction = -1) then
  begin
    t.Enabled := False;
    t.Ontimer := nil;
  end
  else
  begin
    component_function_handler_class.setOnTimer(tTimer(p.t), p.f, p.luafunction);
  end;
  Result := nil;
end;

procedure ce_timer_on_timer(t: pointer; f: pointer); stdcall;
var
  p: TONTimer;
begin
  p.luafunction := -1;
  p.t := t;
  p.f := f;
  plugin_sync(ce_timer_on_timer2, @p);
end;

procedure ce_timer_on_timer_lua(t: pointer; f: integer);
var
  p: TONTimer;
begin
  p.luafunction := f;
  p.t := t;
  p.f := nil;

  plugin_sync(ce_timer_on_timer2, @p);
end;

function ce_control_set_caption2(params: pointer): pointer;
type
  TP = record
    control: TControl;
    Caption: pchar;
  end;
var
  p: ^TP;
begin
  p := params;
  try
    p.control.Caption := p.Caption;
  except
  end;
  Result := nil;
end;

procedure ce_control_set_caption(control: pointer; Caption: pchar); stdcall;
var
  p: record
    control: TControl;
    Caption: pchar;
    end;
begin
  p.control := control;
  p.Caption := Caption;
  plugin_sync(ce_control_set_caption2, @p);
end;

function ce_control_get_caption2(params: pointer): pointer;
type
  tp = record
    control: TControl;
    Caption: pchar;
    maxsize: integer;
  end;
var
  p: ^tp;
  s: pchar;
  l: integer;
begin
  p := params;

  s := PChar(p.control.Caption);

  l := min(length(s), p.maxsize - 1);
  CopyMemory(p.Caption, s, l);

  p.Caption[l] := #0;

  Result := pointer(1);
end;

function ce_control_get_caption(control: pointer; Caption: pchar; maxsize: integer): BOOL; stdcall;
var
  p: record
    control: TControl;
    Caption: pchar;
    maxsize: integer;
    end;
begin
  p.control := control;
  p.Caption := Caption;
  p.maxsize := maxsize;
  Result := plugin_sync(ce_control_get_caption2, @p) <> nil;
end;

function ce_control_set_position2(params: pointer): pointer;
type
  tp = record
    control: TControl;
    x: integer;
    y: integer;
  end;
var
  p: ^tp;
begin
  Result := nil;

  p := params;
  p.control.Left := p.x;
  p.control.top := p.y;
end;

procedure ce_control_set_position(control: pointer; x, y: integer); stdcall;
var
  p: record
    control: TControl;
    x: integer;
    y: integer;
    end;
begin
  p.control := control;
  p.x := x;
  p.y := y;
  plugin_sync(ce_control_set_position2, @p);
end;

function ce_control_get_x2(params: pointer): pointer;
begin
  Result := pointer(PtrUInt(TControl(params).left));
end;

function ce_control_get_x(control: pointer): integer; stdcall;
begin
  Result := PtrUInt(plugin_sync(ce_control_get_x2, control));
end;

function ce_control_get_y2(params: pointer): pointer;
begin
  Result := pointer(PtrUInt(TControl(params).top));
end;

function ce_control_get_y(control: pointer): integer; stdcall;
begin
  Result := PtrUInt(plugin_sync(ce_control_get_y2, control));
end;

function ce_control_set_size2(params: pointer): pointer;
type
  tp = record
    control: Tcontrol;
    Width, Height: integer;
  end;
var
  p: ^tp;
begin
  p := params;
  if p.Width >= 0 then
    p.control.Width := p.Width;

  if p.Height >= 0 then
    p.control.Height := p.Height;

  Result := nil;
end;

procedure ce_control_set_size(control: pointer; Width, Height: integer); stdcall;
var
  p: record
    control: Tcontrol;
    Width, Height: integer;
    end;
begin
  p.control := control;
  p.Width := Width;
  p.Height := Height;
  plugin_sync(ce_control_set_size2, @p);
end;

function ce_control_get_width2(params: pointer): pointer;
begin
  Result := pointer(PtrUInt(TControl(params).Width));
end;

function ce_control_get_width(control: pointer): integer; stdcall;
begin
  Result := PtrUInt(plugin_sync(ce_control_get_width2, control));
end;

function ce_control_get_height2(params: pointer): pointer;
begin
  Result := pointer(PtrUInt(TControl(params).Height));
end;

function ce_control_get_height(control: pointer): integer; stdcall;
begin
  Result := PtrUInt(plugin_sync(ce_control_get_height2, control));
end;

function ce_control_set_align2(params: pointer): pointer;
type
  Tp = record
    control: Tcontrol;
    align: talign;
  end;
var
  p: ^tp;
begin
  p := params;
  Result := nil;
  p.control.Align := p.align;
end;

procedure ce_control_set_align(control: pointer; align: integer); stdcall;
var
  p: record
    control: Tcontrol;
    align: talign;
    end;
begin
  case align of
    0: p.align := alNone;
    1: p.align := alTop;
    2: p.align := alBottom;
    3: p.align := alLeft;
    4: p.align := alRight;
    5: p.align := alClient;
    else
      p.align := alNone;
  end;
  p.control := control;
  plugin_sync(ce_control_set_align2, @p);
end;

function ce_component_destroy2(params: pointer): pointer;
begin
  if (TObject(params) is TComponent) then
    component_function_handler_class.removeComponent(params);

  if (TComponent(params) is TForm) then
    TForm(params).Close
  else
    TComponent(params).Free;

  Result := nil;
end;

procedure ce_object_destroy(o: pointer); stdcall;
begin
  plugin_sync(ce_component_destroy2, o);
end;

function ce_message_dialog2(params: pointer): pointer;
type
  tp = record
    message: pchar;
    messagetype: TMsgDlgType;
    Buttons: TMsgDlgButtons;
  end;
var
  p: ^tp;
begin
  p := params;
  Result := pointer(PtrUInt(MessageDlg(p.message, p.messagetype, p.Buttons, 0)));
end;

function ce_message_dialog(message: pchar; messagetype: integer;
  buttoncombination: integer): integer; stdcall;
var
  p: record
    message: pchar;
    messagetype: TMsgDlgType;
    Buttons: TMsgDlgButtons;
    end;
begin
  p.message := message;
  case messagetype of
    0: p.messagetype := mtWarning;
    1: p.messagetype := mtError;
    2: p.messagetype := mtInformation;
    3: p.messagetype := mtConfirmation;
    else
      p.messagetype := mtInformation;
  end;

  case buttoncombination of
    0: p.Buttons := [mbOK];
    1: p.Buttons := mbYesNo;
    2: p.Buttons := mbYesNo + [mbCancel];
    3: p.Buttons := mbOKCancel;
  end;

  Result := PtrUInt(plugin_sync(ce_message_dialog2, @p));
end;

function ce_message_dialog_lua(message: pchar; messagetype: integer;
  buttoncombination: TMsgDlgButtons): integer;
var
  p: record
    message: pchar;
    messagetype: TMsgDlgType;
    Buttons: TMsgDlgButtons;
    end;
begin
  p.message := message;
  case messagetype of
    0: p.messagetype := mtWarning;
    1: p.messagetype := mtError;
    2: p.messagetype := mtInformation;
    3: p.messagetype := mtConfirmation;
    else
      p.messagetype := mtInformation;
  end;

  p.Buttons := buttoncombination;
  Result := ptruint(plugin_sync(ce_message_dialog2, @p));

end;

function ce_speedhack2_set_speed(params: pointer): pointer;
var
  speed: psingle;
  s: string;
begin
  Result := nil;
  try
    speed := params;
    if not MainForm.cb_speedhack.Checked then
      MainForm.cb_speedhack.Checked := True;

    if mainform.cb_speedhack.Checked then
    begin
      s := floattostr(speed^);
      mainform.edit_sh2.Text := s;
      mainform.btn_set_speedhack2.Click;
    end;
    Result := pointer(1);
  except
  end;
end;

function ce_speedhack_set_speed(speed: single): BOOL; stdcall;
begin
  Result := plugin_sync(ce_speedhack2_set_speed, @speed) <> nil;
end;

type
  t_onclick = record
    c: pointer;
    f: pointer;
    luafunction: integer;
  end;
  p_on_click = ^t_onclick;

function ce_control_on_click2(params: pointer): pointer;
var
  p: p_on_click;
begin
  p := params;
  if (p.f = nil) and (p.luafunction = -1) then
    TControl(p.c).OnClick := nil
  else
    component_function_handler_class.setOnClick(tcontrol(p.c), p.f, p.luafunction);

  Result := nil;
end;

procedure ce_control_on_click(c: pointer; f: pointer); stdcall;
var
  p: t_onclick;
begin
  p.luafunction := -1;
  p.c := c;
  p.f := f;
  plugin_sync(ce_control_on_click2, @p);
end;

procedure ce_control_on_click_lua(c: pointer; f: integer);
var
  p: t_onclick;
begin
  p.luafunction := f;
  p.c := c;
  p.f := nil;

  plugin_sync(ce_control_on_click2, @p);
end;

type
  t_on_close_params = record
    frm: pointer;
    f: pointer;
    luafunction: integer;
  end;
  p_on_close_params = ^t_on_close_params;

function ce_form_on_close2(params: pointer): pointer;
var
  p: p_on_close_params;
begin
  p := params;
  if (p.f = nil) and (p.luafunction = -1) then
    TForm(p.frm).OnClose := nil
  else
    component_function_handler_class.setOnClose(TForm(p.frm), p.f, p.luafunction);

  Result := nil;
end;

procedure ce_form_on_close(frm: pointer; f: pointer); stdcall;
var
  p: t_on_close_params;
begin
  p.luafunction := -1;
  p.frm := frm;
  p.f := f;
  plugin_sync(ce_form_on_close2, @p);
end;

procedure ce_form_on_close_lua(frm: pointer; f: integer);
var
  p: t_on_close_params;
begin
  p.luafunction := f;
  p.frm := frm;
  p.f := nil;

  plugin_sync(ce_form_on_close2, @p);
end;

function ce_get_auto_attach_list2(params: pointer): pointer;
begin
  Result := mainform.extraautoattachlist;
end;

function ce_get_auto_attach_list: pointer; stdcall;
begin
  Result := plugin_sync(ce_get_auto_attach_list2, nil);
end;

function ce_stringlist_get_count(c: pointer): integer; stdcall;
begin
  Result := TStringList(c).Count;
end;

function ce_stringlist_add2(params: pointer): pointer;
type
  TP = record
    c: TStringList;
    s: pchar;
  end;
var
  p: ^TP;
begin
  p := params;
  p.c.Add(p.s);
  Result := nil;
end;

procedure ce_stringlist_add(c: pointer; s: pchar); stdcall;
var
  p: record
    c: TStringList;
    s: pchar;
    end;
begin
  p.c := c;
  p.s := s;
  plugin_sync(ce_stringlist_add2, @p);
end;

function ce_stringlist_remove2(params: pointer): pointer;
type
  TP = record
    c: TStrings;
    s: pchar;
  end;
var
  p: ^TP;
  i: integer;
begin
  p := params;
  i := p.c.IndexOf(p.s);
  if i <> -1 then
    p.c.Delete(i);

  Result := nil;
end;

procedure ce_stringlist_remove(c: pointer; s: pchar); stdcall;
var
  p: record
    c: TStrings;
    s: pchar;
    end;
begin
  p.c := c;
  p.s := s;
  plugin_sync(ce_stringlist_remove2, @p);
end;

function ce_create_process2(params: pointer): pointer;
  {$ifdef windows}
type Tp= record
  path,params: pchar;
  debug: boolean;
  breakonentry: boolean;
end;
var p: ^tp;

  startupinfo: windows.STARTUPINFO;
  processinfo: windows.PROCESS_INFORMATION;
  {$endif}
begin
  {$ifdef windows}
  p:=params;

  try
    if p.debug then
    begin
      detach_if_possible;
      form_settings.cb_use_windows_debugger.checked:=true;
      debuggerthread:=t_debuggerthread.my_create2(p.path, p.params, p.breakonentry);
    end
    else
    begin
      zeromemory(@startupinfo,sizeof(startupinfo));
      zeromemory(@processinfo,sizeof(processinfo));

      GetStartupInfo(@startupinfo);

      if not windows.CreateProcess(
        pchar(p.path),
        pchar('"'+p.path+'" '+p.params),
        nil,
        nil,
        false,
        0,
        nil,
        pchar(extractfilepath(p.path)),
        @startupinfo,
        @processinfo
) then exit;

      processhandler.processid:=processinfo.dwProcessId;
      Open_Process;
    end;

    mainform.open_process_epilogue('',0,0,true);
    mainform.ProcessLabel.caption:=inttohex(processid,8)+'-'+p.path;
    result:=pointer(1);
  except
    result:=nil;

  end;
  {$endif}
end;

function ce_create_process(path, params: pchar; debug, breakonentry: BOOL): BOOL; stdcall;
var
  p: record
    path, params: pchar;
    debug: boolean;
    breakonentry: boolean;
    end;
begin
  p.path := path;
  p.params := params;
  p.debug := debug;
  p.breakonentry := breakonentry;
  Result := plugin_sync(ce_create_process2, @p) <> nil;
end;

function ce_get_propertylist(c: TObject): pointer; stdcall;
var
  sl: TStringList;
  s: string;
  i, j: integer;
  PP: PPropList;
begin
  Result := nil;
  sl := nil;
  try
    pp := nil;
    i := GetPropList(c, pp);
    if i > 0 then
    begin
      sl := TStringList.Create;

      for j := 0 to i - 1 do
      begin
        if pp^[j].PropType^.Kind <> tkMethod then
          sl.add(pp^[j].Name);
      end;

      Result := sl;
    end;
    if pp <> nil then
    begin
      freememandnil(pp);

    end;

  except
  end;
end;

function ce_set_property2(params: pointer): pointer;
type
  tp = record
    c: TObject;
    propertyname: pchar;
    Value: pchar;
  end;
var
  p: ^tp;
begin
  Result := nil;
  p := params;
  try
    SetPropValue(p.c, p.propertyname, p.Value);
    Result := pointer(1);
  except
  end;
end;

function ce_set_property(c: TObject; propertyname: pchar; Value: pchar): BOOL; stdcall;
var
  p: record
    c: TObject;
    propertyname: pchar;
    Value: pchar;
    end;
begin
  p.c := c;
  p.propertyname := propertyname;
  p.Value := Value;
  Result := plugin_sync(ce_set_property2, @p) <> nil;
end;

function ce_get_property2(params: pointer): pointer;
type
  tp = record
    c: TObject;
    propertyname: pchar;
    Value: pchar;
    maxsize: integer;
  end;
var
  p: ^tp;
  s: string;
begin
  Result := nil;

  p := params;

  s := GetPropValue(p.c, p.propertyname, True);
  CopyMemory(p.Value, PChar(s), min(length(s) + 1, p.maxsize));

  Result := pointer(length(s) + 1);
  if p.maxsize > 0 then
    p.Value[p.maxsize - 1] := #0;

end;

function ce_get_property(c: TObject; propertyname: pchar; Value: pchar;
  maxsize: integer): integer; stdcall;
var
  p: record
    c: TObject;
    propertyname: pchar;
    Value: pchar;
    maxsize: integer;
    end;
begin
  p.c := c;
  p.propertyname := propertyname;
  p.Value := Value;
  p.maxsize := maxsize;
  Result := ptruint(plugin_sync(ce_get_property2, @p));
end;

function plugin_checksynchronize(timeout: integer): boolean; stdcall;
begin
  Result := CheckSynchronize(timeout);
end;

procedure plugin_processmessages; stdcall;
begin
  Application.ProcessMessages;
end;

function plugin_getluastate: Plua_State; stdcall;
begin
  Result := get_lua_state;
end;

initialization
  plugindisassembler := t_disassembler.Create;
  plugindisassembler.showsymbols := False;
  plugindisassembler.showmodules := False;
  plugindisassembler.showsections := False;

  plugindisassembler.isdefault := False;

  component_function_handler_class := t_component_function_handler_class.Create;

finalization
  if plugindisassembler <> nil then
    plugindisassembler.Free;

  if component_function_handler_class <> nil then
    component_function_handler_class.Free;
end.
