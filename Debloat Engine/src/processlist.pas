unit ProcessList;

{$mode delphi}

interface

uses
  {$ifdef windows}jwawindows, windows, {$endif}
  {$ifdef darwin}macport,{$endif}
  cefuncproc, LazUTF8, Classes, SysUtils{$ifndef JNI}, StdCtrls{$endif},
  ProcessHandlerUnit {$ifdef JNI},unixporthelper{$endif}, newkernelhandler;

{$ifndef jni}
procedure GetProcessList(ProcessList: TListBox; no_pid: boolean = False); overload;
{$endif}
procedure GetProcessList(ProcessList: TStrings; no_pid: boolean = False;
  no_process_info: boolean = False); overload;
procedure sanitize_process_list(processlist: TStrings);
procedure clean_process_list(processlist: TStrings);

function get_first_module_name(processid: dword): string;

procedure pidlookup_init;
function pidexists(pid: dword): boolean;
function getpidname(pid: dword): string;

var
  get_process_icons: boolean;
  processes_current_user_only: boolean;

implementation

uses Globals, commonTypeDefs, DebuggerInterfaceAPIWrapper, networkInterfaceApi,
  GDBServerDebuggerInterface, maps
  {$ifdef windows}, DBK32functions{$endif}
  {$ifdef darwin}
  , macportdefines
{$endif}
  ;

resourcestring
  rs_i_can_t_get_the_process_list_you_are_propably_using_windows_nt =
    'I can''t get the process list. You are propably using windows NT. Use the window list instead!';

var
  pidlookup: TMap;

procedure pidlookup_init;
var
  ths: THandle;
  pe: TProcessEntry32;
  mi: TMapIterator;
  t: pchar;
  pname: string;
  pid: dword;
begin
  if pidlookup <> nil then
  begin
    mi := TMapIterator.Create(pidlookup);
    mi.First;
    while not mi.EOM do
    begin
      t := nil;
      mi.GetData(t);
      if t <> nil then
        StrDispose(t);

      mi.Next;
    end;

    mi.Free;
    pidlookup.Free;
  end;

  pidlookup := tmap.Create(itu8, sizeof(PChar));

  ths := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);

  if (ths <> 0) and (ths <> INVALID_HANDLE_VALUE) then
  begin
    try

      ZeroMemory(@pe, sizeof(pe));
      pe.dwSize := sizeof(pe);

      if Process32First(ths, pe) then
      begin
        repeat

          if pe.th32ProcessID = 0 then continue;

          pname := PChar(@pe.szExeFile[0]);
          pname := extractfilename(pname);

          t := strnew(PChar(pname));
          pid := pe.th32ProcessID;
          pidlookup.Add(pid, t);
        until not Process32Next(ths, pe);

      end;

    finally
      closehandle(ths);
    end;
  end;

end;

function pidexists(pid: dword): boolean;
begin
  if pidlookup = nil then
    pidlookup_init;

  Result := pidlookup.HasId(pid);
end;

function getpidname(pid: dword): string;
var
  s: pchar;
begin
  if pidlookup = nil then pidlookup_init;

  if pidlookup.GetData(pid, s) then
    Result := s
  else
    Result := '';
end;

function get_first_module_name(processid: dword): string;
var
  snap_handle: THandle;
  check: boolean;
  module_entry: MODULEENTRY32;
begin
  Result := '';
  if getconnection <> nil then
    snap_handle := CreateToolhelp32Snapshot(TH32CS_SNAPFIRSTMODULE
      {$ifdef darwin}
or TH32CS_SNAPMODULEFIRSTONLY
{$endif}
      , processid)
  else
    snap_handle := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE
      {$ifdef darwin}
or TH32CS_SNAPMODULEFIRSTONLY
{$endif}
      , processid);

  if snap_handle <> 0 then
  begin
    module_entry.dwSize := sizeof(module_entry);
    if Module32First(snap_handle, module_entry) then
      Result := module_entry.szExePath
    else
      Result := '';

    closehandle(snap_handle);
  end;
end;

procedure sanitize_process_list(processlist: TStrings);
var
  i: integer;
  {$IFDEF WINDOWS}
  process_list_info: p_process_list_info;
{$ENDIF}
begin
  {$ifdef windows}
  for i:=0 to processlist.count-1 do
    if processlist.Objects[i]<>nil then
    begin
      process_list_info:= pointer( processlist.Objects[i]);

      if (process_list_info^.process_icon<>0) and (process_list_info^.process_icon<>HWND(-1)) then
      begin
        if process_list_info^.processID<>GetCurrentProcessId then
          DestroyIcon(process_list_info^.process_icon);
      end;

      freemem(process_list_info);

      processlist.Objects[i]:=nil;
    end;
{$endif}
end;

procedure clean_process_list(processlist: TStrings);
begin

  sanitize_process_list(processlist);
  processlist.Clear;
end;

{$ifdef windows}
procedure stealth_merge_into_process_list(ProcessList: TStrings; no_pid: boolean; no_process_info: boolean);
var
  entries: t_stealth_proc_array;
  seen: TMap;
  i, j, k: integer;
  pid_dw: dword;
  tag: dword;
  existing: string;
  name_s: string;
  line: string;
  process_list_info: p_process_list_info;
  pid_from_line: dword;
begin
  if hdevice = INVALID_HANDLE_VALUE then exit;
  if not stealth_process_list(entries) then exit;
  if length(entries) = 0 then exit;

  name_s := '';
  seen := TMap.Create(itu4, sizeof(byte));
  try
    for j := 0 to ProcessList.Count - 1 do
    begin
      existing := ProcessList[j];
      if length(existing) >= 8 then
      begin
        if not trystrtoint('$' + copy(existing, 1, 8), integer(pid_from_line)) then continue;
        tag := 1;
        if not seen.HasId(pid_from_line) then seen.Add(pid_from_line, tag);
      end;
    end;

    for i := 0 to high(entries) do
    begin
      pid_dw := dword(entries[i].pid);
      if pid_dw = 0 then continue;
      if seen.HasId(pid_dw) then continue;
      k := 0;
      while (k < 16) and (entries[i].image_name[k] <> #0) do inc(k);
      setlength(name_s, k);
      if k > 0 then move(entries[i].image_name[0], name_s[1], k);
      if name_s = '' then name_s := 'hidden';
      if no_pid then
        line := name_s
      else
        line := inttohex(pid_dw, 8) + '-' + name_s;
      if no_process_info then
        ProcessList.Add(line)
      else
      begin
        getmem(process_list_info, sizeof(t_process_list_info));
        process_list_info^.processID := pid_dw;
        process_list_info^.process_icon := 0;
        process_list_info^.winhandle := 0;
        ProcessList.AddObject(line, TObject(process_list_info));
      end;
      tag := 1;
      seen.Add(pid_dw, tag);
    end;
  finally
    seen.Free;
  end;
end;
{$endif}

procedure GetProcessList(ProcessList: TStrings; no_pid: boolean = False;
  no_process_info: boolean = False);
var
  snap_handle: THandle;
  process_entry: PROCESSENTRY32;
  Check: boolean;
  {$IFDEF WINDOWS}
    lwindir: string;
    HI: HICON;
    process_list_info: p_process_list_info;
{$ENDIF}
  i, j: integer;
  s, s2: string;
begin
  clean_process_list(ProcessList);

  if current_debugger_interface is tgdb_server_debugger_interface then
  begin
    tgdb_server_debugger_interface(current_debugger_interface).getProcessList(processlist);
    if processlist.Count <> 0 then exit;
  end;

  {$ifdef darwin}
  if getconnection=nil then
  begin
    macport.GetProcessList(processlist);
    exit;
  end;
{$endif}

  {$ifdef windows}
  lwindir:=lowercase(WindowsDir);
  process_list_info:=nil;
  HI:=0;

  j:=0;

{$endif}

  snap_handle := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);

  if snap_handle <> 0 then
  begin

    ZeroMemory(@process_entry, sizeof(process_entry));

    if not assigned(Process32First) then
    begin

      exit;
    end;

    process_entry.dwSize := SizeOf(process_entry);

    {$ifdef windows}
    if getconnection<>nil then
      no_process_info:=true;
{$else}
    no_process_info := True;
{$endif}

    Check := Process32First(snap_handle, process_entry);
    while check do
    begin

      {$ifdef windows}

      if (not processes_current_user_only) or (get_user_name_from_pid(process_entry.th32ProcessID)=username) then
{$endif}
      begin
        if process_entry.th32ProcessID <> 0 then
        begin

          {$ifdef windows}
          if not no_process_info then
          begin

            getmem(process_list_info,sizeof(t_process_list_info));
            process_list_info.processID:=process_entry.th32ProcessID;
            process_list_info.process_icon:=0;
            process_list_info.winhandle:=0;
          end;
{$endif}

          if no_pid then
            s := ''
          else
            s := IntTohex(process_entry.th32ProcessID, 8) + '-';

          s := s + ExtractFilename(WinCPToUTF8(process_entry.szExeFile));

          {$ifdef windows}
          if no_process_info then
            ProcessList.Add(s)
          else
            ProcessList.AddObject(s, TObject(process_list_info));
{$else}
          ProcessList.Add(s);
{$endif}
        end;
      end;

      check := Process32Next(snap_handle, process_entry);
    end;

    closehandle(snap_handle);
  end
  else
  begin

    {$ifdef windows}
    raise exception.Create(rs_i_can_t_get_the_process_list_you_are_propably_using_windows_nt);
{$endif}
  end;

  {$ifdef windows}
  stealth_merge_into_process_list(ProcessList, no_pid, no_process_info);
{$endif}
end;

{$ifndef JNI}
procedure GetProcessList(ProcessList: TListBox; no_pid: boolean = False);
{$IFDEF WINDOWS}
var sl: tstringlist;
    i: integer;
    pli: p_process_list_info;
{$ENDIF}
begin
  {$ifdef darwin}
  macport.GetProcessList(processlist.Items);
  {$endif}

  {$ifdef windows}
  sl:=tstringlist.create;
  try
    processlist.Sorted:=false;
    for i:=0 to processlist.Items.count-1 do
      if processlist.Items.Objects[i]<>nil then
      begin
        pli:=pointer(processlist.Items.Objects[i]);
        if (pli^.process_icon<>0) and (pli^.process_icon<>HWND(-1)) then
        begin
          if pli^.processID<>GetCurrentProcessId then
            DestroyIcon(pli^.process_icon);
        end;
        freemem(pli);
        processlist.Items.Objects[i]:=nil;
      end;

    processlist.Items.Clear;

    GetProcessList(sl, no_pid);
    processlist.Items.AddStrings(sl);
  finally
    sl.free;
  end;
  {$endif}
end;
{$endif}

end.
