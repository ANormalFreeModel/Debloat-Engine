unit xmplayer_server;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
{$endif}
  {$ifdef windows}
  windows,
{$endif}
  Classes, SysUtils, xmplayer_defines, cefuncproc, globals, mikmod;

type
  txm_player = class
  private
    finitialized: boolean;
    function get_playing_state: boolean;
  public
    procedure play_xm(filename: string; no_loop: boolean = False); overload;
    procedure play_xm(stream: TStream; no_loop: boolean = False); overload;
    procedure pause;
    procedure resume;
    procedure stop;
    procedure setVolume(v: integer);
    constructor Create;
  published
    property Initialized: boolean read finitialized;
    property IsPlaying: boolean read get_playing_state;
  end;

var
  xmplayer: txm_player;

implementation

function txm_player.get_playing_state: boolean;
begin
  load_mik_mod;
  Result := Player_Active() and (not Player_Paused());
end;

procedure txm_player.play_xm(filename: string; no_loop: boolean);
begin
  load_mik_mod;
  mik_mod_play(filename, not no_loop);
end;

procedure txm_player.play_xm(stream: TStream; no_loop: boolean = False);
begin
  load_mik_mod;
  mik_mod_play_stream(stream, not no_loop);
end;

procedure txm_player.pause;
begin
  load_mik_mod;
  mik_mod_pause;
end;

procedure txm_player.resume;
begin
  load_mik_mod;
  mik_mod_unpause;
end;

procedure txm_player.stop;
begin
  load_mik_mod;

  mik_mod_stop;
end;

procedure txm_player.setVolume(v: integer);
begin
  load_mik_mod;
  player_set_volume(v);
end;

constructor txm_player.Create;
begin
  finitialized := True;
end;

initialization
  xmplayer := txm_player.Create;

end.
