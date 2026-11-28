unit frmstacktraceunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, macportdefines,
  {$endif}
  {$ifdef windows}
  windows, imagehlp,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, NewKernelHandler, CEFuncProc, ComCtrls, CEDebugger, Menus, LResources,
  debughelper, symbolhandler, betterControls;

type

  tfrm_stacktrace = class(TForm)
    st_image_list: TImageList;
    ListView1: TListView;
    mi_manual_stackwalk: TMenuItem;
    PopupMenu1: TPopupMenu;
    Refresh1: TMenuItem;
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure ListView1DblClick(Sender: TObject);
    procedure mi_manual_stackwalk_click(Sender: TObject);
    procedure refresh1_click(Sender: TObject);
  private
    procedure refreshtrace;
  public
    procedure shadowstacktrace(context: pointer; stackcopy: pointer; stackcopysize: integer);
    procedure stacktrace(threadhandle: thandle; context: pointer);
  end;

var
  frm_stacktrace: tfrm_stacktrace;

implementation

uses MemoryBrowserFormUnit, frmManualStacktraceConfigUnit, ProcessHandlerUnit,
  DBK32functions, symbolhandlerstructs, PEInfoFunctions, contexthandler;

var
  use_shadow: boolean;
  shadow_orig: ptruint;
  shadow_new: ptruint;
  shadowSize: integer;

{$ifdef windows}

function rpm64(hProcess:THANDLE; qwBaseAddress:dword64; lpBuffer:pointer; nSize:dword; lpNumberOfBytesRead:lpdword):bool;stdcall;
var
    br: ptruint;
begin

  result:=false;
  {$ifndef cpu64}
  if qwBaseAddress>$FFFFFFFF then exit;
  {$endif}

  if use_shadow and in_range_q(qwBaseAddress, shadow_orig, shadow_orig+shadowSize) then
    qwBaseAddress:=shadow_new+(qwBaseAddress-shadow_orig);

  result:=DBK32functions.ReadProcessMemory64(hProcess, qwBaseAddress, lpBuffer, nSize, br);

  if lpNumberOfBytesRead<>nil then
    lpNumberOfBytesRead^:=br;
end;

function get_module_base_routine64(hProcess:THANDLE; Address:dword64):dword64;stdcall;
var mi: TModuleInfo;
begin
  if symhandler.get_module_by_address(address,mi) then
    result:=mi.baseaddress
  else
    result:=0;
end;

var
  exceptionlists: array of t_exception_list;
  exceptionlist_pid: dword;

procedure cleanup_exception_list;
var i: integer;
begin
  if (length(exceptionlists)>0) then
  begin
    for i:=0 to length(exceptionlists)-1 do
      exceptionlists[i].free;

    setlength(exceptionlists,0);
  end;
end;

function function_table_access_routine64(hProcess:THANDLE; AddrBase:dword64):pointer;stdcall;
var
  mb: qword;
  mi: TModuleInfo;
  i: integer;
  rte: t_run_time_entry;
  el: t_exception_list;
begin
  result:=nil;
  el:=nil;

  if symhandler.get_module_by_address(AddrBase,mi) then
  begin

    for i:=0 to length(exceptionlists)-1 do
    begin
      if exceptionlists[i].ModuleBase=mi.baseaddress then
      begin
        el:=exceptionlists[i];
        break;
      end;
    end;

    if el=nil then
    begin
      el:=peinfo_get_exception_list(mi.baseaddress);
      if el<>nil then
      begin
        setlength(exceptionlists,length(exceptionlists)+1);
        exceptionlists[length(exceptionlists)-1]:=el;
      end;

    end;

    if el<>nil then
      result:=el.get_run_time_entry(addrbase);
  end;
end;

{$endif}

procedure tfrm_stacktrace.stacktrace(threadhandle: thandle; context: pointer);
{$ifdef windows}
var
    cxt:_context;
    stackframe: TSTACKFRAME_EX;

    wow64ctx: CONTEXT32;
    a,b,c,d: dword;
    sa,sb,sc,sd:string;
    machinetype: dword;

    cp: pointer;

    found: boolean;
    i: integer;

    li: TListitem;
        contexthandler: t_context_info;

{$endif}
begin
  {$ifdef windows}
  contexthandler:=get_best_context_handler;

  if processhandler.system_architecture=arch_x86 then
  begin

    if (exceptionlist_pid<>processid) and (length(exceptionlists)>0) then
      cleanup_exception_list;

    exceptionlist_pid:=processid;

    cp:=contexthandler.getCopy(context);
    try
      zeromemory(@stackframe,sizeof(TSTACKFRAME_EX));
      stackframe.stack_frame_size:=sizeof(TSTACKFRAME_EX);

      stackframe.AddrPC.Offset:=contexthandler.instruction_pointer_register^.getValue(context);
      stackframe.AddrPC.mode:=AddrModeFlat;

      stackframe.AddrStack.Offset:=contexthandler.stack_pointer_register^.getValue(context);
      stackframe.AddrStack.Mode:=addrmodeflat;

      stackframe.AddrFrame.Offset:=contexthandler.frame_pointer_register^.getValue(context);
      stackframe.AddrFrame.Mode:=addrmodeflat;

      listview1.items.clear;

    {$ifdef cpu32}
      machinetype:=IMAGE_FILE_MACHINE_I386;
    {$else}

      if processhandler.is64Bit then
        machinetype:=IMAGE_FILE_MACHINE_AMD64
      else
      begin

        ZeroMemory(@wow64ctx, sizeof (wow64ctx));
        wow64ctx.Eip:=contexthandler.instruction_pointer_register^.getValue(context);
        wow64ctx.Ebp:=contexthandler.frame_pointer_register^.getValue(context);
        wow64ctx.Esp:=contexthandler.stack_pointer_register^.getValue(context);
        machinetype:=IMAGE_FILE_MACHINE_I386;

        copymemory(cp,@wow64ctx,sizeof(wow64ctx));
      end;
    {$endif}

      while stackwalk64(machinetype,processhandle,threadhandle,@stackframe,cp, rpm64 ,function_table_access_routine64, get_module_base_routine64,nil) do
      begin

        li:=listview1.Items.Add;
        li.data:=pointer(stackframe.AddrReturn.Offset);
        li.caption:=symhandler.get_name_from_address(stackframe.AddrPC.Offset, true, true, false);
        li.SubItems.add(inttohex(stackframe.AddrStack.Offset,8));
        li.SubItems.add(inttohex(stackframe.AddrFrame.Offset,8));
        li.SubItems.add(symhandler.get_name_from_address(stackframe.AddrReturn.Offset,true,true, false));

        a:=stackframe.Params[0];
        b:=stackframe.Params[1];
        c:=stackframe.Params[2];
        d:=stackframe.Params[3];

        sa:=symhandler.get_name_from_address(a, found);
        sb:=symhandler.get_name_from_address(b, found);
        sc:=symhandler.get_name_from_address(c, found);
        sd:=symhandler.get_name_from_address(d, found);

        listview1.items[listview1.Items.Count-1].SubItems.add(sa+','+sb+','+sc+','+sd+',...');
      end;
    finally
      freememandnil(cp);
    end;
  end;
  {$endif}
end;

procedure tfrm_stacktrace.refreshtrace;
begin

  if (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) and
    (memory_browser.context <> nil) then
    stacktrace(debuggerthread.CurrentThread.handle, memory_browser.context);
end;

procedure tfrm_stacktrace.FormCreate(Sender: TObject);
begin
  refreshtrace;
end;

procedure tfrm_stacktrace.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if frm_stacktrace = self then
    frm_stacktrace := nil;

  action := cafree;
end;

procedure tfrm_stacktrace.ListView1DblClick(Sender: TObject);
begin
  if listview1.Selected <> nil then
  begin
    memory_browser.disassemblerview.top_address :=
      symhandler.get_address_from_name(listview1.Selected.Caption);
    if not memory_browser.Visible then
      memory_browser.Show();
  end;
end;

procedure tfrm_stacktrace.shadowstacktrace(context: pointer; stackcopy: pointer;
  stackcopysize: integer);
var
  ch: t_context_info;
begin

  {$ifdef windows}
  ch:=get_best_context_handler;
  use_shadow:=true;

  shadow_orig:=ch.stack_pointer_register^.getValue(context);
  shadow_new:=ptruint(stackcopy);
  shadowSize:=stackcopysize;

  stacktrace(GetCurrentThread, context);
  {$endif}
end;

procedure tfrm_stacktrace.mi_manual_stackwalk_click(Sender: TObject);
var
  c: pointer;
  frm_manual_stacktrace_config: tfrm_manual_stacktrace_config;
  ch: t_context_info;
begin
  {$ifdef windows}
  ch:=get_best_context_handler;
  getmem(c, ch.ContextSize);
  zeromemory(c, ch.ContextSize);

  frm_manual_stacktrace_config:=tfrm_manual_stacktrace_config.create(self);
  if frm_manual_stacktrace_config.showmodal=mrok then
  begin
    ch.instruction_pointer_register.setValue(c, frm_manual_stacktrace_config.eip);
    ch.frame_pointer_register.setValue(c, frm_manual_stacktrace_config.ebp);
    ch.stack_pointer_register.setValue(c, frm_manual_stacktrace_config.esp);

    if frm_manual_stacktrace_config.use_shadow then
    begin
      use_shadow:=true;
      shadow_orig:=frm_manual_stacktrace_config.shadow_orig;
      shadow_new:=frm_manual_stacktrace_config.shadow_new;
      shadowSize:=frm_manual_stacktrace_config.shadowsize;
    end;
    stacktrace(GetCurrentThreadId, c);

    freemem(c);

    use_shadow:=false;
  end;
  frm_manual_stacktrace_config.free;

  {$endif}
end;

procedure tfrm_stacktrace.refresh1_click(Sender: TObject);
begin
  refreshtrace;
end;

initialization
  {$i frmstacktraceunit.lrs}

finalization
  {$ifdef windows}
  cleanup_exception_list;
  {$endif}

end.
