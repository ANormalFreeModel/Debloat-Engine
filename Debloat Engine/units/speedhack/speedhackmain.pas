unit speedhackmain;

{$MODE Delphi}

interface

uses Windows, Classes, SysUtils{$ifdef USECS},syncobjs{$endif};

procedure InitializeSpeedhack(speed: single); stdcall;

procedure InitDLL;

type
  t_get_tick_count = function: DWORD; stdcall;

type
  TGetTickCount64 = function: QWORD; stdcall;

type
  t_query_performance_counter = function(var x: int64): BOOL; stdcall;

function speedhackversion_GetTickCount: DWORD; stdcall;
function speedhackversion_GetTickCount64: QWORD; stdcall;
function speedhackversion_QueryPerformanceCounter(var x: int64): BOOL; stdcall;

type
  t_simple_lock = record
    {$ifdef USECS}
  cs: TCriticalSection;
    {$else}
    Count: integer;
    owner: dword;
    {$endif}
  end;

procedure lock(var l: t_simple_lock);
procedure unlock(var l: t_simple_lock);

var
  ce_tick: dword;
  ce_tick64: int64;

  PerformanceFrequency: int64;
  performance_frequency_ms: int64;
  acceleration: single;
  sleeptime: dword;
  slow: boolean;
  tickerstopped: boolean;
  speedhackenabled: boolean;

  winmmlib, kernel32lib: thandle;

  confighaschanged: integer;
  speedmultiplier: single;
  realgettime: pointer;
  realGetTickCount: pointer;
  realGetTickCount64: pointer;
  realQueryPerformanceCounter: pointer;
  initialoffset: dword;
  initialtime: dword;
  initialoffset64: int64;
  initialtime64: int64;

  initialoffset_tc64: QWord;
  initialtime_tc64: QWord;

  gtc_lock: t_simple_lock;
  qpc_lock: t_simple_lock;

implementation

procedure lock(var l: t_simple_lock);
var
  tid: dword;
begin
  {$ifdef USECS}
  l.cs.enter;
  {$else}
  tid := GetCurrentThreadId;
  if l.owner <> tid then
  begin
    while InterLockedExchange(l.Count, 1) <> 0 do sleep(0);
    l.owner := tid;
  end
  else
    InterLockedIncrement(l.Count);
  {$endif}
end;

procedure unlock(var l: t_simple_lock);
var
  c: integer;
begin

  {$ifdef USECS}
  l.cs.leave;
  {$else}
  if l.Count = 1 then
    l.owner := 0;

  InterLockedDecrement(l.Count);
  if l.Count < 0 then OutputDebugString('error -1');
  {$endif}
end;

function speedhackversion_GetTickCount: DWORD; stdcall;
var
  currentTime: dword;
begin

  lock(gtc_lock);

  currentTime := t_get_tick_count(realgettickcount);

  Result := trunc((currentTime - initialtime) * speedmultiplier) + initialoffset;

  unlock(gtc_lock);
end;

function speedhackversion_GetTickCount64: QWORD; stdcall;
var
  currentTime: qword;
begin

  lock(gtc_lock);

  currentTime := TGetTickCount64(realgettickcount64);

  Result := trunc((currentTime - initialtime_tc64) * speedmultiplier) + initialoffset_tc64;

  unlock(gtc_lock);
end;

function speedhackversion_QueryPerformanceCounter(var x: int64): BOOL; stdcall;
var
  current_time64: int64;
  newx: int64;
begin
  lock(qpc_lock);

  newx := 0;
  current_time64 := 0;

  Result := t_query_performance_counter(realQueryPerformanceCounter)(current_time64);

  newx := trunc((current_time64 - initialtime64) * speedmultiplier) + initialoffset64;

  unlock(qpc_lock);

  x := newx;
end;

procedure InitializeSpeedhack(speed: single); stdcall;
begin
  lock(qpc_lock);
  lock(gtc_lock);

  initialoffset := gettickcount;
  initialtime := t_get_tick_count(realgettickcount);

  QueryPerformanceCounter(initialoffset64);
  t_query_performance_counter(realQueryPerformanceCounter)(initialtime64);

  if realGetTickCount64 <> nil then
  begin
    initialoffset_tc64 := GetTickCount64;
    initialtime_tc64 := TGetTickCount64(realGetTickCount64);
  end;

  speedmultiplier := speed;

  unlock(gtc_lock);
  unlock(qpc_lock);

end;

procedure InitDLL;
begin
  speedmultiplier := 1;
  confighaschanged := 0;
  initialoffset := gettickcount;
  initialtime := initialoffset;
  QueryPerformanceCounter(initialoffset64);
  initialtime64 := initialoffset64;
  loadlibrary('winmm.dll');

  {$ifdef USECS}
  qpc_lock.cs:=TCriticalsection.create;
  gtc_lock.cs:=TCriticalSection.create;
  {$endif}
end;

end.
