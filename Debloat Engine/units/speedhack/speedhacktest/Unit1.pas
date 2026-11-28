unit Unit1;

{$MODE Delphi}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}
  {$ifdef darwin}
  DateUtils,
  {$endif}
  LCLIntf, Classes, Messages, SysUtils, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, dynlibs;

type
  t_speedhack_test = class(tthread)
  private
    laste: Exception;
    procedure died;
  public
    procedure Execute; override;
  end;

  TForm1 = class(TForm)
    Button1: TButton;
    Label10: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label13: TLabel;
    Label14: TLabel;
    lblbeats: TLabel;
    lbl_fail1: TLabel;
    lbl_fail2: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    lbl_fail: TLabel;
    Timer1: TTimer;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    procedure Button1Click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
  public
  end;

type
  t_time_get_time = function: DWORD; stdcall;

var
  Form1: TForm1;
  timeGetTime: t_time_get_time;

  fail, fail1, fail2: boolean;

  threadheartbeat: integer;

implementation

procedure t_speedhack_test.died;
begin
  ShowMessage('testthread died:' + laste.message);
end;

procedure t_speedhack_test.Execute;
var
  oldtick, newtick: dword;
  oldperf, newperf: int64;
begin

  try
    oldtick := gettickcount;
    {$ifdef windows}
    QueryPerformanceCounter(oldperf);
    {$endif}

    while (not terminated) do
    begin
      Inc(threadheartbeat);
      newtick := gettickcount;

      {$ifdef windows}
      QueryPerformanceCounter(newperf);
      if newperf<oldperf then
      begin
        fail:=true;
        fail1:=true;
      end;
      {$endif}

      if newtick < oldtick then
      begin
        fail := True;
        fail2 := True;
      end;

      oldperf := newperf;
      oldtick := newtick;
    end;

  except
    on e: Exception do
    begin
      laste := e;
      synchronize(died);
    end;
  end;
end;

function getrdtsctime: qword;
var
  a, b: qword;
begin
  a := 0;
  b := 0;
  {$ifdef cpu64}
  asm
    push rdx
    rdtsc
    shl rdx,32
    or rax,rdx
    mov a,rax
    rdtsc
    shl rdx,32
    or rax,rdx
    mov b,rax
    pop rdx
  end;
  {$else}
  asm
    PUSH EDX
    RDTSC
    LEA EDI,a
    MOV dword a+4,EDX
    MOV dword a,EAX
    RDTSC
    MOV dword b+4,EDX
    MOV dword b,EAX
    POP EDX
  end;
  {$endif}

  Result := b - a;
end;

function getrdtscptime: qword;
var
  a, b: qword;
begin
  a := 0;
  b := 0;
  {$ifdef cpu64}
  asm
    push rcx
    push rdx
    db $0f
    db $01
    db $f9
    shl rdx,32
    or rax,rdx
    mov a,rax
    db $0f
    db $01
    db $f9
    shl rdx,32
    or rax,rdx
    mov b,rax

    pop rdx
    pop rcx
  end;
  {$else}
  asm
    PUSH ECX
    PUSH EDX
    DB $0f
    DB $01
    DB $f9
    MOV dword a+4,EDX
    MOV dword a,EAX
    DB $0f
    DB $01
    DB $f9
    MOV dword b+4,EDX
    MOV dword b,EAX

    POP EDX
    POP ECX
  end;
  {$endif}
  Result := b - a;
end;

function getcpuidtime(v: integer): qword;
var
  a, b: qword;
begin
  a := 0;
  b := 0;
  {$ifdef cpu64}
  asm
    push rax
    push rbx
    push rcx
    push rdx
    rdtsc
    shl rdx,32
    or rax,rdx
    mov a,rax
    mov rax,v
    cpuid
    rdtsc
    shl rdx,32
    or rax,rdx
    mov b,rax
    pop rdx
    pop rcx
    pop rbx
    pop rax
  end;
  {$else}
  asm
    PUSH EAX
    PUSH EBX
    PUSH ECX
    PUSH EDX
    RDTSC
    MOV dword a+4,EDX
    MOV dword a,EAX

    MOV EAX,v
    CPUID

    RDTSC
    MOV dword b+4,EDX
    MOV dword b,EAX

    POP EDX
    POP ECX
    POP EBX
    POP EAX
  end;
  {$endif}
  Result := b - a;
end;

procedure TForm1.Timer1Timer(Sender: TObject);
var
  freq: int64;

  newtick: dword;
  newperf: int64;
  q: qword;
begin
  lblbeats.Caption := threadheartbeat.ToString;
  newtick := gettickcount;
  label1.Caption := IntToStr(gettickcount div 1000);
  if assigned(timegettime) then
    label2.Caption := IntToStr(timegettime div 1000);

  {$ifdef windows}
  QueryPerformanceCounter(newperf);
  QueryPerformanceFrequency(freq);

  label6.caption:=inttohex(newperf,1);
  label5.caption:=inttostr(freq);
  label3.Caption:=inttostr(newperf)+' = '+inttostr(newperf div freq);
  {$endif}

  label4.Caption := IntToStr(gettickcount64 div 1000);

  if fail then
  begin
    lbl_fail.Visible := True;
    if fail1 then
      lbl_fail1.Visible := True;

    if fail2 then
      lbl_fail2.Visible := True;
  end;

  label8.Caption := 'rdtsc diff=' + IntToStr(getrdtsctime);
  label7.Caption := 'getrdtscp diff=' + IntToStr(getrdtscptime);
  label9.Caption := 'cpuid 0 diff=' + IntToStr(getcpuidtime(0));
  label10.Caption := 'cpuid 1 diff=' + IntToStr(getcpuidtime(1));
  label11.Caption := 'cpuid 2 diff=' + IntToStr(getcpuidtime(2));
  label12.Caption := 'cpuid 3 diff=' + IntToStr(getcpuidtime(3));

  {$ifdef cpu64}
  asm
    push rdx
    rdtsc
    shl rdx,32
    or rax,rdx
    mov q,rax
    pop rdx
  end;
  {$else}
  asm
    PUSH EDX
    RDTSC
    MOV dword q+4,EDX
    MOV dword q,EAX
    POP EDX
  end;
  {$endif}

  label13.Caption := IntToStr(q);

  QueryPerformanceCounter(newperf);
  label14.Caption := IntToStr(newperf);

end;

procedure TForm1.Button1Click(Sender: TObject);
var
  x: TLibHandle;
begin
  x := loadlibrary('libspeedhack.dylib');
  ShowMessage(inttohex(x, 8));
end;

procedure TForm1.FormCreate(Sender: TObject);
var
  xx: HModule;
  i: integer;
begin
  {$ifdef windows}
  xx:=loadlibrary('winmm.dll');
  timeGetTime:=GetProcAddress(xx,'timeGetTime');
  {$endif}

  for i := 0 to 2 do
    t_speedhack_test.Create(False);

end;

initialization
  {$i Unit1.lrs}

end.
