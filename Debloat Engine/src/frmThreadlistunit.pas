unit frmThreadlistunit;

{$MODE Delphi}
{$warn 4056 off}
{$warn 4082 off}

interface

uses
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls, Menus, StdCtrls, LResources, cefuncproc, CEDebugger, debugHelper,
  newkernelhandler, networkInterface, NetworkDebuggerInterface, networkInterfaceApi,
  betterControls  {$ifdef darwin}
  ,macport, macportdefines
  {$endif};

type

  tfrm_threadlist = class(TForm)
    miRefresh: TMenuItem;
    Separator1: TMenuItem;
    tl_image_list: TImageList;
    lbl_is_wow64: TLabel;
    MenuItem1: TMenuItem;
    mi_copy_value_to_clipboard: TMenuItem;
    mi_clear_debug_registers: TMenuItem;
    mi_freeze_thread: TMenuItem;
    mi_resume_thread: TMenuItem;
    PopupMenu1: TPopupMenu;
    mi_break: TMenuItem;
    thread_treeview: TTreeView;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_break_click(Sender: TObject);
    procedure mi_clear_debug_registers_click(Sender: TObject);
    procedure mi_copy_value_to_clipboard_click(Sender: TObject);
    procedure mi_freeze_thread_click(Sender: TObject);
    procedure mi_refresh_click(Sender: TObject);
    procedure mi_resume_thread_click(Sender: TObject);
    procedure PopupMenu1Popup(Sender: TObject);
    procedure thread_treeview_dbl_click(Sender: TObject);
    procedure thread_treeview_expanding(Sender: TObject; Node: TTreeNode;
      var AllowExpansion: boolean);
  private
  public
    procedure fill_threadlist;
  end;

var
  frm_threadlist: tfrm_threadlist;

implementation

uses debugeventhandler, frmstacktraceunit, DebuggerInterfaceAPIWrapper,
  ProcessHandlerUnit, Parsers, symbolhandler, Clipbrd, GDBServerDebuggerInterface;

resourcestring
  rs_please_first_attach_the_debugger_to_this_process =
    'Please first attach the debugger to this process';
  rs_couldn_t_obtain_context = 'Couldn''t obtain context';
  rs_couldn_t_open_handle = 'Couldn''t open handle';
  rs_tl_change_value = 'Change value';
  rs_tl_what_should_the_new_value_of_this_register_be =
    'What should the new value of this register be?';
  rs_tl_failed_errorcode = 'failed. Errorcode=';
  rs_tl_execute = 'Execute';
  rs_tl_write = 'Write';
  rs_tlio = 'I/O';
  rs_tl_access = 'Access';
  rs_tl1_bytes = '1 byte';
  rs_tl2_bytes = '2 bytes';
  rs_tl8_bytes = '8 bytes';
  rs_tl4_bytes = '4 bytes';
  rs_current = 'Current';
  rs_entry_point = 'Entry Point';

procedure tfrm_threadlist.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
  frm_threadlist := nil;
end;

procedure tfrm_threadlist.FormCreate(Sender: TObject);
begin
  fill_threadlist;

  load_form_position(self);
end;

procedure tfrm_threadlist.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_threadlist.FormShow(Sender: TObject);
begin
  lbl_is_wow64.Visible :=
  {$ifdef cpu64}
processhandler.is64Bit=false
    {$else}
    False
  {$endif}
  ;
end;

procedure tfrm_threadlist.MenuItem1Click(Sender: TObject);
var
  c: TCONTEXT;

  {$ifdef windows}
  {$ifdef cpu64}
  c32: t_context32;
  {$endif}
  {$endif}
  i: integer;
  s: TTreeNode;
  threadlist: TList;

  tid: dword;
  th: THandle;
begin

  zeromemory(@c, sizeof(c));
  c.ContextFlags := CONTEXT_FULL;
  s := thread_treeview.Selected;
  if s <> nil then
  begin

    while s.level > 0 do
      s := s.Parent;

    tid := integer(s.Data);

    if frm_stacktrace = nil then
      frm_stacktrace := tfrm_stacktrace.Create(application);

    if debuggerthread <> nil then
    begin
      threadlist := debuggerthread.lock_threadlist;

      try
        for i := 0 to threadlist.Count - 1 do
        begin
          if t_debug_thread_handler(threadlist[i]).ThreadId = tid then
          begin
            {$ifdef cpu64}
            {$ifdef windows}
            if not processhandler.is64Bit then
            begin
              ZeroMemory(@c32, sizeof(c32));
              c32.ContextFlags:=CONTEXT_FULL;
              wow64_get_thread_context(t_debug_thread_handler(threadlist[i]).handle, c32);
              c.Rip:=c32.Eip;
              c.Rsp:=c32.esp;
              c.Rbp:=c32.ebp;
            end
            else
            {$endif}
            {$endif}
            GetThreadContext(t_debug_thread_handler(threadlist[i]).handle, c);
            break;
          end;
        end;
      finally
        debuggerthread.unlock_threadlist;
      end;
    end
    else
    begin
      th := OpenThread(THREAD_GET_CONTEXT, False, tid);

      if th <> 0 then
      begin
        {$ifdef windows}
        {$ifdef cpu64}
        if not processhandler.is64Bit then
        begin
          ZeroMemory(@c32, sizeof(c32));
          c32.ContextFlags:=CONTEXT_FULL;;
          wow64_get_thread_context(th, c32);
          c.Rip:=c32.Eip;
          c.Rsp:=c32.esp;
          c.Rbp:=c32.ebp;
        end
        else
        {$endif}
        {$endif}
        {$ifdef darwin}
        if MacIsArm64 then
        begin
          exit;
        end
        else
        {$endif}

        GetThreadContext(th, c);

        closehandle(th);
      end;
    end;

    frm_stacktrace.stacktrace(th, @c);

    frm_stacktrace.Show;
  end;

end;

procedure tfrm_threadlist.fill_threadlist;
type
  t_expanded_info = record
    tid: dword;
    selectedIndex: integer;
  end;
  p_expanded_info = ^t_expanded_info;
var
  i, j: integer;
  lastselected: integer;
  threadlist: TList;
  li: TListitem;

  ths: THandle;
  te32: TThreadEntry32;
  {$ifdef windows}
  p: PSystemProcesses;
  {$endif}
  needed: dword;

  {$ifdef windows}
  pp: PSystemProcesses;
  {$endif}

  s: string;

  n: TTreenode;
  expanded_list: TList;
  expinfo: p_expanded_info;
begin
  expanded_list := TList.Create;
  n := thread_treeview.Items.GetFirstNode;
  while n <> nil do
  begin
    if n.Expanded then
    begin
      getmem(expinfo, sizeof(t_expanded_info));
      expinfo^.tid := integer(n.Data);
      expinfo^.selectedIndex := -1;

      for i := 0 to n.Count - 1 do
        if n[i].Selected then
        begin
          expinfo^.selectedIndex := i;
          break;
        end;

      expanded_list.Add(expinfo);
    end;

    n := n.GetNextSibling;
  end;

  thread_treeview.BeginUpdate;
  thread_treeview.Items.Clear;

  if (debuggerthread <> nil) and (current_debugger_interface.controls_the_thread_list) then
  begin
    threadlist := debuggerthread.lock_threadlist;
    try
      for i := 0 to threadlist.Count - 1 do
      begin
        s := inttohex(t_debug_thread_handler(threadlist[i]).ThreadId, 1);
        if debuggerthread.is_waiting_to_continue and
          (debuggerthread.CurrentThread.ThreadId = t_debug_thread_handler(threadlist[i]).ThreadId) then
          s := s + ' (' + rs_current + ')';

        n := thread_treeview.Items.Add(nil, s);
        n.Data := pointer(t_debug_thread_handler(threadlist[i]).ThreadId);
      end;

    finally
      debuggerthread.unlock_threadlist;
    end;
  end
  else
  begin

    ths := CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, processid);

    if ths <> INVALID_HANDLE_VALUE then
    begin
      zeromemory(@te32, sizeof(te32));
      te32.dwSize := sizeof(te32);
      if Thread32First(ths, te32) then
        repeat
          if te32.th32OwnerProcessID = processid then
          begin
            n := thread_treeview.Items.add(nil, inttohex(te32.th32ThreadID, 1));
            n.Data := pointer(te32.th32ThreadID);
          end;

        until not Thread32Next(ths, te32);
      closehandle(ths);
    end;
  end;

  for i := 0 to thread_treeview.Items.Count - 1 do
    thread_treeview.Items[i].HasChildren := True;

  for i := 0 to expanded_list.Count - 1 do
  begin
    expinfo := expanded_list.items[i];

    n := thread_treeview.Items.GetFirstNode;
    while n <> nil do
    begin
      if integer(n.Data) = expinfo^.tid then
      begin
        n.Expand(True);
        if (expinfo^.selectedIndex <> -1) and (expinfo^.selectedIndex < n.Count) then
          n[expinfo^.selectedIndex].Selected := True;
      end;

      n := n.GetNextSibling;
    end;

    freemem(expinfo);
  end;

  expanded_list.Free;

  thread_treeview.EndUpdate;
end;

procedure tfrm_threadlist.mi_break_click(Sender: TObject);
var
  threadlist: TList;
  i: integer;
begin
  if debuggerthread <> nil then
  begin
    if (thread_treeview.Selected <> nil) and (thread_treeview.selected.Level = 0) then
    begin
      threadlist := debuggerthread.lock_threadlist;
      try
        for i := 0 to threadlist.Count - 1 do
        begin
          if t_debug_thread_handler(threadlist[i]).ThreadId = integer(
            thread_treeview.selected.Data) then
          begin
            t_debug_thread_handler(threadlist[i]).break_thread;
            break;
          end;
        end;
      finally
        debuggerthread.unlock_threadlist;
      end;

    end;

  end
  else
    raise Exception.Create(rs_please_first_attach_the_debugger_to_this_process);

end;

procedure tfrm_threadlist.mi_clear_debug_registers_click(Sender: TObject);
var
  threadlist: TList;
  i, j: integer;
  s: ttreenode;
begin
  if debuggerthread <> nil then
  begin
    for j := 0 to thread_treeview.SelectionCount - 1 do
    begin
      s := thread_treeview.Selections[j];

      begin

        while s.level > 0 do
          s := s.parent;

        threadlist := debuggerthread.lock_threadlist;
        try
          for i := 0 to threadlist.Count - 1 do
          begin
            if t_debug_thread_handler(threadlist[i]).ThreadId = integer(s.Data) then
            begin
              t_debug_thread_handler(threadlist[i]).clear_debug_registers;
              break;
            end;
          end;
        finally
          debuggerthread.unlock_threadlist;
        end;
      end;

    end;

  end
  else
    raise Exception.Create(rs_please_first_attach_the_debugger_to_this_process);
end;

procedure tfrm_threadlist.mi_copy_value_to_clipboard_click(Sender: TObject);
var
  s: string;
  i: integer;

  r: TStringList;
begin
  if (thread_treeview.Selected <> nil) and (thread_treeview.Selected.Level = 1) then
  begin
    if thread_treeview.SelectionCount > 1 then
    begin
      r := TStringList.Create;

      for i := 0 to thread_treeview.Items.Count - 1 do
        if thread_treeview.items[i].Selected then
          r.add(thread_treeview.items[i].Text);

      Clipboard.AsText := r.Text;
      r.Free;
    end
    else
    begin
      s := thread_treeview.Selected.Text;
      i := pos('=', s);
      if i <> -1 then
      begin
        s := copy(s, i + 1, length(s));
        Clipboard.AsText := s;
      end;
    end;
  end;
end;

procedure tfrm_threadlist.mi_freeze_thread_click(Sender: TObject);
var
  i: integer;
  s: TTreeNode;
  threadlist: TList;

  tid: dword;
  th: THandle;
begin
  {$ifdef windows}
  s:=thread_treeview.Selected;
  if s<>nil then
  begin

    while s.level>0 do
      s:=s.Parent;

    tid:=integer(s.data);

    if debuggerthread<>nil then
    begin
      threadlist:=debuggerthread.lock_threadlist;
      try
        for i:=0 to threadlist.Count-1 do
        begin
          if t_debug_thread_handler(threadlist[i]).ThreadId=tid then
          begin
            SuspendThread(t_debug_thread_handler(threadlist[i]).handle);
            exit;
          end;
        end;
      finally
        debuggerthread.unlock_threadlist;
      end;
    end;

    begin
      th:=OpenThread(THREAD_SUSPEND_RESUME, false, tid);

      if th<>0 then
      begin
        SuspendThread(th);
        closehandle(th);
      end;
    end;

  end;
  {$endif}
end;

procedure tfrm_threadlist.mi_refresh_click(Sender: TObject);
begin
  fill_threadlist;
end;

procedure tfrm_threadlist.mi_resume_thread_click(Sender: TObject);
var
  i: integer;
  s: TTreeNode;
  threadlist: TList;

  tid: dword;
  th: Thandle;
begin
  {$ifdef windows}
  s:=thread_treeview.Selected;
  if s<>nil then
  begin

    while s.level>0 do
      s:=s.Parent;

    tid:=integer(s.data);

    if debuggerthread<>nil then
    begin
      threadlist:=debuggerthread.lock_threadlist;
      try
        for i:=0 to threadlist.Count-1 do
        begin
          if t_debug_thread_handler(threadlist[i]).ThreadId=tid then
          begin
            ResumeThread(t_debug_thread_handler(threadlist[i]).handle);
            exit;
          end;
        end;
      finally
        debuggerthread.unlock_threadlist;
      end;
    end;

    begin
      th:=OpenThread(THREAD_SUSPEND_RESUME, false, tid);

      if th<>0 then
      begin
        ResumeThread(th);
        closehandle(th);
      end;
    end;

  end;
  {$endif}
end;

procedure tfrm_threadlist.PopupMenu1Popup(Sender: TObject);
begin
  mi_copy_value_to_clipboard.Visible :=
    (thread_treeview.Selected <> nil) and (thread_treeview.Selected.Level = 1);
end;

procedure tfrm_threadlist.thread_treeview_dbl_click(Sender: TObject);
var
  s: TTreeNode;
  th: thandle;
  cp: pcontext;

  regnr: integer;

  regaddress: PPtrUInt;

  v: ptruint;

  input: string;
  tid: dword;

  ai: integer;
  x: boolean;
  {$ifdef windows}
  {$ifdef cpu64}
  use32bitcontext: boolean;
  c32: t_context32;
  {$endif}
  {$endif}

  is_current_debugged_thread: boolean;
begin

  is_current_debugged_thread := False;

  s := thread_treeview.Selected;
  if (s <> nil) and (s.level = 1) then
  begin
    regnr := s.Index;
    ai := s.AbsoluteIndex;

    while s.level > 0 do
      s := s.Parent;

    tid := integer(s.Data);

    if (tid = dword(GetCurrentThreadId)) then exit;

    is_current_debugged_thread := (debuggerthread <> nil) and debuggerthread.is_waiting_to_continue and
      (debuggerthread.CurrentThread.ThreadId = tid);

    if is_current_debugged_thread then
      th := debuggerthread.CurrentThread.handle
    else
      th := OpenThread(THREAD_SUSPEND_RESUME or THREAD_GET_CONTEXT or
        THREAD_SET_CONTEXT or THREAD_QUERY_INFORMATION, False, tid);

    if (th <> 0) then
    begin
      if not is_current_debugged_thread then
        suspendthread(th);

      x := False;

      if is_current_debugged_thread then
        cp := debuggerthread.CurrentThread.context
      else
      begin
        getmem(cp, sizeof(TCONTEXT) + 4096);
        ZeroMemory(cp, sizeof(TCONTEXT) + 4096);
      end;

      try
        {$ifdef cpu64}
        {$ifdef windows}
        use32bitcontext:=(not processhandler.is64Bit) and (ssctrl in GetKeyShiftState);

        if use32bitcontext then
        begin

          ZeroMemory(@c32, sizeof(c32));
          c32.ContextFlags:=CONTEXT_ALL;
          x:=wow64_get_thread_context(th, c32);
          if x then
          begin

            cp^.Dr0:=c32.Dr0;
            cp^.Dr1:=c32.Dr1;
            cp^.Dr2:=c32.Dr2;
            cp^.Dr3:=c32.Dr3;
            cp^.Dr6:=c32.Dr6;
            cp^.Dr7:=c32.Dr7;
            cp^.Rax:=c32.eax;
            cp^.Rbx:=c32.ebx;
            cp^.Rcx:=c32.ecx;
            cp^.Rdx:=c32.edx;
            cp^.Rsi:=c32.esi;
            cp^.Rdi:=c32.edi;
            cp^.Rbp:=c32.ebp;
            cp^.Rsp:=c32.esp;
            cp^.Rip:=c32.eip;

          end;
        end
        else
        {$endif}
        {$endif}
        begin
          if not is_current_debugged_thread then
          begin
            cp^.ContextFlags := CONTEXT_ALL or CONTEXT_EXTENDED_REGISTERS;
            x := GetThreadContext(th, cp^);
          end
          else
            x := True;
        end;

        if x then
        begin
          case regnr of
            0: regaddress := @cp^.Dr0;
            1: regaddress := @cp^.Dr1;
            2: regaddress := @cp^.Dr2;
            3: regaddress := @cp^.Dr3;
            4: regaddress := @cp^.Dr6;
            5: regaddress := @cp^.Dr7;

            6: regaddress := @cp^.
              {$ifdef cpu64}
rax
                {$else}
                eax
              {$endif}
              ;
            7: regaddress := @cp^.
              {$ifdef cpu64}
rbx
                {$else}
                ebx
              {$endif}
              ;
            8: regaddress := @cp^.
              {$ifdef cpu64}
rcx
                {$else}
                ecx
              {$endif}
              ;
            9: regaddress := @cp^.
              {$ifdef cpu64}
rdx
                {$else}
                edx
              {$endif}
              ;
            10: regaddress := @cp^.
              {$ifdef cpu64}
rsi
                {$else}
                esi
              {$endif}
              ;
            11: regaddress := @cp^.
              {$ifdef cpu64}
rdi
                {$else}
                edi
              {$endif}
              ;
            12: regaddress := @cp^.
              {$ifdef cpu64}
rbp
                {$else}
                ebp
              {$endif}
              ;
            13: regaddress := @cp^.
              {$ifdef cpu64}
rsp
                {$else}
                esp
              {$endif}
              ;
            14: regaddress := @cp^.
              {$ifdef cpu64}
rip
                {$else}
                eip
              {$endif}
              ;

              {$ifdef cpu64}
            15: regaddress:=@cp^.r8;
            16: regaddress:=@cp^.r9;
            17: regaddress:=@cp^.r10;
            18: regaddress:=@cp^.r11;
            19: regaddress:=@cp^.r12;
            20: regaddress:=@cp^.r13;
            21: regaddress:=@cp^.r14;
            22: regaddress:=@cp^.r15;
              {$endif}
            else
              raise Exception.Create('Invalid register');
          end;

          if processhandler.is64Bit then
            v := regaddress^
          else
            v := pdword(regaddress)^;

          input := inttohex(v, 8);
          InputQuery(rs_tl_change_value, rs_tl_what_should_the_new_value_of_this_register_be,
            input);

          v := symhandler.get_address_from_name(input);

          if processhandler.is64Bit then
            regaddress^ := v
          else
            pdword(regaddress)^ := v;

          {$ifdef cpu64}
          {$ifdef windows}
          if use32bitcontext then
          begin
            c32.ContextFlags:=CONTEXT_ALL;
            c32.Dr0:=cp^.Dr0;
            c32.Dr1:=cp^.Dr1;
            c32.Dr2:=cp^.Dr2;
            c32.Dr3:=cp^.Dr3;
            c32.Dr6:=cp^.Dr6;
            c32.Dr7:=cp^.Dr7;
            c32.eax:=cp^.Rax;
            c32.ebx:=cp^.rbx;
            c32.ecx:=cp^.rcx;
            c32.edx:=cp^.rdx;
            c32.esi:=cp^.rsi;
            c32.edi:=cp^.rdi;
            c32.ebp:=cp^.rbp;
            c32.esp:=cp^.rsp;
            c32.eip:=cp^.rip;

            if not wow64_set_thread_context(th, c32) then
              showmessage(rs_tl_failed_errorcode+inttostr(GetLastError));
          end
          else
          {$endif}
          {$endif}
          begin
            if is_current_debugged_thread then
            begin
              debuggerthread.CurrentThread.setContext;
              debuggerthread.CurrentThread.fill_context;

            end
            else
            begin
              cp^.ContextFlags := CONTEXT_ALL or CONTEXT_EXTENDED_REGISTERS;
              if not SetThreadContext(th, cp^) then
                ShowMessage(rs_tl_failed_errorcode + IntToStr(GetLastError));
            end;
          end;
        end;

        if not is_current_debugged_thread then
        begin
          resumethread(th);
          closehandle(th);
        end;

        s.Collapse(True);
        s.DeleteChildren;
        s.HasChildren := True;
        s.Expand(True);

        thread_treeview.Selected := thread_treeview.Items[ai];
        thread_treeview.selected.MakeVisible;
      finally
        if not is_current_debugged_thread then
          freemem(cp);
      end;
    end;
  end;
end;

procedure tfrm_threadlist.thread_treeview_expanding(Sender: TObject; Node: TTreeNode;
  var AllowExpansion: boolean);

  function rw2str(x: byte): string;
  begin
    Result := '';
    case x of
      0: Result := rs_tl_execute;
      1: Result := rs_tl_write;
      2: Result := rs_tlio;
      3: Result := rs_tl_access;
    end;
  end;

  function len2str(x: byte): string;
  begin
    Result := '';
    case x of
      0: Result := rs_tl1_bytes;
      1: Result := rs_tl2_bytes;
      2: Result := rs_tl8_bytes;
      3: Result := rs_tl4_bytes;
    end;
  end;

var
  c: TContext;
  ca: TARMCONTEXT;
  ca64: TARM64CONTEXT;

  tid:
  {$ifdef darwin}
qword
  {$else}
  dword
  {$endif}
  ;
  th: thandle;

  prefix: char;
  s: string;
  rw: byte;
  len: byte;

  drinfo: string;

  {$ifdef windows}
  ldtentry: TLDTEntry;
  {$endif}
  i: integer;
  x: boolean;

  tempp: ptruint;

  {$ifdef windows}
  {$ifdef cpu64}
  use32bitcontext: boolean;
  c32: t_context32;
  {$endif}
  {$endif}

  cenet: tce_connection;

  tbi: THREAD_BASIC_INFORMATION;
  startaddress: qword;

  n: TTreeNode;
begin
  drinfo := ' ';

  if node.level = 0 then
  begin

    if node.HasChildren then
      Node.DeleteChildren;

    tid :=
      {$ifdef darwin}
qword
      {$else}
      integer
      {$endif}
      (node.Data);

    cenet := getConnection;
    if cenet <> nil then
    begin

      begin

        if processhandler.system_architecture = arch_arm then
        begin
          if not processhandler.is64bit then
          begin
            if NetworkDebuggerInterface.get_thread_context_arm(tid, ca) then
            begin
              with thread_treeview.items do
              begin
                AddChild(node, 'R0=' + inttohex(ca.R0, 8));
                AddChild(node, 'R1=' + inttohex(ca.R1, 8));
                AddChild(node, 'R2=' + inttohex(ca.R2, 8));
                AddChild(node, 'R3=' + inttohex(ca.R3, 8));
                AddChild(node, 'R4=' + inttohex(ca.R4, 8));
                AddChild(node, 'R5=' + inttohex(ca.R5, 8));
                AddChild(node, 'R6=' + inttohex(ca.R6, 8));
                AddChild(node, 'R7=' + inttohex(ca.R7, 8));
                AddChild(node, 'R8=' + inttohex(ca.R8, 8));
                AddChild(node, 'R9=' + inttohex(ca.R9, 8));
                AddChild(node, 'R10=' + inttohex(ca.R10, 8));
                AddChild(node, 'FP=' + inttohex(ca.FP, 8));
                AddChild(node, 'IP=' + inttohex(ca.IP, 8));
                AddChild(node, 'SP=' + inttohex(ca.SP, 8));
                AddChild(node, 'LR=' + inttohex(ca.LR, 8));
                AddChild(node, 'PC=' + inttohex(ca.PC, 8));
                AddChild(node, 'CPSR=' + inttohex(ca.CPSR, 8));
                AddChild(node, 'ORIG_R0=' + inttohex(ca.ORIG_R0, 8));
              end;
            end;
          end
          else
          begin
            if NetworkDebuggerInterface.get_thread_context_arm64(tid, ca64) then
            begin
              with thread_treeview.items do
              begin
                for i := 0 to 30 do
                  AddChild(node, 'X' + IntToStr(i) + '=' + inttohex(ca64.regs.X[i], 16));

                AddChild(node, 'SP=' + inttohex(ca64.SP, 8));
                AddChild(node, 'PC=' + inttohex(ca64.PC, 8));
                AddChild(node, 'PSTATE=' + inttohex(ca64.PSTATE, 8));
              end;
            end;
          end;

        end
        else
        begin
          if NetworkDebuggerInterface.GetThreadContext(tid, c) then
          begin

            if processhandler.is64Bit then
              prefix := 'r'
            else
              prefix := 'e';

            with thread_treeview.items do
            begin
              AddChild(node, prefix + 'ax=' + inttohex(c.
                {$ifdef cpu64}
rax
                {$else}
                eax
                {$endif}
                , 8));
              AddChild(node, prefix + 'bx=' + inttohex(c.
                {$ifdef cpu64}
rbx
                {$else}
                ebx
                {$endif}
                , 8));
              AddChild(node, prefix + 'cx=' + inttohex(c.
                {$ifdef cpu64}
rcx
                {$else}
                ecx
                {$endif}
                , 8));
              AddChild(node, prefix + 'dx=' + inttohex(c.
                {$ifdef cpu64}
rdx
                {$else}
                edx
                {$endif}
                , 8));
              AddChild(node, prefix + 'si=' + inttohex(c.
                {$ifdef cpu64}
rsi
                {$else}
                esi
                {$endif}
                , 8));
              AddChild(node, prefix + 'di=' + inttohex(c.
                {$ifdef cpu64}
rdi
                {$else}
                edi
                {$endif}
                , 8));
              AddChild(node, prefix + 'bp=' + inttohex(c.
                {$ifdef cpu64}
rbp
                {$else}
                ebp
                {$endif}
                , 8));
              AddChild(node, prefix + 'sp=' + inttohex(c.
                {$ifdef cpu64}
rsp
                {$else}
                esp
                {$endif}
                , 8));
              AddChild(node, prefix + 'ip=' + inttohex(c.
                {$ifdef cpu64}
rip
                {$else}
                eip
                {$endif}
                , 8));

              {$ifdef cpu64}
              if processhandler.is64bit then
              begin
                AddChild(node,'r8='+inttohex(c.r8,8));
                AddChild(node,'r9='+inttohex(c.r9,8));
                AddChild(node,'r10='+inttohex(c.r10,8));
                AddChild(node,'r11='+inttohex(c.r11,8));
                AddChild(node,'r12='+inttohex(c.r12,8));
                AddChild(node,'r13='+inttohex(c.r13,8));
                AddChild(node,'r14='+inttohex(c.r14,8));
                AddChild(node,'r15='+inttohex(c.r15,8));
              end;
              {$endif}

              thread_treeview.items.AddChild(node, 'cs=' + inttohex(c.SegCs, 8));
              {$ifdef cpu64}

              AddChild(node,'fsbase='+inttohex(c.P2Home,8));
              AddChild(node,'gsbase='+inttohex(c.P3Home,8));
              {$endif}

            end;
          end;
        end;

      end;
    end
    else
    begin

      th := OpenThread(THREAD_QUERY_INFORMATION or THREAD_GET_CONTEXT, False, tid);
      if th <> 0 then
      begin
        zeromemory(@c, SizeOf(c));
        c.ContextFlags := CONTEXT_ALL or CONTEXT_EXTENDED_REGISTERS;

        {$ifdef cpu64}
        {$ifdef windows}
        use32bitcontext:=(not processhandler.is64Bit) and (ssctrl in GetKeyShiftState);

        if use32bitcontext then
        begin

          ZeroMemory(@c32, sizeof(c32));
          c32.ContextFlags:=CONTEXT_ALL;
          x:=wow64_get_thread_context(th, c32);
          if x then
          begin

            c.Dr0:=c32.Dr0;
            c.Dr1:=c32.Dr1;
            c.Dr2:=c32.Dr2;
            c.Dr3:=c32.Dr3;
            c.Dr6:=c32.Dr6;
            c.Dr7:=c32.Dr7;
            c.Rax:=c32.eax;
            c.Rbx:=c32.ebx;
            c.Rcx:=c32.ecx;
            c.Rdx:=c32.edx;
            c.Rsi:=c32.esi;
            c.Rdi:=c32.edi;
            c.Rbp:=c32.ebp;
            c.Rsp:=c32.esp;
            c.Rip:=c32.eip;
            c.SegCs:=c32.SegCs;
            c.SegGs:=c32.seggs;
            c.segfs:=c32.SegFs;
          end;
        end
        else
        {$endif}
        {$endif}

        {$ifdef darwin}
        if MacIsArm64 then
        begin
          ca64.ContextFlags:=1;
          if get_thread_context_arm64(th, ca64) then
          with thread_treeview.items do
          begin
            for i:=0 to 30 do
              AddChild(node,'X'+inttostr(i)+'='+inttohex(ca64.regs.X[i],16));

            AddChild(node,'SP='+inttohex(ca64.SP,8));
            AddChild(node,'PC='+inttohex(ca64.PC,8));
            AddChild(node,'PSTATE='+inttohex(ca64.PSTATE,8));

            n:=AddChild(node,'Breakpoints');
            for i:=0 to arm_breakpoints_count-1 do
              AddChild(n, inttohex(ca64.debugstate.bvr[i],16)+' : '+inttohex(ca64.debugstate.bcr[i].value,1));

            n:=AddChild(node,'Watchpoints');
            for i:=0 to arm_watchpoints_count-1 do
              AddChild(n, inttohex(ca64.debugstate.wvr[i],16)+' : '+inttohex(ca64.debugstate.wcr[i].value,1));

            AddChild(node,'mdscr_el1='+inttohex(ca64.debugstate.mdscr_el1,8));
          end;
        end
        else
        begin
        {$endif}

        x := getThreadContext(th, c);

        if x then
        begin
          thread_treeview.items.AddChild(node, 'dr0=' + inttohex(c.Dr0,
            {$ifdef cpu64}
16
            {$else}
            8
            {$endif}
            ));
          thread_treeview.items.AddChild(node, 'dr1=' + inttohex(c.Dr1,
            {$ifdef cpu64}
16
            {$else}
            8
            {$endif}
            ));
          thread_treeview.items.AddChild(node, 'dr2=' + inttohex(c.Dr2,
            {$ifdef cpu64}
16
            {$else}
            8
            {$endif}
            ));
          thread_treeview.items.AddChild(node, 'dr3=' + inttohex(c.Dr3,
            {$ifdef cpu64}
16
            {$else}
            8
            {$endif}
            ));
          thread_treeview.items.AddChild(node, 'dr6=' + inttohex(c.Dr6,
            {$ifdef cpu64}
16
            {$else}
            8
            {$endif}
            ));

          s := 'dr7=' + inttohex(c.Dr7,
            {$ifdef cpu64}
16
            {$else}
            8
            {$endif}
            );

          if c.dr7 and 1 = 1 then
          begin
            rw := (c.dr7 shr 16) and 3;
            len := (c.dr7 shr 18) and 3;

            drinfo := drinfo + '1(' + rw2str(rw) + ' - ' + len2str(len) + ') ';
          end;

          if c.dr7 and 4 = 4 then
          begin
            rw := (c.dr7 shr 20) and 3;
            len := (c.dr7 shr 22) and 3;

            drinfo := drinfo + '2(' + rw2str(rw) + ' - ' + len2str(len) + ') ';
          end;

          if c.dr7 and 16 = 16 then
          begin
            s := s + '3(';
            rw := (c.dr7 shr 24) and 3;
            len := (c.dr7 shr 26) and 3;

            drinfo := drinfo + '3(' + rw2str(rw) + ' - ' + len2str(len) + ') ';
          end;

          if c.dr7 and 64 = 64 then
          begin

            rw := (c.dr7 shr 28) and 3;
            len := (c.dr7 shr 30) and 3;

            drinfo := drinfo + '4(' + rw2str(rw) + ' - ' + len2str(len) + ') ';
          end;

          if drinfo <> '' then
            s := s + ' :' + drinfo;

          thread_treeview.items.AddChild(node, s);

          if processhandler.is64Bit then
            prefix := 'r'
          else
            prefix := 'e';

          thread_treeview.items.AddChild(node, prefix + 'ax=' + inttohex(c.
            {$ifdef cpu64}
rax
            {$else}
            eax
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'bx=' + inttohex(c.
            {$ifdef cpu64}
rbx
            {$else}
            ebx
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'cx=' + inttohex(c.
            {$ifdef cpu64}
rcx
            {$else}
            ecx
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'dx=' + inttohex(c.
            {$ifdef cpu64}
rdx
            {$else}
            edx
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'si=' + inttohex(c.
            {$ifdef cpu64}
rsi
            {$else}
            esi
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'di=' + inttohex(c.
            {$ifdef cpu64}
rdi
            {$else}
            edi
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'bp=' + inttohex(c.
            {$ifdef cpu64}
rbp
            {$else}
            ebp
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'sp=' + inttohex(c.
            {$ifdef cpu64}
rsp
            {$else}
            esp
            {$endif}
            , 8));
          thread_treeview.items.AddChild(node, prefix + 'ip=' + inttohex(c.
            {$ifdef cpu64}
rip
            {$else}
            eip
            {$endif}
            , 8));

          {$ifdef cpu64}
            if processhandler.is64bit then
            begin
              thread_treeview.items.AddChild(node,'r8='+inttohex(c.r8,8));
              thread_treeview.items.AddChild(node,'r9='+inttohex(c.r9,8));
              thread_treeview.items.AddChild(node,'r10='+inttohex(c.r10,8));
              thread_treeview.items.AddChild(node,'r11='+inttohex(c.r11,8));
              thread_treeview.items.AddChild(node,'r12='+inttohex(c.r12,8));
              thread_treeview.items.AddChild(node,'r13='+inttohex(c.r13,8));
              thread_treeview.items.AddChild(node,'r14='+inttohex(c.r14,8));
              thread_treeview.items.AddChild(node,'r15='+inttohex(c.r15,8));
            end;
          {$endif}

          thread_treeview.items.AddChild(node, 'cs=' + inttohex(c.SegCs, 8));

          {$ifdef windows}
            i:=NtQueryInformationThread(th, ThreadBasicInformation, @tbi, sizeof(tbi), @x);
            if i=0 then
              thread_treeview.items.AddChild(node,'TEB='+inttohex(qword(tbi.TebBaseAddress),8));

            i:=NtQueryInformationThread(th, ThreadQuerySetWin32StartAddress, @startaddress, sizeof(startaddress), @x);
            if i=0 then
              thread_treeview.items.AddChild(node, rs_entry_point+'='+inttohex(qword(startaddress), 8));

          {$endif}

          {$ifdef windows}
            if not processhandler.is64Bit then
            begin
              if GetThreadSelectorEntry(th, c.segFs, ldtentry) then
                thread_treeview.items.AddChild(node,'fsbase='+inttohex(ldtentry.BaseLow+ldtentry.HighWord.Bytes.BaseMid shl 16+ldtentry.HighWord.Bytes.BaseHi shl 24,8));

              if GetThreadSelectorEntry(th, c.SegGs, ldtentry) then
                thread_treeview.items.AddChild(node,'gsbase='+inttohex(ldtentry.BaseLow+ldtentry.HighWord.Bytes.BaseMid shl 16+ldtentry.HighWord.Bytes.BaseHi shl 24,8));
            end;
          {$endif}

        end
        else
          thread_treeview.items.AddChild(node, rs_couldn_t_obtain_context);
        {$ifdef darwin}
        end;
        {$endif}

        closehandle(th);
      end else
        thread_treeview.items.AddChild(node, rs_couldn_t_open_handle);

    end;

    AllowExpansion := True;
  end
  else
    AllowExpansion :=
  {$ifdef darwin}
true
      {$else}
      False
  {$endif}
  ;
end;

initialization
  {$i frmThreadlistunit.lrs}

end.
