unit aboutunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,shellapi,
  {$endif}LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, vmxfunctions, NewKernelHandler, betterControls;

type

  TAbout = class(TForm)
    GroupBox1: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label21: TLabel;
    Label22: TLabel;
    Label23: TLabel;
    Label24: TLabel;
    Label25: TLabel;
    Label26: TLabel;
    Label27: TLabel;
    Label28: TLabel;
    Label29: TLabel;
    Label3: TLabel;
    Label30: TLabel;
    Label31: TLabel;
    Label32: TLabel;
    Label33: TLabel;
    Label34: TLabel;
    Label5: TLabel;
    Image1: TImage;
    Button1: TButton;
    Label6: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    Button2: TButton;
    Label10: TLabel;
    lbl_deengvm: TLabel;
    Panel3: TPanel;
    Panel4: TPanel;
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure button2_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure label4_click(Sender: TObject);
    procedure label8_click(Sender: TObject);
    procedure label9_click(Sender: TObject);
    procedure image1_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure lbl_deengvm_click(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
  private
  public
    procedure update_deengvm_status;
  end;

var
  About: TAbout;

implementation

uses tlgUnit, MainUnit2, MainUnit, deengvmLoadManual;

resourcestring
  rs_your_system_doesnot_support_deengvm =
    'Your system does not support DEENGVM. Perhaps it is already inside a VM';
  rs_this_means_that_you_will_need_a_new_cpu_intel_to_be_able_to_use_t =
    'This means that you will need a new cpu (intel) to be able to use the advanced deengvm options';
  rs_your_system_is_running_deengvm_version =
    'Your system is running DEENGVM version %s (%.0n bytes free (%d pages))';
  rs_this_means_that_your_system_is_running_deengvm =
    'This means that your system is running deengvm. This means ce will make use of some advanced tools that are otherwise unavailable';
  rs_your_system_supports_deengvm = 'Your system supports DEENGVM';
  rs_this_means_that_you_re_currently_not_running_deengvm =
    'This means that you''re currently not running deengvm, but that your system is capable of running it';
  rs_did_you_really_think_you_d_find_an_easter_egg_by_doing_this_wel =
    'Did you really think you''d find an easter egg by doing this? Well, you know what? You where right!';
  rs_are_you_sure_you_want_to_launch_deengvm =
    'Are you sure you want to launch DEENGVM? You seem to be running in 32-bit, so don''t really need it that badly (Except for ultimap and cloaked operations)';
  rs_launchdeengvm_was_not_assigned = 'launchdeengvm was not assigned';

procedure TAbout.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure TAbout.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  About := nil;
  action := caFree;
end;

procedure TAbout.button2_click(Sender: TObject);
begin

end;

procedure TAbout.FormCreate(Sender: TObject);
begin
  if should_apps_use_dark_mode then
  begin
    label8.font.color := clTeal;
    label9.font.color := clTeal;
  end;
end;

procedure TAbout.FormShow(Sender: TObject);
var
  a, b, c, d: dword;
  i: integer;
  rs: TResourceStream;
  logopic: tpicture;
begin
  groupbox1.Caption := cenamewithversion;

  i := GetFontData(font.Handle).Height;
  Label8.Font.Height := i;
  Label9.Font.Height := i;

  if panel4.top < label1.top + label1.Height then
  begin
    panel4.AnchorSideTop.control := label1;
    panel4.AnchorSideTop.side := asrBottom;
  end;

  if panel4.top + panel4.Height > image1.Top + image1.Height then
    label10.AnchorSideTop.Control := panel4;

  update_deengvm_status;

  {$ifdef altname}
  rs := TResourceStream.Create(HInstance, 'IMAGES_ALT_CELOGO', RT_RCDATA);
  logopic:=TPicture.Create;
  logopic.LoadFromStreamWithFileExt(rs,'.PNG');
  image1.Picture:=logopic;
  image1.Stretch:=true;

  logopic.free;
  freeandnil(rs);
  {$endif}

end;

procedure TAbout.label4_click(Sender: TObject);
begin
  shellexecute(0, 'open', PChar('https://www.patreon.com/debloatengine'), nil, nil, sw_maximize);
end;

procedure TAbout.label8_click(Sender: TObject);
begin
  ShellExecute(0, PChar('open'), PChar('https://debloatengine.org/'),
    PChar(''), PChar(''), SW_MAXIMIZE);
end;

procedure TAbout.label9_click(Sender: TObject);
begin
  ShellExecute(0, PChar('open'), PChar('http://forum.debloatengine.org/'),
    PChar(''), PChar(''), SW_MAXIMIZE);
end;

procedure TAbout.image1_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if (ssCtrl in Shift) and (ssAlt in Shift) and (ssShift in Shift) then
  begin
    ShowMessage(rs_did_you_really_think_you_d_find_an_easter_egg_by_doing_this_wel);
    with TTlg.Create(self) do Show;
  end;
end;

procedure TAbout.lbl_deengvm_click(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  {$ifdef windows}

  begin

    if button=mbLeft then
    begin

      if not Is64bitOS then
      begin
        if messagedlg(rs_are_you_sure_you_want_to_launch_deengvm, mtWarning, [mbno, mbyes], 0)=mryes then
        begin
          LoadDBK32;
          if assigned(launchdeengvm) then
            launchdeengvm(-1)
          else
            raise exception.create(rs_launchdeengvm_was_not_assigned);

          formshow(self);
        end;
      end
      else
      begin
        if loaddeengvmifneeded then
        begin
          formshow(self);
        end;
      end;
    end
    else
      if frm_deengvm_load_manual<>nil then
        frm_deengvm_load_manual.SetFocus
      else
        tfrm_deengvm_load_manual.create(Application).Show;
  end;
  {$endif}
end;

procedure TAbout.update_deengvm_status;
var
  supportsdeengvm: boolean;
  pages: QWORD;
  memfree: qword;
  dmemfree: double;
  vers: DWORD;

  oldvmx_password1: QWORD;
  oldvmx_password2: DWORD;
  oldvmx_password3: QWORD;
begin
  {$ifdef windows}
  oldvmx_password1:=vmx_password1;
  oldvmx_password2:=vmx_password2;
  oldvmx_password3:=vmx_password3;
  OutputDebugString('UpdateDEENGVMStatus');

  if (vmx_password1=0) and (vmx_password2=0) and (vmx_password3=0) then
  begin
    OutputDebugString('vmx_password1=0');
    OutputDebugString('vmx_password2=0');
    OutputDebugString('vmx_password3=0');
    vmx_password1:=$DEB10A7E9C17EA51;
    vmx_password2:=$4D1DB17A;
    vmx_password3:=$7E51DEB1;
  end;

  if deengvm_version=0 then
  begin
    vmx_password1:=$DEB10A7E9C17EA51;
    vmx_password2:=$4D1DB17A;
    vmx_password3:=$7E51DEB1;
  end;

  if (deengvm_version>0) then
  begin
    lbl_deengvm.Font.Color:=clLime;

    memfree:=deengvm_getMemory(pages);
    dmemfree:=memfree;

    lbl_deengvm.caption:=Format(rs_your_system_is_running_deengvm_version, [inttostr(deengvm_version and $00ffffff), dmemfree, pages]);
    lbl_deengvm.Hint:=rs_this_means_that_your_system_is_running_deengvm;
    lbl_deengvm.ShowHint:=true;
    lbl_deengvm.Cursor:=crDefault;
  end
  else
  begin
    supportsdeengvm:=isDEENGVMCapable;

    if supportsdeengvm then
    begin
      lbl_deengvm.Font.Color:=clGreen;
      lbl_deengvm.caption:=rs_your_system_supports_deengvm;
      lbl_deengvm.Hint:=rs_this_means_that_you_re_currently_not_running_deengvm;
      lbl_deengvm.ShowHint:=true;
      lbl_deengvm.Cursor:=crHandPoint;
    end
    else
    begin
      lbl_deengvm.Font.Color:=clRed;
      lbl_deengvm.caption:=rs_your_system_doesnot_support_deengvm;
      lbl_deengvm.Hint:=rs_this_means_that_you_will_need_a_new_cpu_intel_to_be_able_to_use_t;
      lbl_deengvm.ShowHint:=true;
      lbl_deengvm.Cursor:=crNo;
    end;
  end;

  vmx_password1:=oldvmx_password1;
  vmx_password2:=oldvmx_password2;
  vmx_password3:=oldvmx_password3;
  {$else}
  lbl_deengvm.Visible := False;
  {$endif}
end;

initialization
  {$i aboutunit.lrs}

end.
