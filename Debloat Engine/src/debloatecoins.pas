unit debloatecoins;

{$mode delphi}

interface

{$IFDEF windows}
uses
  jwawindows, windows, newkernelhandler, Classes, SysUtils, dialogs, betterControls;

procedure enable_cheat_e_coin_system;

procedure decrease_cheat_e_coin_count; stdcall;
function get_cheat_e_coin_count: integer;

function check_coin_status: integer;
{$ENDIF}

implementation

{$IFDEF windows}
uses forms, frmMicrotransactionsUnit, ceregistry, luahandler, mainunit2;

var
  _decrease_count: integer;
  something: integer;
  _get_count: integer;
  c2: pinteger;
  c3: pinteger;

  mainthreadhandle: THandle;
  context: PCONTEXT;
  contextmem: pointer;

threadvar
  actualcount: pinteger;

function antidebug1: integer; stdcall;
begin
  result:=GetTickCount64;
end;

function antidebug2(x: dword): dword; stdcall;
begin
  if x>5 then
    raise exception.create('It''s not that easy')
  else
    result:=10;
end;

function antidebug3(x: dword): dword; stdcall;
begin
  result:=x+$100;
end;

procedure setup_context;
begin
  context^.ContextFlags:=CONTEXT_DEBUG_REGISTERS;
  if GetThreadContext(mainthreadhandle,context^) then
  begin

    context.Dr0:=ptruint(@_decrease_count);
    context.dr1:=ptruint(@_get_count);
    context.dr2:=ptruint(@antidebug1);
    context.dr3:=ptruint(@antidebug2);
    context.dr7:=$fd0055;

    SetThreadContext(mainthreadhandle,context^);
  end;
end;

procedure clear_dr_context;
begin
  context^.ContextFlags:=CONTEXT_DEBUG_REGISTERS;
  if GetThreadContext(mainthreadhandle,context^) then
  begin
    context.dr7:=0;
    SetThreadContext(mainthreadhandle,context^);
  end;
end;

function cec_exception_handler(ExceptionInfo: windows.PEXCEPTION_POINTERS): LONG; stdcall;
var
  v,v2: dword;
  c: PContext;
  s: string;
  i: integer;

  newv: pinteger;
begin
  result:=EXCEPTION_CONTINUE_SEARCH;

  asm
    push dword $202
    {$ifdef cpu64}
    popfq
    {$else}
    popfd
    {$endif}
  end;
  setup_context;

  c:=PContext(ExceptionInfo^.ContextRecord);

  case ExceptionInfo^.ExceptionRecord.ExceptionCode of
    EXCEPTION_SINGLE_STEP, STATUS_WX86_SINGLE_STEP:
    begin

      if (c^.Dr6 and 1=1) then
      begin

        if (c3<>nil) and (c3^=actualcount^) then
        begin

          exitProcess(1);
          asm
            {$ifdef cpu64}
            mov rsp,0
            mov rbp,0
            {$else}
            mov esp,0
            mov ebp,0
            {$endif}
          end;
          exit;
        end;

        getmem(newv,4+random(64));
        if c3<>nil then
          freemem(c3);

        c3:=newv;
        c3^:=actualcount^;

        v:=(dword(actualcount^) xor dword(antidebug1)) shr dword(13);

        asm
          push dword $202
          {$ifdef cpu64}
          popfq
          {$else}
          popfd
          {$endif}
        end;
        v2:=dword(c2^ xor (antidebug2($deadf023)));

        asm
          push dword $202
          {$ifdef cpu64}
          popfq
          {$else}
          popfd
          {$endif}
        end;

        if v2<>v then
        begin

          v:=0
        end
        else
          dec(v);

        freemem(c2);
        getmem(c2,4+random(64));

        c2^:=integer(dword(v) xor antidebug2($deadf023));

        freemem(actualcount);
        getmem(actualcount,4+random(64));

        actualcount^:=integer(dword((dword(v) shl 13) xor antidebug1));

        v2:=dword(v) xor dword($deadf123);
        if dword(v2)<>dword(c2^) then
        begin

          ExitProcess(2);
          asm
            {$ifdef cpu64}
            mov rsp,0
            mov rbp,0
            {$else}
            mov esp,0
            mov ebp,0
            {$endif}
          end;
          exit;
        end;

        c^.dr6:=0;

        exit(EXCEPTION_CONTINUE_EXECUTION);
      end;

      if (ExceptionInfo^.ContextRecord^.Dr6 and 2=2) then
      begin

        c^.{$ifdef cpu64}Rax{$else}eax{$endif}:=qword(dword(c2^) xor antidebug2($deadf023));
        c^.dr6:=0;

        exit(EXCEPTION_CONTINUE_EXECUTION);
      end;

      if (ExceptionInfo^.ContextRecord^.Dr6 and 4=4) then
      begin

        {$ifdef cpu64}
        c^.rax:=$cececece;
        c^.rip:=pqword(c^.Rsp)^;
        c^.rsp:=c^.rsp+8;
        {$else}
        c^.eax:=$cececece;
        c^.eip:=pdword(c^.esp)^;
        c^.esp:=c^.esp+4;

        {$endif}
        c^.dr6:=0;
        exit(EXCEPTION_CONTINUE_EXECUTION);
      end;

      if (ExceptionInfo^.ContextRecord^.Dr6 and 8=8) then
      begin

        c^.{$ifdef cpu64}rip{$else}eip{$endif}:=ptruint(@antidebug3);
        c^.dr6:=0;
        exit(EXCEPTION_CONTINUE_EXECUTION);
      end;

    end;

    EXCEPTION_ACCESS_VIOLATION:
    begin

      for i:=0 to ExceptionInfo^.ExceptionRecord.NumberParameters do
      begin
        s:=s+' '+inttostr(i)+':'+inttohex(ExceptionInfo^.ExceptionRecord^.ExceptionInformation[i],1);
      end;

      if ExceptionInfo^.ExceptionRecord.ExceptionInformation[1]=$101 then
      begin

        {$ifdef cpu64}
        c^.rip:=c^.r8;
        {$else}
        c^.eip:=c^.ecx;
        {$endif}
        exit(EXCEPTION_CONTINUE_EXECUTION);
      end;
    end;
  end;

end;

function Control: integer; assembler;
label oka;
asm
  {$ifdef cpu64}

  mov rax,$101
  push r8
  lea r8,oka
  mov dword [rax],12
oka:
  pop r8
  nop
  {$else}
  mov eax,$101
  push ecx
  lea ecx,oka
  mov dword [eax],12
oka:
  pop ecx
  nop
  {$endif}
end;

procedure decrease_cheat_e_coin_count; stdcall;
begin
  asm
    {$ifdef cpu64}
    lea r8,[rip+_decrease_count]
    xor dword [r8],$deadbeef
    {$else}
    add [_decrease_count],2
    {$endif}
  end;

  control;
end;

function get_cheat_e_coin_count: integer; assembler; nostackframe;
asm
  {$ifdef cpu64}
  lea r8,[rip+_get_count]
  mov eax,[r8]
  {$else}
  lea eax,[_get_count]
  mov eax,[eax]
  {$endif}
  ret
end;

function check_coin_status: integer;
var
  c: integer;
  d: dword;
begin
  c:=get_cheat_e_coin_count;

  try
    control;
  except

    ExitProcess(1);
    asm
      {$ifdef cpu64}
      mov rsp,0
      mov rbp,0
      {$else}
      mov esp,0
      mov ebp,0
      {$endif}
    end;
  end;

  d:=integer((antidebug1 xor dword($cececece))+antidebug2($ce));

  if (c>20) or (d<>$1ce) then
  begin

    ExitProcess(1);
    asm
      {$ifdef cpu64}
      mov rsp,0
      mov rbp,0
      {$else}
      mov esp,0
      mov ebp,0
      {$endif}
    end;
  end;
  result:=c;
end;

procedure save_coins;
begin
  if mainthreadhandle<>0 then
    cereg.writeInteger('Used Coins',20-get_cheat_e_coin_count);
end;

procedure enable_cheat_e_coin_system;
var
  AddVectoredExceptionHandler: function (FirstHandler: Cardinal; VectoredHandler: PVECTORED_EXCEPTION_HANDLER): pointer; stdcall;
  k: HModule;

  th: THandle;

  v: integer;

  used: integer;

begin

  ShowMessage('New!!! Cheat-e-coins! Now you can buy Cheat-e-coins to be able to use '+strDebloatEngine+'. It''s just like a game!!! Yay!');

  k:=GetModuleHandle('kernel32.dll');
  AddVectoredExceptionHandler:=GetProcAddress(k,'AddVectoredExceptionHandler');

  AddVectoredExceptionHandler(1, PVECTORED_EXCEPTION_HANDLER(cec_exception_handler));

  mainthreadhandle:=OpenThread(THREAD_SET_CONTEXT or THREAD_GET_CONTEXT,false, GetCurrentThreadId);

  getmem(contextmem,sizeof(TCONTEXT)+4096);
  zeromemory(contextmem,sizeof(TCONTEXT)+4096);

  context:=Align(contextmem,16);

  getmem(actualcount, 4+random(64));
  actualcount^:=integer(dword((20 shl 13) xor $cececece));

  getmem(c2,4+random(64));
  c2^:=integer(dword(20 xor $deadf123));

  used:=cereg.readInteger('Used Coins',0);

  setup_context;

  while used>0 do
  begin
    decrease_cheat_e_coin_count;
    dec(used);
  end;

  frm_micro_transactions:=tfrm_micro_transactions.Create(application);
  frm_micro_transactions.show;
end;

finalization
  save_coins;
{$ENDIF}

end.
