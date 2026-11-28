unit guisafecriticalsection;

{$mode DELPHI}

interface

uses
  Classes, SysUtils, syncobjs;

type
  t_gui_safe_critical_section = class
  private
    e: Tevent;
    haslock: boolean;
    lockedthreadid: {$ifdef windows}dword{$else}TThreadID{$endif};
    lockcount: integer;
  public
    procedure enter(max_timeout: DWORD = INFINITE;
      currentThreadID: {$ifdef windows}dword=0{$else}tthreadid = nil{$endif});
    procedure leave(currentthreadid: {$ifdef windows}dword=0{$else}TThreadID = nil{$endif});
    constructor Create;
    destructor Destroy; override;
  end;

implementation

uses SyncObjs2;

resourcestring
  rs_criticalsection_leave_without_enter = 'Criticalsection leave without enter';

procedure t_gui_safe_critical_section.enter(max_timeout: DWORD = INFINITE;
  currentThreadID: {$ifdef windows}dword=0{$else}tthreadid = nil{$endif});
var
  deadlockprevention: integer;
begin
  if currentThreadID =
  {$ifdef windows}
0
    {$else}
    nil
  {$endif}
  then
    currentThreadID := GetCurrentThreadId;

  if haslock and (currentThreadID = lockedthreadid) then
  begin
    Inc(lockcount);
    exit;
  end;

  deadlockprevention := 0;

  if getcurrentthreadid = MainThreadID then
  begin

    max_timeout := max_timeout div 10;

    while (e.WaitFor(10) = wrTimeout) do
    begin
      CheckSynchronize;
      Inc(deadlockprevention);

      if (max_timeout <> INFINITE) and (deadlockprevention > max_timeout) then
      begin
        raise Exception.Create('Pipe lock timeout. Still in use by thread ' +
          IntToStr(dword(lockedthreadid))
          {$ifdef THREADNAMESUPPORT}
 +' ('+GetThreadName(lockedthreadid)+')'
          {$endif}
          );

      end;
    end;
  end
  else
    e.WaitFor(max_timeout);

  haslock := True;
  lockedthreadid := getcurrentthreadid;
  lockcount := 1;
end;

procedure t_gui_safe_critical_section.leave(currentthreadid:
  {$ifdef windows}dword=0{$else}TThreadID = nil{$endif});
begin
  if currentThreadID =
  {$ifdef windows}
0
    {$else}
    nil
  {$endif}
  then
    currentThreadID := GetCurrentThreadId;

  if haslock and (currentThreadID <> lockedthreadid) then
    raise Exception.Create(rs_criticalsection_leave_without_enter);

  Dec(lockcount);
  if lockcount = 0 then
  begin
    haslock := False;
    lockedthreadid := 0;
    e.setEvent;
  end;
end;

constructor t_gui_safe_critical_section.Create;
begin
  e := Tevent.Create(nil, False, True, '');
end;

destructor t_gui_safe_critical_section.Destroy;
begin
  e.setevent;
  FreeAndNil(e);
  inherited Destroy;
end;

end.
