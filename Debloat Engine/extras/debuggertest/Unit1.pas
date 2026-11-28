unit Unit1;

{$MODE Delphi}

interface

uses
  jwawindows, Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, syncobjs, imagehlp;

type
  t_change_health_like_a_mofo = class(tthread)
  public
    procedure Execute; override;
  end;

  t_change_health_thread = class(tthread)
  public
    healthaddress: PDWORD;
    changehealthevent: TEvent;
    procedure updatehealth;
    procedure Execute; override;
    constructor Create(suspended: boolean);
    destructor Destroy; override;
  end;

type

  TForm1 = class(TForm)
    Button1: TButton;
    Button10: TButton;
    Button11: TButton;
    Button12: TButton;
    Button13: TButton;
    Button14: TButton;
    Button15: TButton;
    Button16: TButton;
    Button17: TButton;
    Button2: TButton;
    Edit1: TEdit;
    edt_timeout: TEdit;
    Label1: TLabel;
    Button3: TButton;
    Label10: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label2: TLabel;
    Button4: TButton;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Button5: TButton;
    Button6: TButton;
    Label9: TLabel;
    Button7: TButton;
    Button8: TButton;
    Button9: TButton;
    Memo1: TMemo;
    Timer1: TTimer;
    Timer2: TTimer;
    Timer3: TTimer;
    procedure button10_click(Sender: TObject);
    procedure button11_click(Sender: TObject);
    procedure button12_click(Sender: TObject);
    procedure Button13Click(Sender: TObject);
    procedure button14_click(Sender: TObject);
    procedure button15_click(Sender: TObject);
    procedure button16_click(Sender: TObject);
    procedure button17_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure Button5Click(Sender: TObject);
    procedure Button6Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure button7_click(Sender: TObject);
    procedure button8_click(Sender: TObject);
    procedure button9_click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure timer2_timer(Sender: TObject);
    procedure timer3_timer(Sender: TObject);
  private
    original_integrity_value: dword;
    h: dword;
    cht: t_change_health_thread;

    procedure detectdbgmsg1;
    procedure detectdbgmsg2;
  public
    procedure ecx(Sender: TObject; E: Exception);
  end;

var
  Form1: TForm1;

  health: dword;

type
  LPMODULEINFO = ^MODULEINFO;
  {$EXTERNALSYM LPMODULEINFO}
  _MODULEINFO = record
    lpBaseOfDll: LPVOID;
    SizeOfImage: DWORD;
    EntryPoint: LPVOID;
  end;
  {$EXTERNALSYM _MODULEINFO}
  MODULEINFO = _MODULEINFO;
  {$EXTERNALSYM MODULEINFO}
  TModuleInfo = MODULEINFO;
  PModuleInfo = LPMODULEINFO;

function GetModuleInformation(hProcess: HANDLE; hModule: HMODULE;
  var lpmodinfo: MODULEINFO; cb: DWORD): BOOL; stdcall; external 'Psapi.dll';

implementation

{$R *.lfm}

procedure t_change_health_like_a_mofo.Execute;
var
  a, b: integer;
begin
  while not terminated do
  begin
    a := health;
    b := a + random(65536);
    health := b;
  end;
end;

procedure exc(E: Exception);
var
  I: integer;
  Frames: PPointerArray;
  Report: string;
begin
  Report := 'Program exception! ' + LineEnding + 'Stacktrace:' + LineEnding + LineEnding;
  if E <> nil then begin
    Report := Report + 'Exception class: ' + E.ClassName + LineEnding +
      'Message: ' + E.Message + LineEnding;
  end;
  Report := Report + BackTraceStrFunc(ExceptAddr);
  Frames := PPointerArray(ExceptFrames);
  for I := 0 to ExceptFrameCount - 1 do
    Report := Report + LineEnding + BackTraceStrFunc(Frames[I]);

  ShowMessage(Report);

end;

function generate_integrity_value: dword;
var
  size: dword;
  mi: MODULEINFO;
  i: integer;
  p: pbytearray;

  img: PIMAGENTHEADERS;
  ish: PImageSectionHeader;
  lastvalue: byte;
begin
  Result := 0;

  if GetModuleInformation(GetCurrentProcess, GetModuleHandle(0), mi, sizeof(mi)) then
  begin
    p := mi.lpBaseOfDll;

    img := ImageNtHeader(p);

    p := pointer(dword(p) + img.OptionalHeader.BaseOfCode);

    lastvalue := $ce;
    for i := 0 to img.OptionalHeader.SizeOfCode - 1 do
    begin
      Result := Result + (p[i] xor lastvalue);
      lastvalue := p[i];
    end;
  end;

  if Result = 0 then
  begin
    ShowMessage('Integrity calculation failed:' + IntToStr(getlasterror));

  end;

end;

destructor t_change_health_thread.Destroy;
begin
  terminate;
  changehealthevent.SetEvent;
  waitfor;
  inherited Destroy;
end;

constructor t_change_health_thread.Create(suspended: boolean);
begin
  changehealthevent := TEvent.Create(nil, False, False, '');
  inherited Create(suspended);
end;

procedure t_change_health_thread.Execute;
begin
  while not terminated do
  begin
    if (changehealthevent.waitfor(10000) = wrSignaled) and not terminated then
    begin
      health := random(1000);
      synchronize(updatehealth);
    end;
  end;
end;

procedure t_change_health_thread.updatehealth;
begin
  Form1.label1.Caption := format('%p : %d', [@health, health]);
end;

procedure x; stdcall;
{$ifdef cpu32}
var a: dword;
{$else}
var
  a: qword;
{$endif}
label
  weee;
begin
  a := 0;

  {$ifdef cpu64}
  asm
    push r14
    mov r14,$1234

    nop
    nop
    cmp r14,$1234
    jne weee
    nop
    nop
    nop
    nop
    nop
    nop
    mov r14,$9999
    nop
    nop
weee:
    nop
    nop
    mov a,r14
    nop
    nop
    nop
    pop r14
  end;

  showmessage('executed and still alive. r14='+inttohex(a,8));
  {$else}
  asm
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    PUSH EAX
    MOV EAX,$12345678
    MOV a,EAX
    POP EAX
    NOP
    NOP
    NOP
    NOP
    NOP
  end;

  ShowMessage('executed and still alive. eax=' + inttohex(a, 8));
  {$endif}
end;

procedure TForm1.Button1Click(Sender: TObject);
var
  _dr7: dword;
  _dr0: ptrUint;
  c: _CONTEXT;
  p: thandle;
  d: boolean;
  x, y, z: dword;
label
  xxx;
label
  something;
begin
  {$ifdef cpu64}
  asm
    lea rax,something
    mov _dr0,rax
  end;

  _dr0:=_dr0+$100000000;
  {$else}
  asm
    LEA EAX,xxx
    MOV _dr0,EAX
  end;
  {$endif}

  _dr7 := $3;

  c.ContextFlags := CONTEXT_DEBUG_REGISTERS;
  d := GetThreadContext(GetCurrentThread, c);
  if not d then ShowMessage('big shit:' + IntToStr(getlasterror));

  c.ContextFlags := CONTEXT_DEBUG_REGISTERS;
  c.Dr0 := _dr0;
  c.DR7 := _dr7;

  d := SetThreadContext(GetCurrentThread, c);
  if not d then ShowMessage('shit');

  try
    asm
      NOP
      NOP
      NOP
      NOP
      NOP
      NOP

      MOV EAX,$123
      NOP
      NOP
      something:
      NOP

      XXX:
      NOP
      NOP
      NOP

      MOV z,EAX
      MOV x,EBP
      MOV y,ESP
    end;
    ShowMessage('BAAAAAD Normal exit. Looks like the interrupt was handled(Which under normal situations should not happen). EBP='
      + inttohex(x, 8) + ' ESP=' + inttohex(y, 8) + ' EAX=' + inttohex(z, 8));
    exit;
  except
    on e: Exception do
    begin

      ShowMessage('breakpoint caused exception. As expected. Message:' + e.message +
        ' ' + inttohex(ptruint(ExceptionObject.Addr), 8));

    end;
  end;
end;

var
  debugtest: boolean;

procedure bla;
begin
  ShowMessage('bla');
end;

function exhandler(ExceptionInfo: PEXCEPTION_POINTERS): LONG; stdcall;
begin
  {$ifdef cpu64}
  form1.memo1.lines.add(inttohex(ExceptionInfo.ContextRecord^.Rip,8)+' RFLAGS='+inttohex(ExceptionInfo.ContextRecord^.EFlags,4)+' DR6='+inttohex(ExceptionInfo.ContextRecord^.Dr6,8));
  {$else}
  form1.memo1.Lines.add(inttohex(ExceptionInfo.ContextRecord^.Eip, 8) + ' EFLAGS=' +
    inttohex(ExceptionInfo.ContextRecord^.EFlags, 4) + ' DR6=' + inttohex(
    ExceptionInfo.ContextRecord^.Dr6, 8));
  {$endif}

  if debugtest then
  begin

    if (ExceptionInfo.ContextRecord^.Dr6 and (1 shl 14)) > 0 then
    begin
      ExceptionInfo.ContextRecord^.EFlags := ExceptionInfo.ContextRecord^.EFlags or $100;
      ExceptionInfo.ContextRecord^.dr6 := $ffff0ff0;
    end;

    exit(EXCEPTION_CONTINUE_EXECUTION);
  end
  else
    exit(EXCEPTION_CONTINUE_SEARCH);
end;

procedure TForm1.button10_click(Sender: TObject);
var
  k: THandle;
  AddVectoredExceptionHandler: function(FirstHandler: cardinal;
    VectoredHandler: PVECTORED_EXCEPTION_HANDLER): pointer; stdcall;
begin
  ShowMessage('button 10 click');
  k := LoadLibrary('kernel32.dll');
  AddVectoredExceptionHandler := GetProcAddress(k, 'AddVectoredExceptionHandler');
  AddVectoredExceptionHandler(1, @exhandler);
end;

procedure TForm1.button11_click(Sender: TObject);
begin
  t_change_health_like_a_mofo.Create(False);
  t_change_health_like_a_mofo.Create(False);
  t_change_health_like_a_mofo.Create(False);
  timer1.Enabled := True;
end;

procedure TForm1.button12_click(Sender: TObject);
var
  c: t_change_health_thread;
  timeout: integer;
begin
  c := t_change_health_thread.Create(False);
  timeout := StrToInt(edt_timeout.Text);
  sleep(timeout);
  c.changehealthevent.setEvent;

  sleep(100);

  c.terminate;
  c.Free;
end;

procedure TForm1.Button13Click(Sender: TObject);
var
  x: pbyte;
begin
  x := nil;
  x^ := 12;
end;

procedure TForm1.button14_click(Sender: TObject);
begin
  debugtest := True;
  {$ifdef cpu64}
  asm
    pushfq
    pushfq
    pop rax

    or rax,$100

    push rax
    popfq

    nop
    cpuid
    nop
    nop
    mov ax,ss
    mov ss,ax
    cpuid
    nop
    nop
    nop
    rdtsc
    nop
    rdtscp
    nop
    rdtsc
    rdtsc
    rdtsc
    nop
    popfq
    nop
    nop
    nop

  end;
  {$endif}
  debugtest := False;
end;

procedure TForm1.button15_click(Sender: TObject);
var
  w: widestring;
  s: utf8string;
  test: array [0..3] of PtrUInt;
  ok1, ok2: boolean;
begin
  ok1 := False;
  ok2 := False;
  w := edit1.Text;
  s := edit1.Text;

  try
    test[0] := length(s);
    test[1] := ptruint(@s[1]);
    test[2] := 0;
    test[3] := 0;
    RaiseException(DBG_PRINTEXCEPTION_C, 0, 4, @test[0]);
    ShowMessage('debugger detected part 1');
  except
    ok1 := True;
  end;

  try
    test[0] := length(w);
    test[1] := ptruint(@w[1]);
    test[2] := 0;
    test[3] := 0;
    RaiseException($4001000A, 0, 4, @test[0]);
    ShowMessage('debugger detected part 2');
  except
    ok2 := True;
  end;

end;

procedure TForm1.button16_click(Sender: TObject);
begin
  ShowMessage('weee');
  {$ifdef cpu64}
  asm
    pushfq
    pop rax

    and rax, $FFFFFFFFFFFFF7FF

    push rax
    popfq
    db $ce
  end;
  {$else}
  asm
    PUSHFD
    POP EAX

    AND EAX, $FFFFF7FF

    push EAX
    POPFD
    DB $ce

  end;
  {$endif}
end;

var
  dbgtextw: widestring;
  dbgtexts: utf8string;

  dbmc: integer = 0;

procedure TForm1.detectdbgmsg1;
begin
  ShowMessage('debug message detect 1-' + dbmc.ToString);
end;

procedure TForm1.detectdbgmsg2;
begin
  ShowMessage('debug message detect 2');
end;

procedure dbgmsgflood(AData: Pointer);
var
  test: array [0..3] of PtrUInt;
begin
  while True do
  begin
    try
      test[0] := length(dbgtexts);
      test[1] := ptruint(@dbgtexts[1]);
      test[2] := 0;
      test[3] := 0;

      RaiseException(DBG_PRINTEXCEPTION_C, 0, 4, @test[0]);
      tthread.Synchronize(nil, form1.detectdbgmsg1);
      exit;
    except

    end;
    Inc(dbmc);

    try
      test[0] := length(dbgtexts);
      test[1] := ptruint(@dbgtexts[1]);
      test[2] := 0;
      test[3] := 0;

      RaiseException(DBG_PRINTEXCEPTION_C, 0, 4, @test[0]);
      tthread.Synchronize(nil, form1.detectdbgmsg1);
      exit;
    except
    end;
    Inc(dbmc);

    try
      test[0] := length(dbgtexts);
      test[1] := ptruint(@dbgtexts[1]);
      test[2] := 0;
      test[3] := 0;

      RaiseException(DBG_PRINTEXCEPTION_C, 0, 4, @test[0]);
      tthread.Synchronize(nil, form1.detectdbgmsg1);
      exit;
    except
    end;
    Inc(dbmc);

  end;
end;

procedure TForm1.button17_click(Sender: TObject);
begin
  dbgtextw := edit1.Text;
  dbgtexts := edit1.Text;
  TThread.ExecuteInThread(TThreadExecuteCallback(@dbgmsgflood));
end;

procedure TForm1.button2_click(Sender: TObject);
begin
  health := random(1000);
  label1.Caption := format('%p : %d', [@health, health]);
end;

procedure TForm1.ecx(Sender: TObject; E: Exception);
begin
  ShowMessage('unexpected error');
end;

procedure TForm1.FormCreate(Sender: TObject);
begin

  cht := t_change_health_thread.Create(False);

end;

procedure TForm1.Button3Click(Sender: TObject);
begin
  x;

end;

procedure TForm1.Button4Click(Sender: TObject);
var
  c: TContext;
begin
  c.ContextFlags := CONTEXT_DEBUG_REGISTERS;
  if GetThreadContext(GetCurrentThread, c) then
  begin
    label3.Caption := inttohex(c.Dr0, 8);
    label4.Caption := inttohex(c.Dr1, 8);
    label5.Caption := inttohex(c.Dr2, 8);
    label6.Caption := inttohex(c.Dr3, 8);
    label7.Caption := inttohex(c.Dr6, 8);
    label8.Caption := inttohex(c.Dr7, 8);
  end;
end;

procedure TForm1.Button5Click(Sender: TObject);
var
  old: dword;
begin
  if VirtualProtect(@x, 1, PAGE_READWRITE, old) then
    ShowMessage('yes');

  x;
end;

procedure TForm1.Button6Click(Sender: TObject);
begin
  asm
    INT 14
  end;

end;

procedure TForm1.FormClose(Sender: TObject; var Action: TCloseAction);
begin

end;

procedure TForm1.button7_click(Sender: TObject);
begin

  cht.changehealthevent.SetEvent;
end;

procedure TForm1.button8_click(Sender: TObject);
begin
  if generate_integrity_value <> original_integrity_value then
    ShowMessage('!!!INTEGRITY FAILED!!!')
  else
    ShowMessage('Everything is fine');

end;

type
  t_long_thread = class(tthread)
  private
    procedure Execute; override;
  end;

procedure t_long_thread.Execute;
begin
  FreeOnTerminate := True;
  while not terminated do
    sleep(1000);

end;

procedure TForm1.button9_click(Sender: TObject);
begin
  t_long_thread.Create(False);
end;

procedure TForm1.Timer1Timer(Sender: TObject);
begin
  label1.Caption := format('%p : %d', [@health, health]);
end;

var
  oldt: t_change_health_like_a_mofo;
  f: single;

procedure TForm1.timer2_timer(Sender: TObject);
begin

  if oldt <> nil then
    FreeAndNil(oldt);

  oldt := t_change_health_like_a_mofo.Create(False);

  timer2.Interval := 1 + random(2000);
end;

procedure TForm1.timer3_timer(Sender: TObject);
begin
  f := f + 0.1;
  label12.Caption := format('%p: %.2f', [@f, f]);
end;

end.
