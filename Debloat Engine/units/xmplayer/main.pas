unit main;

{$mode objfpc}{$H+}

interface

{$ifndef cpu32}
{$error The xmplayer can ONLY be compiled for 32-bit}
{$endif}

uses
  Windows, Classes, SysUtils, Dialogs, xmplayer_defines, uFMOD;

var
  pipe: THandle;

  currentsong: pointer;

procedure StartListening;

implementation

procedure handle_set_volume_command;
var
  volume: byte;
  x: dword;
begin
  if readfile(pipe, volume, 4, x, nil) then
    uFMOD_SetVolume(volume);
end;

procedure handle_load_file_command;
var
  size: integer;
  x: dword;
  extraparameter: byte;
begin
  if readfile(pipe, size, 4, x, nil) then
  begin
    u_fmod_stop_song;

    if currentsong <> nil then
      freemem(currentsong);

    getmem(currentsong, size);
    if readfile(pipe, currentsong^, size, x, nil) then
    begin

      if readfile(pipe, extraparameter, 1, x, nil) then
      begin
        uFMOD_PlaySong(currentsong, size, XM_MEMORY or extraparameter);
      end;
    end;
  end;
end;

procedure StartListening;
var
  command: byte;
  actualread: dword;
  i: integer;

  pipename: string;

  loadedevent: Thandle;
begin
  if Paramcount = 1 then
  begin
    pipename := ParamStr(1);

    pipe := CreateFile(PChar('\\.\pipe\' + pipename), GENERIC_READ, FILE_SHARE_READ or
      FILE_SHARE_WRITE, nil, OPEN_EXISTING, 0, 0);
    if pipe <> INVALID_HANDLE_VALUE then
    begin
      loadedevent := OpenEvent(EVENT_MODIFY_STATE, False, PChar(pipename));
      if loadedevent <> 0 then
        SetEvent(loadedevent);

      actualread := 0;
      try
        try
          while ReadFile(pipe, command, 1, actualread, nil) do
          begin

            case command of
              XMPLAYER_PLAYXM: handle_load_file_command;
              XMPLAYER_PAUSE: uFMOD_Pause;
              XMPLAYER_RESUME: uFMOD_Resume;
              XMPLAYER_STOP: u_fmod_stop_song;
              XMPLAYER_SETVOLUME: handle_set_volume_command;
            end;

          end;
        finally
          closehandle(pipe);
        end;

      except
        on e: Exception do
          OutputDebugString(PChar(e.Message));
      end;

    end;

  end else
    messagebox(0, 'Please give an unique audio pipe id', 'Param error', MB_OK or MB_ICONERROR);
end;

end.
