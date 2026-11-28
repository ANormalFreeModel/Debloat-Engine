unit mikmod;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef darwin}
  mactypes, dynlibs, macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}Classes, SysUtils, syncobjs;

type
  PSAMPLE = pointer;
  PMODULE = pointer;
  PREADER = ^MREADER;

  MREADER_SEEK = function(self:PREADER; offset:longint; whence:integer):longint;cdecl;
  MREADER_TELL = function(self:PREADER):longint;cdecl;
  MREADER_READ = function(self:PREADER; dest: pointer; l: size_t): BOOL; cdecl;
  MREADER_GET = function(self:PREADER):integer; cdecl;
  MREADER_EOF = function(self:PREADER):BOOL; cdecl;

  MREADER = record
    Seek: MREADER_SEEK;
    Tell: MREADER_TELL;
    read: MREADER_READ;
    Get:  MREADER_GET;
    EOF:  MREADER_EOF;
    memory: PBYTE;
    size: integer;
    position: integer;
  end;

  t_mik_mod_sfx = class
  private
    s: PSAMPLE;
  public
    procedure play;
    constructor create(sample: PSAMPLE);
    destructor destroy; override;
  end;

function load_mik_mod: boolean;

const
  DMODE_16BITS = $0001;
  DMODE_STEREO = $0002;
  DMODE_SOFT_SNDFX = $0004;
  DMODE_SOFT_MUSIC = $0008;
  DMODE_HQMIXER = $0010;

  DMODE_SURROUND = $0100;
  DMODE_INTERP = $0200;
  DMODE_REVERSE = $0400;

  SFX_CRITICAL = 1;

  SF_16BITS = $0001;
  SF_STEREO = $0002;
  SF_SIGNED = $0004;
  SF_BIG_ENDIAN = $0008;
  SF_DELTA = $0010;
  SF_ITPACKED = $0020;

  SF_FORMATMASK = $003F;

  SF_LOOP = $0100;
  SF_BIDI = $0200;
  SF_REVERSE = $0400;
  SF_SUSTAIN = $0800;

  SF_PLAYBACKMASK = $0C00;

  SF_OWNPAN = $1000;
  SF_UST_LOOP = $2000;

  SF_EXTRAPLAYBACKMASK = $3000;

  PAN_LEFT = 0;
  PAN_HALFLEFT = 64;
  PAN_CENTER = 128;
  PAN_HALFRIGHT = 192;
  PAN_RIGHT = 255;
  PAN_SURROUND = 512;

var
  mik_mod_register_all_drivers: procedure; cdecl;
  mik_mod_info_driver: function: pchar; cdecl;
  mik_mod_register_driver: procedure (mdriver: pointer); cdecl;
  mik_mod_driver_from_alias: function (al: pchar): integer; cdecl;
  mik_mod_init: function (cmdline: pchar): integer; cdecl;
  mik_mod_exit: procedure; cdecl;
  mik_mod_reset: function(cmdlime: pchar): integer; cdecl;
  mik_mod_set_num_voices: function(music, sfx: integer): integer; cdecl;
  mik_mod_active: function:BOOL; cdecl;
  mik_mod_enable_output: function:integer; cdecl;
  mik_mod_disable_output: procedure; cdecl;
  mik_mod_update: procedure; cdecl;
  mik_mod_init_threads: function: BOOL; cdecl;
  mik_mod_lock: procedure; cdecl;
  mik_mod_unlock: procedure; cdecl;

  mik_mod_register_all_loaders: procedure; cdecl;

  Player_Load: function(filename: pchar; maxchan: integer; curious: BOOL): PMODULE; cdecl;
  player_load_fp: function(fp: pointer; maxchan: integer; curious: BOOL): PMODULE; cdecl;
  player_load_generic: function(reader: PREADER; maxchan: integer; curious: BOOL): PMODULE; cdecl;
  player_load_title: function(filename: pchar): pchar; cdecl;
  player_load_title_fp: function(fp: pointer): pchar; cdecl;
  Player_Free: procedure(module: PMODULE); cdecl;
  Player_Start: procedure(module: PMODULE); cdecl;
  player_get_loop: function(module: PMODULE):BOOL; cdecl;
  player_get_wrap: function(module: PMODULE):BOOL; cdecl;
  player_set_loop: procedure(module: PMODULE; state: BOOL); cdecl;
  player_set_wrap: procedure(module: PMODULE; state: BOOL); cdecl;

  Player_Active: function:BOOL; cdecl;
  Player_Stop: procedure; cdecl;
  player_toggle_pause: procedure; cdecl;
  Player_Paused: function:BOOL; cdecl;
  player_next_position: procedure; cdecl;
  player_prev_position: procedure; cdecl;
  player_set_position: procedure(pos: Word); cdecl;
  Player_Muted: function(chan: BYTE):BOOL; cdecl;
  player_set_volume: procedure(volume: LongInt); cdecl;
  player_get_module: function:PMODULE; cdecl;
  player_set_speed: procedure(speed: WORD); cdecl;
  player_set_tempo: procedure(tempo: WORD); cdecl;

  Sample_Load: function(filename: pchar): PSAMPLE; cdecl;
  sample_load_fp: function(fp: pointer): PSAMPLE; cdecl;
  sample_load_generic: function(reader: PREADER): PSAMPLE; cdecl;

  Sample_Play: function(s: PSAMPLE; start: ULONG; flags: Word): SmallInt; cdecl;
  Sample_Free: procedure(s: PSAMPLE); cdecl;

  Voice_Stopped: function(v: SmallInt): BOOL; cdecl;

  md_volume: PBYTE;
  md_musicvolume: PBYTE;
  md_sndfxvolume: PBYTE;
  md_reverb: PBYTE;
  md_pansep: PBYTE;

  md_device: PWORD;
  md_mixfreq: PWORD;
  md_mode: PWORD;

  mik_mod_errno: PINTEGER;

  function generate_mreader(memory: pointer; size: integer): MREADER;

  procedure mik_mod_play(filename: string; loop: boolean = false);
  procedure mik_mod_play_memory(memory: pointer; size: integer);
  procedure mik_mod_play_stream(s: TStream; loop: boolean = false);

  function mik_mod_create_sfx(filename: string): t_mik_mod_sfx;

  procedure mik_mod_pause;
  procedure mik_mod_unpause;
  procedure mik_mod_stop;

implementation

uses math;

resourcestring
  rs_failure_to_initialize_mik_mod = 'Failure to initialize MikMod';

const
  MIKMODCMD_PLAYFILE = 0;
  MIKMODCMD_PLAYMEMORY = 1;
  MIKMODCMD_PAUSE = 2;
  MIKMODCMD_UNPAUSE = 3;
  MIKMODCMD_STOP = 4;

type
  t_mik_mod_thread = class(TThread)
  private
    command: integer;
    filename: string;
    memory: pointer;
    memorysize: integer;
    command_ready: TEvent;
    commandcs: TCriticalSection;

    doloop: boolean;

    memstream: TMemoryStream;
    ready: TEvent;
  public
    procedure wait_till_ready;
    procedure play(f: string; loop: boolean = false);
    procedure play_memory(m: pointer; size: integer; loop: boolean = false);
    procedure play_stream(s: TStream; loop: boolean = false);
    procedure pause;
    procedure unpause;
    procedure stop;
    procedure execute; override;
    constructor create(launch_suspended: boolean);
    destructor destroy; override;
  end;

var
  libmikmod: HModule;
  mikmodthread: t_mik_mod_thread;

procedure t_mik_mod_thread.play(f: string; loop: boolean = false);
begin
  commandcs.enter;
  self.filename := f;
  doloop := loop;
  command := MIKMODCMD_PLAYFILE;
  command_ready.SetEvent;
  commandcs.leave;
end;

procedure t_mik_mod_thread.play_memory(m: pointer; size: integer; loop: boolean = false);
begin
  commandcs.enter;
  memory := m;
  memorysize := size;
  doloop := loop;
  command := MIKMODCMD_PLAYMEMORY;
  command_ready.SetEvent;
  commandcs.leave;
end;

procedure t_mik_mod_thread.play_stream(s: TStream; loop: boolean = false);
begin
  if memstream <> nil then
    freeandnil(memstream);

  s.position := 0;
  memstream := TMemoryStream.create;
  memstream.LoadFromStream(s);

  play_memory(memstream.Memory, memstream.Size, loop);
end;

procedure t_mik_mod_thread.pause;
begin
  commandcs.enter;
  command := MIKMODCMD_PAUSE;
  command_ready.SetEvent;
  commandcs.leave;
end;

procedure t_mik_mod_thread.unpause;
begin
  commandcs.enter;
  command := MIKMODCMD_UNPAUSE;
  command_ready.SetEvent;
  commandcs.leave;
end;

procedure t_mik_mod_thread.stop;
begin
  commandcs.enter;
  command := MIKMODCMD_STOP;
  command_ready.SetEvent;
  commandcs.leave;
end;

procedure t_mik_mod_thread.wait_till_ready;
begin
  ready.WaitFor(infinite);
end;

procedure t_mik_mod_thread.execute;
var m: PMODULE;
  mr: MREADER;

  w, l: BOOL;
begin
  Priority := tpTimeCritical;
  m := nil;
  if load_mik_mod then
  begin
    mik_mod_register_all_drivers;
    mik_mod_register_all_loaders;
    md_mode^ := md_mode^ or DMODE_HQMIXER or DMODE_SOFT_SNDFX;

    if mik_mod_init('') <> 0 then
      raise exception.create(rs_failure_to_initialize_mik_mod);

    mik_mod_set_num_voices(-1, 16);
    mik_mod_enable_output();

    ready.SetEvent;

    try
      while not terminated do
      begin

        if command_ready.WaitFor(ifthen(Player_Active(), 10, 10)) = wrSignaled then
        begin
          commandcs.enter;
          case command of
            -1:;

            MIKMODCMD_PLAYFILE, MIKMODCMD_PLAYMEMORY:
            begin
              if Player_Active() then
              begin
                Player_Stop();
                mik_mod_update();
              end;

              if m <> nil then
                Player_Free(m);

              if command = MIKMODCMD_PLAYMEMORY then
              begin
                mr := generate_mreader(memory, memorysize);
                m := player_load_generic(@mr, 64, FALSE);
              end
              else
                m := Player_Load(pchar(filename), 64, FALSE);

              if m <> nil then
              begin
                player_set_wrap(m, doloop);

                Player_Start(m);
              end;
            end;

            MIKMODCMD_PAUSE:
            begin
              if not Player_Paused() then
                player_toggle_pause();
            end;

            MIKMODCMD_UNPAUSE:
            begin
              if Player_Paused() then
                player_toggle_pause();
            end;

            MIKMODCMD_STOP:
            begin
              if Player_Active() then
                Player_Stop();
            end;

          end;

          command := -1;
          commandcs.leave;
        end;

          mik_mod_update();
      end;
    finally
      mik_mod_exit();
    end;

  end;
end;

constructor t_mik_mod_thread.create(launch_suspended: Boolean);
begin
  ready := TEvent.Create(nil, false, false, '');
  commandcs := TCriticalSection.Create;
  command_ready := TEvent.Create(nil, false, false, '');
  inherited Create(launch_suspended);
end;

destructor t_mik_mod_thread.Destroy;
begin
  Terminate;
  if not Finished then
    WaitFor;

  if commandcs <> nil then
    commandcs.free;

  if command_ready <> nil then
    command_ready.free;

  if memstream <> nil then
    freeandnil(memstream);

  inherited destroy;
end;

procedure t_mik_mod_sfx.play;
var i: integer;
begin
  mik_mod_enable_output();
  if Sample_Play(s, 0, SFX_CRITICAL or SF_LOOP) = -1 then raise exception.create('fuck');
  mik_mod_update();
end;

constructor t_mik_mod_sfx.create(sample: PSAMPLE);
begin
  s := sample;
end;

destructor t_mik_mod_sfx.destroy;
begin
  Sample_Free(s);
  inherited destroy;
end;

function mik_mod_create_sfx(filename: string): t_mik_mod_sfx;
var s: PSAMPLE;
begin
  if mikmodthread = nil then
    mikmodthread := t_mik_mod_thread.create(false);

  mikmodthread.wait_till_ready;

  s := Sample_Load(pchar(filename));
  if s <> nil then
    result := t_mik_mod_sfx.create(s)
  else
    result := nil;
end;

function mik_mod_create_sfx(memory: pointer): t_mik_mod_sfx;
begin
  if mikmodthread = nil then
    mikmodthread := t_mik_mod_thread.create(false);

  result := nil;
end;

function mik_mod_create_sfx(s: TStream): t_mik_mod_sfx;
begin
  if mikmodthread = nil then
    mikmodthread := t_mik_mod_thread.create(false);

  result := nil;
end;

procedure mik_mod_play(filename: string; loop: boolean = false);
begin
  if mikmodthread = nil then
    mikmodthread := t_mik_mod_thread.create(false);

  mikmodthread.play(filename, loop);
end;

procedure mik_mod_play_memory(memory: pointer; size: integer);
begin
  if mikmodthread = nil then
    mikmodthread := t_mik_mod_thread.create(false);

  mikmodthread.play_memory(memory, size);
end;

procedure mik_mod_play_stream(s: TStream; loop: boolean = false);
begin
  if mikmodthread = nil then
    mikmodthread := t_mik_mod_thread.create(false);

  mikmodthread.play_stream(s, loop);
end;

procedure mik_mod_pause;
begin
  if mikmodthread = nil then exit;
  mikmodthread.pause;
end;

procedure mik_mod_unpause;
begin
  if mikmodthread = nil then exit;
  mikmodthread.unpause;
end;

procedure mik_mod_stop;
begin
  if mikmodthread = nil then exit;
  mikmodthread.stop;
end;

function mr_seek(self:PREADER; offset:longint; whence:integer):longint;cdecl;
const
  Seek_set = 0;
  Seek_Cur = 1;
  Seek_End = 2;
begin
  case whence of
    Seek_set: self^.position := offset;
    Seek_cur: inc(self^.position, offset);
    Seek_end: self^.position := self^.size-offset;
  end;

  result := 0;
end;

function mr_tell(self:PREADER):longint;cdecl;
begin
  result := self^.position;
end;

function mr_read(self:PREADER; dest: pointer; l: size_t): BOOL; cdecl;
begin
  if l>(self^.size-self^.position) then
    l := self^.size-self^.position;

  copymemory(dest, @self^.memory[self^.position], l);
  inc(self^.position, l);

  result := true;
end;

function mr_get(self:PREADER):integer; cdecl;
begin
  if self^.EOF(self) then
    result := -1
  else
  begin
    result := self^.memory[self^.position];
    inc(self^.position);
  end;
end;

function mr_eof(self:PREADER):BOOL; cdecl;
begin
  result := self^.position >= self^.size;
end;

function generate_mreader(memory: pointer; size: integer): MREADER;
var r: MREADER;
begin
  r.Seek := @mr_Seek;
  r.Tell := @mr_Tell;
  r.read := @mr_Read;
  r.Get := @mr_Get;
  r.EOF := @mr_EOF;
  r.memory := memory;
  r.size := size;
  r.position := 0;

  result := r;
end;

function load_mik_mod: boolean;
begin
  result := libmikmod <> 0;

  if not result then
  begin
    libmikmod := loadlibrary('libmikmod'+{$ifdef cpu32}'32'{$else}'64'{$endif}+{$ifdef windows}'.dll'{$endif}{$ifdef darwin}'.dynlib'{$endif});

    if libmikmod <> 0 then
    begin
      farproc(mik_mod_register_all_drivers) := GetProcAddress(libmikmod, 'MikMod_RegisterAllDrivers');
      farproc(mik_mod_register_all_loaders) := GetProcAddress(libmikmod, 'MikMod_RegisterAllLoaders');

      farproc(mik_mod_info_driver) := GetProcAddress(libmikmod, 'MikMod_InfoDriver');
      farproc(mik_mod_register_driver) := GetProcAddress(libmikmod, 'MikMod_RegisterDriver');
      farproc(mik_mod_register_all_drivers) := GetProcAddress(libmikmod, 'MikMod_RegisterAllDrivers');
      farproc(mik_mod_driver_from_alias) := GetProcAddress(libmikmod, 'MikMod_DriverFromAlias');
      farproc(mik_mod_init) := GetProcAddress(libmikmod, 'MikMod_Init');

      farproc(mik_mod_exit) := GetProcAddress(libmikmod, 'MikMod_Exit');
      farproc(mik_mod_reset) := GetProcAddress(libmikmod, 'MikMod_Reset');
      farproc(mik_mod_set_num_voices) := GetProcAddress(libmikmod, 'MikMod_SetNumVoices');
      farproc(mik_mod_active) := GetProcAddress(libmikmod, 'MikMod_Active');
      farproc(mik_mod_enable_output) := GetProcAddress(libmikmod, 'MikMod_EnableOutput');
      farproc(mik_mod_disable_output) := GetProcAddress(libmikmod, 'MikMod_DisableOutput');
      farproc(mik_mod_update) := GetProcAddress(libmikmod, 'MikMod_Update');
      farproc(mik_mod_init_threads) := GetProcAddress(libmikmod, 'MikMod_InitThreads');
      farproc(mik_mod_lock) := GetProcAddress(libmikmod, 'MikMod_Lock');
      farproc(mik_mod_unlock) := GetProcAddress(libmikmod, 'MikMod_Unlock');

      farproc(Player_Load) := GetProcAddress(libmikmod, 'Player_Load');
      farproc(player_load_fp) := GetProcAddress(libmikmod, 'Player_LoadFP');
      farproc(player_load_generic) := GetProcAddress(libmikmod, 'Player_LoadGeneric');
      farproc(player_load_title) := GetProcAddress(libmikmod, 'Player_LoadTitle');
      farproc(player_load_title_fp) := GetProcAddress(libmikmod, 'Player_LoadTitleFP');
      farproc(Player_Free) := GetProcAddress(libmikmod, 'Player_Free');
      farproc(Player_Start) := GetProcAddress(libmikmod, 'Player_Start');
      farproc(Player_Active) := GetProcAddress(libmikmod, 'Player_Active');
      farproc(Player_Stop) := GetProcAddress(libmikmod, 'Player_Stop');
      farproc(player_toggle_pause) := GetProcAddress(libmikmod, 'Player_TogglePause');
      farproc(Player_Paused) := GetProcAddress(libmikmod, 'Player_Paused');
      farproc(player_next_position) := GetProcAddress(libmikmod, 'Player_NextPosition');
      farproc(player_prev_position) := GetProcAddress(libmikmod, 'Player_PrevPosition');
      farproc(player_set_position) := GetProcAddress(libmikmod, 'Player_SetPosition');
      farproc(Player_Muted) := GetProcAddress(libmikmod, 'Player_Muted');
      farproc(player_set_volume) := GetProcAddress(libmikmod, 'Player_SetVolume');
      farproc(player_get_module) := GetProcAddress(libmikmod, 'Player_GetModule');
      farproc(player_set_speed) := GetProcAddress(libmikmod, 'Player_SetSpeed');
      farproc(player_set_tempo) := GetProcAddress(libmikmod, 'Player_SetTempo');

      farproc(player_get_loop) := GetProcAddress(libmikmod, 'Player_GetLoop');
      farproc(player_set_loop) := GetProcAddress(libmikmod, 'Player_SetLoop');
      farproc(player_get_wrap) := GetProcAddress(libmikmod, 'Player_GetWrap');
      farproc(player_set_wrap) := GetProcAddress(libmikmod, 'Player_SetWrap');

      farproc(Sample_Load) := GetProcAddress(libmikmod, 'Sample_Load');
      farproc(sample_load_fp) := GetProcAddress(libmikmod, 'Sample_LoadFP');
      farproc(sample_load_generic) := GetProcAddress(libmikmod, 'Sample_LoadGeneric');

      farproc(Sample_Play) := GetProcAddress(libmikmod, 'Sample_Play');
      farproc(Sample_Free) := GetProcAddress(libmikmod, 'Sample_Free');

      farproc(Voice_Stopped) := GetProcAddress(libmikmod, 'Voice_Stopped');

      md_volume := GetProcAddress(libmikmod, 'md_volume');
      md_musicvolume := GetProcAddress(libmikmod, 'md_musicvolume');
      md_sndfxvolume := GetProcAddress(libmikmod, 'md_sndfxvolume');
      md_reverb := GetProcAddress(libmikmod, 'md_reverb');
      md_pansep := GetProcAddress(libmikmod, 'md_pansep');

      md_device := GetProcAddress(libmikmod, 'md_device');
      md_mixfreq := GetProcAddress(libmikmod, 'md_mixfreq');
      md_mode := GetProcAddress(libmikmod, 'md_mode');

      mik_mod_errno := GetProcAddress(libmikmod, 'MikMod_errno');

      result := true;

    end;
  end;
end;

finalization
  if mikmodthread <> nil then
  begin
    mikmodthread.Terminate;
    mikmodthread.free;
  end;

end.
