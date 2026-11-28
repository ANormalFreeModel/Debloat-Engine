unit frmBusyUnit;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}
  {$ifdef darwin}
  macport,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, memscan, syncobjs, betterControls, SyncObjs2;

type

  tfrm_busy = class(TForm)
    Label1: TLabel;
    Timer1: TTimer;
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    oktoclose: boolean;
    fReason: t_post_scan_state;
    procedure setReason(r: t_post_scan_state);
  public

    WaitForThread: TThread;

    memscan: t_mem_scan;
    property reason: t_post_scan_state read fReason write setReason;
  end;

resourcestring
  rs_busy = 'The previous scan is still being processed. Please wait';
  rs_just_finished = '(Just starting to process)';
  rs_optimizing_scan_results = '(Optimizing result list for improved speed)';
  rs_terminating_threads = '(Freeing scanner thread memory)';
  rs_saving_first_scan_results = '(Copying results for first scan scanner option)';
  rs_should_be_finished = '(There''s no reason to wait)';
  rs_saving_first_scan_results2 =
    '(Still copying the results for the first scan ' + 'scanner option)';

implementation

{$R *.lfm}

procedure tfrm_busy.setReason(r: t_post_scan_state);
var
  reasonstr: string;
begin
  if r <> fReason then
  begin
    freason := r;

    reasonstr := #13#10;

    case r of
      ps_just_finished: reasonstr := reasonstr + rs_just_finished;
      ps_optimizing_scan_results: reasonstr := reasonstr + rs_optimizing_scan_results;
      ps_terminating_threads: reasonstr := reasonstr + rs_terminating_threads;
      ps_saving_first_scan_results: reasonstr := reasonstr + rs_saving_first_scan_results;
      ps_should_be_finished: reasonstr := reasonstr + rs_should_be_finished;
      ps_saving_first_scan_results2: reasonstr := reasonstr + rs_saving_first_scan_results2
      else
        reasonstr := '';
    end;

    label1.Caption := rs_busy + reasonstr;
  end;
end;

procedure tfrm_busy.FormShow(Sender: TObject);
begin
  timer1.Enabled := True;
end;

procedure tfrm_busy.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  canclose := oktoclose;
end;

procedure tfrm_busy.Timer1Timer(Sender: TObject);
begin
  if (WaitForThread <> nil) then
  begin
    if WaitForThread.wait_till_done(50) then
    begin
      oktoclose := True;

      if fsModal in FFormState then
        modalresult := mrOk
      else
        Close;
    end;

  end;

  if (memscan <> nil) and (reason <> memscan.post_scan_state) then
  begin
    reason := memscan.post_scan_state;
  end;
end;

initialization

end.
