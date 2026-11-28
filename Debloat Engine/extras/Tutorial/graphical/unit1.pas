unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  GamePanel, renderobject, glext, GL, glu, player, scoreboard, target, bullet, guitextobject,
  staticguiobject, gamebase, levelselect, gametutorial1, gametutorial2, gametutorial3;

type

  TForm1 = class(TForm)
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    p: t_game_panel;
    current_game: t_game_base;

    lasttick: qword;
    codebase: ptruint;
    codesize: ptruint;

    integrity_check_thread: TThread;
    procedure integrity_check_check;

    procedure startgame2(Sender: TObject);
    procedure startgame3(Sender: TObject);
    procedure finished_tutorial(Sender: TObject);
    procedure game_select(Sender: TObject);

    procedure render_game(Sender: TObject);
    procedure gametick(Sender: TObject);
    function key_handler(GamePanel: TObject; keventtype: integer; Key: word;
      Shift: TShiftState): boolean;
  public
  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

uses registry, md5, frmHelpUnit;

type
  t_integrity_check_thread = class(tthread)
  private
    codebase: ptruint;
    codesize: integer;
    integrity_check_value: dword;
    function check1: dword;
    function check2: dword;
    function check3: dword;
    procedure valid;
    procedure invalid;
  public

    heartbeat: qword;
    lastcheckwasvalid: boolean;
    procedure Execute; override;
    procedure docheck;
  end;

function peinfo_getcodesize(header: pointer; headersize: integer = 0): dword;
var
  ImageNTHeader: PImageNtHeaders;
begin
  Result := 0;

  if (headersize = 0) or (PImageDosHeader(header)^._lfanew <= headersize - sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader := PImageNtHeaders(ptrUint(header) + PImageDosHeader(header)^._lfanew);
    Result := ImageNTHeader^.OptionalHeader.SizeOfCode;
  end;
end;

function peinfo_getdatabase(header: pointer; headersize: integer = 0): ptrUint;
var
  ImageNTHeader: PImageNtHeaders;
begin
  Result := 0;
  if (headersize = 0) or (PImageDosHeader(header)^._lfanew <= headersize - sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader := PImageNtHeaders(ptrUint(header) + PImageDosHeader(header)^._lfanew);
    {$ifndef cpu64}
    Result := ImageNTHeader^.OptionalHeader.BaseOfData;
    {$endif}
  end;
end;

function peinfo_getcodebase(header: pointer; headersize: integer = 0): ptrUint;
var
  ImageNTHeader: PImageNtHeaders;
begin
  Result := 0;
  if (headersize = 0) or (PImageDosHeader(header)^._lfanew <= headersize - sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader := PImageNtHeaders(ptrUint(header) + PImageDosHeader(header)^._lfanew);
    Result := ImageNTHeader^.OptionalHeader.BaseOfCode;
  end;
end;

function peinfo_get_entry_point(header: pointer; headersize: integer = 0): ptrUint;
var
  ImageNTHeader: PImageNtHeaders;
begin
  Result := 0;
  if (headersize = 0) or (PImageDosHeader(header)^._lfanew <= headersize - sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader := PImageNtHeaders(ptrUint(header) + PImageDosHeader(header)^._lfanew);
    Result := ImageNTHeader^.OptionalHeader.AddressOfEntryPoint;
  end;

end;

function peinfo_getheadersize(header: pointer): dword;
var
  ImageNTHeader: PImageNtHeaders;
begin
  Result := 0;
  if PImageDosHeader(header)^.e_magic <> IMAGE_DOS_SIGNATURE then exit;

  ImageNTHeader := PImageNtHeaders(ptrUint(header) + PImageDosHeader(header)^._lfanew);
  if ptrUint(ImageNTHeader) - ptrUint(header) > $1000 then exit;
  if ImageNTHeader^.Signature <> IMAGE_NT_SIGNATURE then exit;

  Result := ImageNTHeader^.OptionalHeader.SizeOfHeaders;
end;

function peinfo_getimagesize(header: pointer): dword;
var
  ImageNTHeader: PImageNtHeaders;
begin
  ImageNTHeader := PImageNtHeaders(ptrUint(header) + PImageDosHeader(header)^._lfanew);
  Result := ImageNTHeader^.OptionalHeader.SizeOfImage;
end;

function t_integrity_check_thread.check1: dword;
var
  mem: pword;
  r: dword;
  i: integer;
begin
  mem := pword(codebase);
  r := $deadbeef;
  for i := 0 to (codesize div 2) - 1 do
  begin
    r := r xor mem[i];
    Inc(r, 12);
  end;

  Result := r;
end;

function t_integrity_check_thread.check2: dword;
var
  mem: pword;
  r: dword;
  i: integer;
begin
  mem := pword(codebase);
  r := $feeddead;
  for i := 0 to (codesize div 2) - 1 do
  begin
    r := r + mem[i];
  end;

  Result := r;
end;

function t_integrity_check_thread.check3: dword;
var
  mem: pword;
  r: dword;
  i: integer;
begin
  mem := pword(codebase);
  r := $cececece;
  for i := 0 to (codesize div 2) - 1 do
  begin
    r := r xor mem[i];
    Dec(r, 77);
  end;

  Result := r;
end;

procedure t_integrity_check_thread.valid;
var
  i: integer;
  s: string;
begin
  s := form1.Caption;
  i := Pos(' (Integrity check error)', s);
  if i > 0 then
  begin
    form1.Caption := copy(form1.Caption, 1, i);
  end;
end;

procedure t_integrity_check_thread.invalid;
var
  s: string;
begin
  s := form1.Caption;
  if Pos(' (Integrity check error)', s) = 0 then
    form1.Caption := form1.Caption + ' (Integrity check error)';
end;

procedure t_integrity_check_thread.docheck;
var
  c1, c2, c3: dword;
  cf: dword;
begin
  c1 := check1;
  c2 := check2;
  c3 := check3;

  cf := (c1 xor c2) + c3;
  if cf = 0 then Inc(cf);

  if integrity_check_value = 0 then
    integrity_check_value := cf
  else
  begin
    lastcheckwasvalid := cf = integrity_check_value;
    if lastcheckwasvalid then
      synchronize(@Valid)
    else
      synchronize(@Invalid);
  end;
end;

procedure t_integrity_check_thread.Execute;
var

  m: pointer;
begin
  m := pointer(GetModuleHandle(nil));

  codebase := ptruint(m) + peinfo_getcodebase(m);
  codesize := peinfo_getcodesize(m);

  while not terminated do
  begin
    heartbeat := GetTickCount64;
    docheck;

    sleep(100);
  end;
end;

procedure TForm1.gametick(Sender: TObject);
var
  currenttime: qword;
  diff: qword;
begin
  currenttime := GetTickCount64;
  diff := currenttime - lasttick;
  lasttick := currenttime;

  if current_game <> nil then
    current_game.gametick(currenttime, diff);
end;

procedure TForm1.render_game(Sender: TObject);
begin
  if current_game <> nil then
    current_game.render;
end;

function TForm1.key_handler(GamePanel: TObject; keventtype: integer; Key: word;
  Shift: TShiftState): boolean;
begin
  if current_game <> nil then
    exit(current_game.key_handler(GamePanel, keventtype, key, shift))
  else
    Result := False;
end;

procedure TForm1.integrity_check_check;
var
  itt: t_integrity_check_thread;
  hb: qword;
  startwait: qword;
begin
  itt := t_integrity_check_thread(integrity_check_thread);
  itt.docheck;

  hb := itt.heartbeat;
  if ((gettickcount64 - hb) > 1000) then
  begin
    startwait := gettickcount64;
    while (gettickcount64 - startwait) < 5000 do
    begin
      if itt.heartbeat > hb then exit;
      CheckSynchronize(100);
    end;

    itt.Terminate;
    itt.WaitFor;
    itt.lastcheckwasvalid := False;
    form1.Caption := form1.Caption + ' (total integrity check failure)';
  end;

end;

procedure TForm1.finished_tutorial(Sender: TObject);
var
  s, s2: string;
  mem: pword;
  r: dword;
  i: integer;
begin
  if usedcheats then
  begin
    s := 'winned';
    s2 := '. yay';
  end
  else
  begin
    s := 'beaten';

    integrity_check_check;

    if t_integrity_check_thread(integrity_check_thread).lastcheckwasvalid then
      s2 := #13#10', and you have beaten the integrity check!'#13#10#13#10'Really well done!'
    else
      s2 := '. Well done';
  end;

  ShowMessage(format('You have %s all 3 ''games'' %s!', [s, s2]));
  ExitProcess(0);
end;

procedure TForm1.startgame3(Sender: TObject);
begin
  integrity_check_check;

  if current_game <> nil then
    FreeAndNil(current_game);

  Caption := 'Step 3';
  current_game := t_game3.Create(p);
  current_game.on_win := @finished_tutorial;

  frmHelp.Attach(self, 'G3');
end;

procedure TForm1.startgame2(Sender: TObject);
begin
  integrity_check_check;

  if current_game <> nil then
    FreeAndNil(current_game);

  Caption := 'Step 2';
  current_game := t_game2.Create(p);
  current_game.on_win := @startgame3;
  frmHelp.Attach(self, 'G2');
end;

procedure TForm1.game_select(Sender: TObject);
var
  gs: t_level_select;
begin
  integrity_check_check;

  gs := t_level_select(current_game);
  case gs.level of
    1:
    begin
      if current_game <> nil then
        FreeAndNil(current_game);

      Caption := 'Step 1';
      current_game := t_game1.Create(p);
      current_game.on_win := @startGame2;
    end;
    2: startgame2(Sender);
    3: startgame3(Sender);
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  integrity_check_thread := t_integrity_check_thread.Create(False);
end;

procedure TForm1.FormShow(Sender: TObject);
var
  reg: Tregistry;
begin
  p := t_game_panel.Create(Self);
  p.OnGameRender := @render_game;
  p.OnGameTick := @gametick;
  p.Align := alClient;
  p.parent := self;

  reg := tregistry.Create;
  if reg.OpenKey('\Software\Debloat Engine\GTutorial', False) then
  begin

    begin

      Caption := 'Select Level';
      current_game := t_level_select.Create(p);
      current_game.on_win := @game_select;
    end;
  end;

  if current_game = nil then
  begin
    integrity_check_check;

    current_game := t_game1.Create(p);
    current_game.on_win := @startGame2;
    frmHelp.Attach(self, 'G1');
  end;

  p.add_key_event_handler(@key_handler);
  lasttick := GetTickCount64;
end;

end.
