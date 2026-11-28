unit frmProcessWatcherUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}

  {$ifdef windows}
  jwawindows, windows, CEDebugger, CEFuncProc, symbolhandler, debugHelper, NewKernelHandler, syncobjs,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, ExtCtrls, ComCtrls, StdCtrls, Menus, LResources, betterControls;

  {$ifdef windows}
type tthreaddata=record
  threadid: dword;
end;

type tprocessdata=record
  processid: DWORD;
  peprocess: uint64;
  threadlist: array of tthreaddata;
end;

type tprocesswatchthread=class(tthread)
  private
    error: string;
    created:boolean;
    pid: dword;
    peprocess: uint64;
    tid:dword;
    procedure crash;
    procedure UpdateList;
    procedure Updatelist2;
    procedure update_threadcount(processid:dword;count:dword);
  public
    opened_by_auto_attach: boolean;
    procedure execute; override;
  end;
  {$endif}

type

  tfrm_process_watcher = class(TForm)
    btn_attach: TButton;
    btn_open: TButton;
    pw_image_list: TImageList;
    Panel2: TPanel;
    tv_processlist: TTreeView;
    Panel1: TPanel;
    pmthreadid: TPopupMenu;
    show_thread_i_ds1: TMenuItem;
    procedure FormCreate(Sender: TObject);
    procedure tv_processlist_dbl_click(Sender: TObject);
    procedure btn_open_click(Sender: TObject);
    procedure btn_attach_click(Sender: TObject);
    procedure show_thread_i_ds1_click(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
  private
    {$ifdef windows}
    processwatchthread: tprocesswatchthread;
    {$endif}
    procedure PWOP(process_id_string: string);
  public
    {$ifdef windows}
    processes: array of tprocessdata;
    processes_cs: TCriticalSection;
    {$endif}
  end;

var
  frm_process_watcher: tfrm_process_watcher;

implementation

{$ifdef windows}
uses formsettingsunit, MainUnit,AdvancedOptionsUnit, MemoryBrowserFormUnit,
     frmProcesswatcherExtraUnit,plugin, processhandlerunit, Globals;
{$endif}

resourcestring
  rs_processwatcher_thread_error = 'processwatcher: thread error:%s';
  rs_failed_starting_the_process_watcher = 'Failed starting the process watcher';
  rs_isn_ta_valid_process_id = '%s isn''t a valid processID';
  rs_first_select_a_process = 'First select a process!';
  rs_process_id = 'ProcessID=';
  rs_peprocess = 'PEPROCESS=';
  rs_thread_id = 'ThreadID:';
  rs_conventional_i_ds = '----Conventional ID''s----';

{$ifdef windows}
procedure tprocesswatchthread.crash;
begin
  showmessage(Format(rs_processwatcher_thread_error, [error]));

end;

procedure TProcesswatchthread.update_threadcount(processid:dword;count:dword);
var i,j: integer;
begin

  frm_process_watcher.processes_cs.enter;
  try

    with frm_process_watcher do
    for i:=0 to tv_processlist.Items.Count-1 do
      if (tv_processlist.Items[i].Level=0) and (copy(tv_processlist.Items[i].Text,1,8)=IntToHex(processid,8)) then
      begin
        for j:=length(tv_processlist.Items[i].Text) downto 1 do
          if tv_processlist.Items[i].Text[j]='(' then
          begin

            tv_processlist.Items[i].Text:=copy(tv_processlist.Items[i].Text,1,j-1)+'('+inttostr(count)+')';
            break;
          end;

        break;
      end;
  finally
    frm_process_watcher.processes_cs.leave;
  end;
end;

procedure Tprocesswatchthread.Updatelist2;
var i,j,k:integer;
found:boolean;
begin
  if frm_process_watcher=nil then exit;

  frm_process_watcher.processes_cs.Enter;
  try
    for i:=0 to length(frm_process_watcher.processes)-1 do
      if frm_process_watcher.processes[i].processid=self.pid then
      begin
        if not self.created then
        begin

          found:=false;
          for j:=0 to length(frm_process_watcher.processes[i].threadlist)-1 do
            if frm_process_watcher.processes[i].threadlist[j].threadid=self.tid then
            begin

              for k:=j to length(frm_process_watcher.processes[i].threadlist)-2 do
                frm_process_watcher.processes[i].threadlist[k]:=frm_process_watcher.processes[i].threadlist[k+1];

              setlength(frm_process_watcher.processes[i].threadlist,length(frm_process_watcher.processes[i].threadlist)-1);
              update_threadcount(self.pid,length(frm_process_watcher.processes[i].threadlist));
              found:=true;
              break;
            end;

          break;
        end
        else
        begin

          setlength(frm_process_watcher.processes[i].threadlist,length(frm_process_watcher.processes[i].threadlist)+1);

          frm_process_watcher.processes[i].threadlist[length(frm_process_watcher.processes[i].threadlist)-1].threadid:=self.tid;
          update_threadcount(self.pid,length(frm_process_watcher.processes[i].threadlist));
        end;
        break;
      end;
   finally
     frm_process_watcher.processes_cs.Leave;
   end;
end;

procedure tprocesswatchthread.UpdateList;
var i,j:integer;
    deleted:boolean;
    processname: pchar;
    tn: ttreenode;
    auto_attach_this_process: boolean;
begin
  auto_attach_this_process:=false;

  frm_process_watcher.processes_cs.Enter;
  try
    with frm_process_watcher do
    begin
      if not created then
      begin

        for i:=0 to length(processes)-1 do
          if processes[i].peprocess=peprocess then
          begin

            setlength(processes[i].threadlist,0);
            for j:=i to length(processes)-2 do
              processes[j]:=processes[j+1];

            setlength(processes,length(processes)-1);
            break;
          end;

        deleted:=false;
        for i:=0 to tv_processlist.Items.Count-1 do
          if (tv_processlist.Items[i].Level=0) and (copy(tv_processlist.Items[i].Text,1,8)=IntToHex(pid,8)) then
          begin
            tv_processlist.Items[i].DeleteChildren;
            tv_processlist.Items[i].Delete;
            deleted:=true;
            break;
          end;

      end else
      begin

        setlength(processes,length(processes)+1);
        processes[length(processes)-1].processid:=self.pid;
        processes[length(processes)-1].peprocess:=self.peprocess;
        setlength(processes[length(processes)-1].threadlist,0);

        getmem(processname,16);
        try
          if GetProcessNameFromPEProcess(peprocess,processname,16)=-1 then
            tv_processlist.items.Add(nil,IntToHex(self.pid,8)+' ('+IntToHex(self.peprocess,8)+') - ??? (0)')
          else
          begin
            tn:=tv_processlist.items.Add(nil,IntToHex(self.pid,8)+' ('+IntToHex(self.peprocess,8)+') - '+processname+' (0)');

            if (processid=0) and (processhandle=0) and (mainform.autoattachlist.Count>0) then
            begin

              if mainform.autoattachlist.IndexOf(processname)<>-1 then
                auto_attach_this_process:=true;

            end;
          end;
        finally
          freememandnil(processname);

        end;
      end;

    end;

  finally
    frm_process_watcher.processes_cs.Leave;
  end;

  if auto_attach_this_process then
  begin

    opened_by_auto_attach:=true;
    frm_process_watcher.tv_processlist.Selected:=tn;

    frm_process_watcher.btn_open.Click;
  end else opened_by_auto_attach:=false;
end;

procedure tprocesswatchthread.execute;
type tprocesseventstruct=record
  Created:UINT64;
  ProcessID:UINT64;
  PEProcess:UINT64;
end;
type pprocesseventstruct=^tprocesseventstruct;

type tthreadeventstruct=record
  Created:UINT64;
  ProcessID:UINT64;
  ThreadID:UINT64;
end;
type pthreadeventstruct=^tthreadeventstruct;

var processevents: pointer;
    thread_events: pointer;

    y: pprocesseventstruct;
    z: pthreadeventstruct;
    i: integer;
    count: byte;
    res: dword;

begin
  getmem(processevents,50*sizeof(tprocesseventstruct)+1);
  getmem(thread_events,50*sizeof(tthreadeventstruct)+1);

  while not terminated do
  begin
    res:=WaitForProcessListData(processevents,thread_events,3000);

    count:=pbyte(processevents)^;
    y:=pprocesseventstruct(ptrUint(processevents)+1);

    for i:=0 to count-1 do
    begin
      self.created:=y^.Created>0;
      self.pid:=y^.ProcessID;
      self.peprocess:=y^.PEProcess;
      synchronize(updatelist);

      pluginhandler.handlenewprocessplugins(y^.ProcessID,y^.PEProcess, created);

      inc(y);
    end;

    count:=pbyte(thread_events)^;
    z:=pthreadeventstruct(ptrUint(thread_events)+1);

    for i:=0 to count-1 do
    begin
      self.created:=z^.Created>0;
      self.pid:=z^.ProcessID;
      self.tid:=z^.threadid;

      if not terminated then
        synchronize(updatelist2);

      inc(z);
    end;

  end;

  freememandnil(processevents);
  freememandnil(thread_events);
end;

{$endif}

procedure tfrm_process_watcher.FormCreate(Sender: TObject);
begin
  {$ifdef windows}
  if @startprocesswatch=nil then LoadDBK32;

  if StartProcessWatch then
  begin

    processes_cs:=TCriticalSection.create;
    processwatchthread:=tprocesswatchthread.Create(true);
    processwatchthread.start;

  end else raise exception.Create(rs_failed_starting_the_process_watcher);
  {$endif}
end;

procedure tfrm_process_watcher.PWOP(process_id_string: string);
var
  i: integer;
begin
  {$ifdef windows}
  val('$'+process_id_string,ProcessHandler.processid,i);
  if i<>0 then raise exception.Create(Format(rs_isn_ta_valid_process_id, [process_id_string]));
  if Processhandle<>0 then
  begin
    CloseHandle(ProcessHandle);
    ProcessHandler.ProcessHandle:=0;
  end;

  with mainform do
  begin
    if GetSystemType>=4 then
    begin
      cb_speedhack.checked:=false;
      cb_speedhack.Enabled:=true;
      cb_speedhack.Checked:=false;
      cb_speedhack.Enabled:=true;
    end;
  end;

  Open_Process;
  {$endif}
end;

procedure tfrm_process_watcher.tv_processlist_dbl_click(Sender: TObject);
begin
  {$ifdef windows}
  if (tv_processlist.Selected<>nil) and (tv_processlist.Selected.Level=0) then
    btn_open.Click;
  {$endif}
end;

procedure tfrm_process_watcher.btn_open_click(Sender: TObject);
{$ifdef windows}
var process_id_string: String;
    i:               Integer;
    processnode:      ttreenode;
{$endif}
begin
  {$ifdef windows}
  if (tv_processlist.Selected<>nil) then
  begin
    unpause;
    detach_if_possible;

    process_id_string:='';
    i:=1;

    if tv_processlist.Selected.Level=0 then
      processnode:=tv_processlist.Selected
    else
      processnode:=tv_processlist.Selected.Parent;

    while processnode.text[i]<>' ' do
    begin
      process_id_string:=process_id_string+processnode.text[i];
      inc(i);
    end;

    PWOP(process_id_string);
    MainForm.ProcessLabel.caption:=processnode.Text;

    mainform.enable_gui(false);

    sleep(100);

    symhandler.reinitialize;
    mainform.reinterpret_addresses;

    if self.visible then
      self.hide;
  end;
  {$endif}
end;

procedure tfrm_process_watcher.btn_attach_click(Sender: TObject);
var
  process_id_string: string;
  i: integer;
begin
  {$ifdef windows}
  if tv_processlist.Selected<>nil then
  begin
    unpause;
    detach_if_possible;

    process_id_string:='';
    i:=1;
    while tv_processlist.Selected.Text[i]<>' ' do
    begin
      process_id_string:=process_id_string+tv_processlist.Selected.Text[i];
      inc(i);
    end;

    val('$'+process_id_string,ProcessHandler.processid,i);

    if Processhandle<>0 then
    begin
      CloseHandle(ProcessHandle);
      ProcessHandler.ProcessHandle:=0;
    end;

    Debuggerthread:=t_debuggerthread.my_create2(processid);

    mainform.ProcessLabel.Caption:=tv_processlist.Selected.Text[i];

    process_selected:=true;
    mainform.debugproc:=true;

    mainform.enable_gui(false);
    close;
  end else showmessage(rs_first_select_a_process);
  {$endif}
end;

procedure tfrm_process_watcher.show_thread_i_ds1_click(Sender: TObject);
{$ifdef windows}
var i,j: integer;
    ths: thandle;
    tE: threadentry32;
{$endif}
begin
  {$ifdef windows}
  if tv_processlist.Selected<>nil then
  begin
    i:=tv_processlist.Selected.AbsoluteIndex;

    with tfrm_process_watcher_extra.create(self) do
    begin
      data.lines.add(rs_process_id+inttohex(processes[i].processid,8));
      data.lines.add(rs_peprocess+inttohex(processes[i].peprocess,8));

      for j:=0 to length(processes[i].threadlist)-1 do
        data.Lines.Add(rs_thread_id+inttohex(processes[i].threadlist[j].threadid,8));

      data.Lines.add('');
      data.Lines.add(rs_conventional_i_ds);

      ths:=CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD,0);
      if ths<>0 then
      begin
        te.dwSize:=sizeof(te);
        if Thread32First(ths,te) then
        begin
          repeat
            if te.th32OwnerProcessID=processes[i].processid then
              data.lines.add(rs_thread_id+IntToHex(te.th32ThreadID,8));

          until not thread32Next(ths,te);
        end;
      end;
      closehandle(ths);

      showmodal;
    end;

  end;
  {$endif}
end;

procedure tfrm_process_watcher.FormDestroy(Sender: TObject);
begin
  {$ifdef windows}
  if processwatchthread<>nil then
  begin
    processwatchthread.Terminate;
    processwatchthread.WaitFor;
    processwatchthread.Free;
  end;
  {$endif}
end;

procedure tfrm_process_watcher.panel1_resize(Sender: TObject);
begin
  btn_open.Left := (panel1.clientwidth div 2) - (btn_open.Width div 2);
  btn_attach.Left := (panel1.clientwidth div 2) - (btn_attach.Width div 2);

end;

initialization
  {$i frmProcessWatcherUnit.lrs}

end.
