library DebugEventLog;

{$MODE Delphi}

uses
  interfaces,
  SysUtils,
  Classes,
  exportimplementation in 'exportimplementation.pas',
  frmEventLogUnit in 'frmEventLogUnit.pas',
  cepluginsdk in '..\..\cepluginsdk.pas';

  {$R *.res}

exports GetVersion;
exports InitializePlugin;
exports DisablePlugin;

begin
end.
