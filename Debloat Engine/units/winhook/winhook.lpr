library winhook;

{$mode objfpc}{$H+}

uses
  Windows,
  Classes,
  com,
  proc;

  {$R *.res}

var
  s: t_server;
  tid: dword;
  cnt: integer;

  ct: TThread;
begin
  CreateThread(nil, 0, @execute2, nil, 0, tid);

  ce_connection := tce_connection.Create();
end.
