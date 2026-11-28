library speedhack;

{$MODE Delphi}

uses
  Windows,
  SysUtils,
  Classes,
  {$ifdef USECS}
  syncobjs,
  {$endif}
  speedhackmain in 'speedhackmain.pas';

exports InitializeSpeedhack;
exports realGetTickCount;
exports realGetTickCount64;
exports realQueryPerformanceCounter;
exports speedhackversion_GetTickCount;
exports speedhackversion_GetTickCount64;
exports speedhackversion_QueryPerformanceCounter;

exports initdll;

begin
  initdll;

end.
