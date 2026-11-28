unit deengvmLoadManual;

{$mode delphi}

interface

{$ifdef windows}

uses
  windows, Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, betterControls;

type

  tfrm_deengvm_load_manual = class(TForm)
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
  private
    cpulabels: array of TLabel;
    procedure launch_deengvm_for_cpu_click(Sender: TObject);
    procedure checkfordeengvm;
  public

  end;

var
  frm_deengvm_load_manual: tfrm_deengvm_load_manual;

{$endif}

implementation

{$R *.lfm}

uses aboutunit, Parsers, DBK32functions, vmxfunctions;

resourcestring
  rs_cpu_already_running_deengvm = 'This cpu is already running DEENGVM';
  rs_cpu = 'CPU ';
  rs_checking = '<Checking>';
  rs_loaded = 'Loaded:';
  rs_not_loaded = 'Not loaded';

  {$ifdef windows}

procedure tfrm_deengvm_load_manual.launch_deengvm_for_cpu_click(Sender: TObject);
var
  cpuid: integer;
  proc, sys: DWORD_PTR;
begin

  GetProcessAffinityMask(GetCurrentProcess, proc, sys);

  try
    if (sender is TButton) then
    begin
      cpuid:=TButton(sender).tag;
      SetProcessAffinityMask(GetCurrentProcess, 1 shl cpuid);
      sleep(10);

      if deengvm_version=0 then
      begin
        OutputDebugString(pchar('launchDEENGVMForCpuClick('+inttostr(cpuid)+')'));
        LaunchDEENGVM(cpuid);
      end
      else
        raise exception.create(rs_cpu_already_running_deengvm);
    end;

  finally
    checkfordeengvm;
    SetProcessAffinityMask(GetCurrentProcess, proc);
  end;

end;

procedure tfrm_deengvm_load_manual.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  frm_deengvm_load_manual:=nil;
  closeaction:=caFree;
end;

procedure tfrm_deengvm_load_manual.FormCreate(Sender: TObject);
var
  process, sys: DWORD_PTR;
  i: integer;
  p, oldp: TPanel;
  b: TButton;
  l: TLabel;
begin
  frm_deengvm_load_manual:=self;
  oldp:=nil;
  GetProcessAffinityMask(GetCurrentProcess, process,sys);
  for i:=0 to {$ifdef cpu64}63{$else}31{$endif} do
  begin
    if getbit(i, sys)=1 then
    begin
      p:=TPanel.create(self);
      p.BevelOuter:=bvNone;
      p.autosize:=true;

      if oldp=nil then
      begin
        p.AnchorSideTop.Control:=self;
        p.AnchorSideTop.Side:=asrTop;
      end
      else
      begin
        p.AnchorSideTop.Control:=oldp;
        p.AnchorSideTop.Side:=asrBottom;
      end;

      p.AnchorSideLeft.control:=self;
      p.AnchorSideLeft.side:=asrLeft;

      p.BorderSpacing.top:=5;

      b:=TButton.create(p);
      b.caption:=rs_cpu+inttostr(i);
      b.parent:=p;

      l:=TLabel.create(p);
      l.caption:=rs_checking;
      l.parent:=p;

      b.AnchorSideTop.Control:=p;
      b.AnchorSideTop.Side:=asrTop;
      b.AnchorSideLeft.Control:=p;
      b.AnchorSideLeft.Side:=asrLeft;
      b.tag:=i;
      b.OnClick:=launch_deengvm_for_cpu_click;

      l.AnchorSideTop.Control:=b;
      l.AnchorSideTop.Side:=asrCenter;
      l.AnchorSideLeft.Control:=b;
      l.AnchorSideLeft.Side:=asrRight;
      l.BorderSpacing.Left:=5;
      l.BorderSpacing.Right:=5;
      l.tag:=i;

      setlength(cpulabels, length(cpulabels)+1);
      cpulabels[length(cpulabels)-1]:=l;

      p.parent:=self;

      oldp:=p;
    end;
  end;

  checkfordeengvm;
end;

procedure tfrm_deengvm_load_manual.checkfordeengvm;
var i: integer;
  proc, sys: DWORD_PTR;

  allactive: boolean;
  id: integer;
begin
  GetProcessAffinityMask(GetCurrentProcess, proc, sys);
  allactive:=true;
  for i:=0 to length(cpulabels)-1 do
  begin
    id:=TLabel(cpulabels[i]).Tag;

    if id=-1 then continue;

    SetProcessAffinityMask(GetCurrentProcess, 1 shl id);
    OutputDebugString(pchar('Testing '+inttostr(id)));
    sleep(10);

    if deengvm_version>0 then
    begin
      cpulabels[i].caption:=rs_loaded+inttostr(deengvm_version and $ffffff);
      cpulabels[i].font.color:=clGreen;
      cpulabels[i].tag:=-1;
    end
    else
    begin
      allactive:=false;
      cpulabels[i].caption:=rs_not_loaded;
      cpulabels[i].font.color:=clWindowText;
    end;
  end;

  SetProcessAffinityMask(GetCurrentProcess, proc);

  if allactive and (about<>nil) then
    about.update_deengvm_status;
end;

  {$endif}

end.
