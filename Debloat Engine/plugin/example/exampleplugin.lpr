library exampleplugin;

{$MODE Delphi}

uses
  interfaces,
  SysUtils,
  Classes,
  Unit1 in 'Unit1.pas';

  {$R *.res}

exports GetVersion;
exports InitializePlugin;
exports DisablePlugin;

begin
end.
