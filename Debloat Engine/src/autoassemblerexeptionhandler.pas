unit autoassemblerexeptionhandler;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, NewKernelHandler, Clipbrd, betterControls;

type
  taa_exception_info = record
    trylabel: string;
    exceptlabel: string;
  end;

  taa_exception_info_list = array of taa_exception_info;

{$ifdef onebytejumps}
  taa_exception_rip_change_info=record
    originaddress: ptruint;
    destinationlabel: string;
  end;

  taa_exception_rip_change_info_list=array of taa_exception_rip_change_info;
{$endif}

procedure initialize_auto_assembler_exception_handler;
procedure auto_assembler_exception_handler_remove_exception_range(startaddress: ptruint);
procedure auto_assembler_exception_handler_add_exception_range(tryaddress: ptruint;
  exceptionAddress: ptruint);

{$ifdef onebytejumps}
procedure auto_assembler_exception_handler_add_change_rip_entry(rip: ptruint; newrip: ptruint);
procedure auto_assembler_exception_handler_remove_change_rip_entry(rip: ptruint);
function is_auto_assembler_exception_rip_changer(address: ptruint; out destination: ptruint): boolean;
{$endif}

procedure auto_assembler_exception_handler_apply_changes;

function auto_assembler_exception_handler_has_entries: boolean;

implementation

uses autoassembler, symbolhandler, ProcessHandlerUnit, commonTypeDefs;

type
  taa_exception_list_entry = record
    tryaddress: ptruint;
    exceptionaddress: ptruint;
    {$ifdef onebytejumps}
    entrytype: ptruint;
    {$endif}
  end;
  taa_exception_list = array of taa_exception_list_entry;

  taa_exception_list_entry32 = record
    tryaddress: dword;
    exceptionaddress: dword;
    {$ifdef onebytejumps}
    entrytype: dword;
    {$endif}
  end;

  taa_exception_list_entry64 = record
    tryaddress: qword;
    exceptionaddress: qword;
    {$ifdef onebytejumps}
    entrytype: qword;
    {$endif}
  end;

  taa_exception_list32 = array of taa_exception_list_entry32;
  taa_exception_list64 = array of taa_exception_list_entry64;

var
  pid: dword;
  signatureaddress: ptruint;
  setlistaddress: ptruint;
  listaddress: ptruint;

  exceptionlist: taa_exception_list;

function auto_assembler_exception_handler_has_entries: boolean;
begin
  Result := (pid = processid) and (length(Exceptionlist) > 0);
end;

procedure auto_assembler_exception_handler_add_exception_range(tryaddress: ptruint;
  ExceptionAddress: ptruint);
var
  i: integer;
begin
  i := length(exceptionlist);
  setlength(exceptionlist, i + 1);
  exceptionlist[i].tryaddress := tryaddress;
  exceptionlist[i].exceptionaddress := ExceptionAddress;
  {$ifdef onebytejumps}
  exceptionlist[i].entrytype:=0;
  {$endif}
end;

procedure auto_assembler_exception_handler_remove_exception_range(startaddress: ptruint);
var
  i, j: integer;
begin
  i := 0;
  while i < length(exceptionlist) do
  begin
    if exceptionlist[i].tryaddress = startaddress then
    begin
      for j := i to length(exceptionlist) - 2 do
        exceptionlist[j] := exceptionlist[j + 1];

      setlength(exceptionlist, length(Exceptionlist) - 1);
    end
    else
      Inc(i);
  end;
end;

{$ifdef onebytejumps}
procedure auto_assembler_exception_handler_add_change_rip_entry(rip: ptruint; newrip: ptruint);
var i: integer;
begin
  for i:=0 to length(exceptionlist)-1 do
    if (exceptionlist[i].tryaddress=rip) and (exceptionlist[i].entrytype=1) then
    begin

      exceptionlist[i].tryaddress:=rip;
      exceptionlist[i].exceptionaddress:=newrip;
      exceptionlist[i].entrytype:=1;
      exit;
    end;

  i:=length(exceptionlist);
  setlength(exceptionlist, i+1);
  exceptionlist[i].tryaddress:=rip;
  exceptionlist[i].exceptionaddress:=newrip;
  exceptionlist[i].entrytype:=1;
end;

procedure auto_assembler_exception_handler_remove_change_rip_entry(rip: ptruint);
begin
  auto_assembler_exception_handler_remove_exception_range(rip);
end;

function is_auto_assembler_exception_rip_changer(address: ptruint; out destination: ptruint): boolean;
var i: integer;
begin
  result:=false;
  for i:=0 to length(exceptionlist)-1 do
    if (exceptionlist[i].entrytype=1) and (exceptionlist[i].tryaddress=address) then
    begin
      destination:=exceptionlist[i].exceptionaddress;
      exit(true);
    end;
end;

{$endif}

procedure auto_assembler_exception_handler_apply_changes;
var
  params32: record
    list: dword;
    listsize: integer;
    end;

  params64: record
    list: qword;
    listsize: integer;
    end;

  params: pointer;
  th: thandle;

  templist32: taa_exception_list32;
  templist64: taa_exception_list64;
  i: integer;

  oldlist: ptruint;
  x: ptruint;
  y: dword;
begin

  initialize_auto_assembler_exception_handler;

  {$ifdef windows}

  oldlist:=0;
  readprocessmemory(processhandle, pointer(listaddress), @oldlist, 8,x);

  if processhandler.is64Bit then
  begin
    setlength(templist64, length(exceptionlist));
    for i:=0 to length(exceptionlist)-1 do
    begin
      templist64[i].tryaddress:=exceptionlist[i].tryaddress;
      templist64[i].exceptionaddress:=exceptionlist[i].exceptionaddress;

      {$ifdef onebytejumps}
      templist64[i].entrytype:=exceptionlist[i].entrytype;
      {$endif}
    end;
    params64.listsize:=length(exceptionlist);
    if params64.listsize=0 then
      params64.list:=0
    else
    begin
      params64.list:=ptruint(VirtualAllocEx(processhandle, nil,length(templist64)*sizeof(taa_exception_list_entry64),mem_commit or mem_Reserve, PAGE_READWRITE));
      writeprocessmemory(processhandle, pointer(ptruint(params64.list)), @templist64[0], length(templist64)*sizeof(taa_exception_list_entry64), x);
    end;

    params:=VirtualAllocEx(processhandle, nil,sizeof(params64),mem_commit or MEM_RESERVE, PAGE_READWRITE);
    writeprocessmemory(processhandle, pointer(params), @params64, sizeof(params64), x);
  end
  else
  begin
    setlength(templist32, length(exceptionlist));
    for i:=0 to length(exceptionlist)-1 do
    begin
      templist32[i].tryaddress:=exceptionlist[i].tryaddress;
      templist32[i].exceptionaddress:=exceptionlist[i].exceptionaddress;
      {$ifdef onebytejumps}
      templist32[i].entrytype:=exceptionlist[i].entrytype;
      {$endif}
    end;
    params32.listsize:=length(exceptionlist);
    if params32.listsize=0 then
      params32.list:=0
    else
    begin
      params32.list:=ptruint(VirtualAllocEx(processhandle, nil,length(templist32)*sizeof(taa_exception_list_entry32),mem_commit or mem_Reserve, PAGE_READWRITE));
      writeprocessmemory(processhandle, pointer(ptruint(params32.list)), @templist32[0], length(templist32)*sizeof(taa_exception_list_entry32), x);
    end;

    params:=VirtualAllocEx(processhandle, nil,sizeof(params32),mem_commit or MEM_RESERVE, PAGE_READWRITE);
    writeprocessmemory(processhandle, pointer(params), @params32, sizeof(params32), x);
  end;

  th:=CreateRemoteThread(processhandle, nil, 0, pointer(setlistaddress),params,0,y);

  if waitforsingleobject(th,5000)<>WAIT_OBJECT_0 then
    raise exception.create('Failure to set the exception list. Thread error');

  if oldlist<>0 then
    VirtualFreeEx(processhandle, pointer(oldlist), 0, MEM_RELEASE);

  VirtualFreeEx(processhandle, params, 0, MEM_RELEASE);
  {$endif}
end;

procedure initialize_auto_assembler_exception_handler;
var
  init: TStringList;

  eh: ptruint;
  signature: pchar;
  x: ptruint;

  ehallocated: boolean;
  disableinfo: t_disable_info;
  i: integer;
begin
  {$ifdef windows}

  ehallocated:=false;

  if (pid=processid) and (signatureaddress<>0) then
  begin
    getmem(signature,5);
    if readprocessmemory(processhandle, pointer(signatureaddress), signature,4,x) then
    begin
      signature[4]:=#0;
      if signature='AAEH' then ehallocated:=true;
    end;

    FreeMemAndNil(signature);
  end;

  if not ehallocated then
  begin
    setlength(exceptionlist,0);

    init:=tstringlist.create;
    init.add('alloc(Signature,4)');
    init.add('registersymbol(debugnr)');
    init.add('registersymbol(exceptioncount)');
    init.add('registersymbol(exceptionhandler)');
    init.add('registersymbol(vehid)');
    init.add('alloc(MREW,8)');
    init.add('alloc(exceptioncount,4)');
    init.add('alloc(debugnr,4)');
    init.add('alloc(vehid,8)');
    init.add('alloc(List,8)');
    init.add('alloc(ListSize,8)');
    init.add('alloc(ExceptionHandler,1024)');
    init.add('alloc(SetList,1024)');
    init.add('alloc(registereh,128)');
    init.add('label(next)');
    init.add('label(nomatch)');
    init.add('label(match)');
    init.add('label(ExceptionHandler_exit)');
    init.add('');
    init.add('Signature:');
    init.add('db ''AAEH''');
    init.add('');
    init.add('MREW:');
    init.add('dq 0');

    init.add('List:');
    init.add('dq 0');

    init.add('ListSize:');
    init.add('dd 0');

    init.add('SetList:');
    if processhandler.is64bit then
    begin

      init.add('sub rsp,28');

      init.add('mov [rsp+30],rcx');
      init.add('mov rcx,MREW');
      init.add('call AcquireSRWLockExclusive');

      init.add('mov rax,[rsp+30]');
      init.add('mov r8,[rax]');
      init.add('mov r9,[rax+8]');

      init.add('mov [List],r8');
      init.add('mov [ListSize],r9');

      init.add('mov rcx,MREW');
      init.add('call ReleaseSRWLockExclusive');

      init.add('add rsp,28');
      init.add('ret');
    end
    else
    begin
      init.add('push ebp');
      init.add('mov ebp,esp');
      init.add('push MREW');
      init.add('call AcquireSRWLockExclusive');

      init.add('mov eax,[ebp+8]');
      init.add('mov ebx,[eax]');
      init.add('mov ecx,[eax+4]');

      init.add('mov [List],ebx');
      init.add('mov [ListSize],ecx');
      init.add('push MREW');
      init.add('call ReleaseSRWLockExclusive');
      init.add('pop ebp');
      init.add('ret 4');
    end;

    init.add('ExceptionHandler:');
    if processhandler.is64bit then
    begin
      init.add('sub rsp,28');

      init.add('mov [rsp+30],rcx');

      init.add('mov rcx,MREW');
      init.add('call AcquireSRWLockShared');

      init.add('cmp [List],0');
      init.add('je ExceptionHandler_exit');

      init.add('mov rax,[rsp+30]');
      init.add('mov rax,[rax+8]');
      init.add('lea rax,[rax+f8]');

      init.add('mov r8,[List]');
      init.add('mov rcx,[ListSize]');

      init.add('next:');

      init.add('mov r9,[r8]');
      init.add('mov r10,[r8+8]');

      {$ifdef onebytejumps}
      init.add('cmp dword [r8+10],1');
      init.add('jne exceptionhandlerentry');

      init.add('cmp [rax],r9');
      init.add('je match');

      init.add('exceptionhandlerentry:');
      {$endif}

      init.add('cmp [rax],r9');
      init.add('jb nomatch');

      init.add('cmp [rax],r10');
      init.add('jb match');

      init.add('nomatch:');

      {$ifdef onebytejumps}
      init.add('add r8,18');
      {$else}
      init.add('add r8,10');
      {$endif}
      init.add('loop next');

      init.add('xor rax,rax');
      init.add('jmp ExceptionHandler_exit');

      init.add('match:');
      init.add('mov [rax],r10');
      init.add('mov eax,ffffffff');

      init.add('ExceptionHandler_exit:');
      init.add('mov [rsp+30],rax');
      init.add('mov rcx,MREW');
      init.add('call ReleaseSRWLockShared');
      init.add('mov rax,[rsp+30]');
      init.add('add rsp,28');
      init.add('ret');
    end
    else
    begin
      init.add('push ebp');
      init.add('mov ebp,esp');
      init.add('push ebx');
      init.add('push ecx');
      init.add('push edx');
      init.add('push esi');
      init.add('push MREW');
      init.add('call AcquireSRWLockShared');

      init.add('cmp [List],0');
      init.add('je ExceptionHandler_exit');

      init.add('mov eax,[ebp+8]');

      init.add('mov eax,[eax+4]');

      init.add('lea eax,[eax+b8]');

      init.add('mov esi,[List]');
      init.add('mov ecx,[ListSize]');

      init.add('next:');
      init.add('mov ebx,[esi]');
      init.add('mov edx,[esi+4]');

      {$ifdef onebytejumps}
      init.add('cmp dword [esi+8],1');
      init.add('jne exceptionhandlerentry');

      init.add('cmp [eax],ebx');
      init.add('je match');

      init.add('exceptionhandlerentry:');
      {$endif}

      init.add('cmp [eax],ebx');
      init.add('jb nomatch');

      init.add('cmp [eax],edx');
      init.add('jb match');

      init.add('nomatch:');
      {$ifdef onebytejumps}
      init.add('add esi,c');
      {$else}
      init.add('add esi,8');
      {$endif}
      init.add('loop next');
      init.add('mov eax,0');
      init.add('jmp ExceptionHandler_exit');

      init.add('match:');
      init.add('mov [eax],edx');
      init.add('mov eax,ffffffff');

      init.add('ExceptionHandler_exit:');
      init.add('push eax');
      init.add('push MREW');
      init.add('call ReleaseSRWLockShared');
      init.add('pop eax');

      init.add('pop esi');
      init.add('pop edx');
      init.add('pop ecx');
      init.add('pop ebx');

      init.add('pop ebp');
      init.add('ret 4');
    end;

    init.add('registereh:');
    if processhandler.is64bit then
    begin
      init.add('sub rsp,28');
      init.add('mov rcx,1');
      init.add('mov rdx,ExceptionHandler');
      init.add('call AddVectoredExceptionHandler');
      init.add('mov [vehid],rax');
      init.add('add rsp,28');
      init.add('ret');
    end
    else
    begin
      init.add('push ExceptionHandler');
      init.add('push 1');
      init.add('call AddVectoredExceptionHandler');
      init.add('mov [vehid],eax');
      init.add('ret 4');
    end;

    init.add('createthreadandwait(registereh)');

    disableinfo:=t_disable_info.create;

    try
      if not auto_assemble(init, false, true,false,false,disableinfo) then
        raise exception.create('Failure to assemble exception handler');

      for i:=0 to length(disableinfo.allocs)-1 do
      begin
        if lowercase(disableinfo.allocs[i].varname)='signature' then
          signatureaddress:=disableinfo.allocs[i].address
        else
        if lowercase(disableinfo.allocs[i].varname)='list' then
          listaddress:=disableinfo.allocs[i].address
        else
        if lowercase(disableinfo.allocs[i].varname)='setlist' then
          setlistaddress:=disableinfo.allocs[i].address;
      end;

    finally
      init.free;
      disableinfo.free;
    end;

    pid:=processid;
  end;
  {$else}
  raise Exception.Create('{$try}/{$except} is not yet implemented for this system');
  {$endif}
end;

end.
