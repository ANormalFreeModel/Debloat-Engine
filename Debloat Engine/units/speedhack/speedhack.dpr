library speedhack;

uses
  SysUtils,
  Classes,
  Windows,
  speedhackmain in 'speedhackmain.pas';

  {$R *.res}

exports InitializeSpeedhack;
exports realGetTickCount;
exports realQueryPerformanceCounter;
exports speedhackversion_GetTickCount;
exports speedhackversion_QueryPerformanceCounter;

begin
  speedmultiplier := 1;
  confighaschanged := 0;
  initialoffset := 0;
  loadlibrary('winmm.dll');
end.
