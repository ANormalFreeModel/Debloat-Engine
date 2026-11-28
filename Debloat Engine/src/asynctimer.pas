unit AsyncTimer;

{$mode delphi}

interface

uses
  Classes, SysUtils, syncobjs;

type
  TAsyncTimer = class(tthread)
  private
    fInterval: integer;
    fOnTimer: TNotifyEvent;
    f_on_timer_cs: TCriticalSection;
    fEnabled: boolean;
    eenabled: TEvent;
    timerevent: TEvent;

    triggeronce: boolean;
    procedure setOnTimer(f: TNotifyEvent);
    procedure setEnabled(state: boolean);
    procedure setInterval(interval: integer);
  public
    procedure Terminate;
    procedure Execute; override;
    procedure trigger_now;
    constructor Create(suspended: boolean);
    destructor Destroy; override;

    property OnTimer: TNotifyEvent read fOnTimer write setOnTimer;
    property Interval: integer read fInterval write setInterval;
    property Enabled: boolean read fEnabled write setEnabled;
  end;

implementation

procedure TAsyncTimer.setEnabled(state: boolean);
begin
  if state then
    eenabled.SetEvent
  else
    eenabled.ResetEvent;

  fEnabled := state;
end;

procedure TAsyncTimer.setInterval(interval: integer);
begin
  finterval := interval;
  timerevent.SetEvent;
end;

procedure TAsyncTimer.setOnTimer(f: TNotifyEvent);
begin
  f_on_timer_cs.Enter;
  fOnTimer := f;
  f_on_timer_cs.Leave;
end;

procedure TAsyncTimer.Terminate;
begin
  setOnTimer(nil);
  inherited Terminate;

  timerevent.SetEvent;
  Enabled := True;
end;

procedure TAsyncTimer.trigger_now;
begin
  triggeronce := True;
  timerevent.SetEvent;
end;

procedure TAsyncTimer.Execute;
var
  f: TNotifyEvent;
begin
  while not terminated do
  begin
    while (not terminated) and (eenabled.WaitFor(INFINITE) = wrTimeout) do ;

    while (not terminated) and (timerevent.WaitFor(fInterval) = wrSignaled) and (not triggeronce) do
      timerevent.ResetEvent;

    triggeronce := False;

    if not terminated then
    begin
      try
        f_on_timer_cs.enter;
        try
          f := fOnTimer;
        finally
          f_on_timer_cs.leave;
        end;

        if Enabled and assigned(f) then
          f(self);
      except

      end;
    end;

  end;
end;

constructor TAsyncTimer.Create(suspended: boolean);
begin
  timerevent := TEvent.Create(nil, True, False, '');
  eenabled := TEvent.Create(nil, True, False, '');
  f_on_timer_cs := TCriticalSection.Create;

  fEnabled := False;
  finterval := 1000;

  inherited Create(suspended);
end;

destructor TAsyncTimer.Destroy;
begin
  terminate;
  self.WaitFor;

  if f_on_timer_cs <> nil then
    f_on_timer_cs.Free;

  inherited Destroy;
end;

end.
