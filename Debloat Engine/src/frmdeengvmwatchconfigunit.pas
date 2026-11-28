unit frmDEENGVMWatchConfigUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, betterControls;

type

  tfrm_deengvm_watch_config = class(TForm)
    btnOK: TButton;
    Button2: TButton;
    cb_lock_page: TCheckBox;
    cb_multiple_rip: TCheckBox;
    cb_whole_page: TCheckBox;
    cb_save_fpu: TCheckBox;
    cb_save_stack: TCheckBox;
    edt_physical_address: TEdit;
    edt_max_entries: TEdit;
    gb_access_type: TGroupBox;
    lbl_physical_address: TLabel;
    lbl_virtual_address: TLabel;
    Label3: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    rb_execute_access: TRadioButton;
    rb_write_access: TRadioButton;
    rb_read_access: TRadioButton;
    procedure btnOKClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure lbl_physical_address_click(Sender: TObject);
  private
    fAddress: qword;
    fPhysicalAddress: qword;
    procedure setAddress(a: qword);
    function get_watch_type: integer;
    procedure set_watch_type(t: integer);
    function getOptions: DWORD;
    procedure setOptions(o: DWORD);
    function get_lock_page: boolean;
    procedure set_lock_page(o: boolean);
    function getMaxEntries: integer;
    procedure set_max_entries(m: integer);
  public
    property Address: qword read fAddress write setAddress;
    property PhysicalAddress: qword read fPhysicalAddress;
    property Watchtype: integer read get_watch_type write set_watch_type;
    property Options: DWORD read getOptions write setOptions;
    property LockPage: boolean read get_lock_page write set_lock_page;
    property MaxEntries: integer read getMaxEntries write set_max_entries;
  end;

  tfrm_deengvm_execute_watch_config = class(tfrm_deengvm_watch_config);

var
  frm_deengvm_watch_config: tfrm_deengvm_watch_config;
  frm_deengvm_watch_config_find_what_code_accesses: tfrm_deengvm_execute_watch_config;

implementation

{$R *.lfm}

uses Math, NewKernelHandler, ProcessHandlerUnit, vmxfunctions,
  registry{$ifdef darwin},macport{$endif}, mainunit2;

function tfrm_deengvm_watch_config.getMaxEntries: integer;
begin
  Result := StrToInt(edt_max_entries.Text);
end;

procedure tfrm_deengvm_watch_config.set_max_entries(m: integer);
begin
  edt_max_entries.Text := IntToStr(m);
end;

function tfrm_deengvm_watch_config.get_lock_page: boolean;
begin
  Result := cb_lock_page.Checked;
end;

procedure tfrm_deengvm_watch_config.set_lock_page(o: boolean);
begin
  cb_lock_page.Checked := o;
end;

function tfrm_deengvm_watch_config.getOptions: DWORD;
begin
  Result := 0;
  if cb_save_fpu.Checked then Result := Result or EPTO_SAVE_FXSAVE;
  if cb_save_stack.Checked then Result := Result or EPTO_SAVE_STACK;
  if cb_multiple_rip.Checked then Result := Result or EPTO_MULTIPLERIP;
  if cb_whole_page.Checked then Result := Result or EPTO_LOG_ALL;
end;

procedure tfrm_deengvm_watch_config.setOptions(o: DWORD);
begin
  cb_save_fpu.Checked := (o and EPTO_SAVE_FXSAVE) > 0;
  cb_save_stack.Checked := (o and EPTO_SAVE_STACK) > 0;
  cb_multiple_rip.Checked := (o and EPTO_MULTIPLERIP) > 0;
  cb_whole_page.Checked := (o and EPTO_LOG_ALL) > 0;
end;

function tfrm_deengvm_watch_config.get_watch_type: integer;
begin
  Result := 0;

  if rb_write_access.Checked then Result := 0
  else
  if rb_read_access.Checked then Result := 1
  else
  if rb_execute_access.Checked then Result := 2;
end;

procedure tfrm_deengvm_watch_config.set_watch_type(t: integer);
begin
  case t of
    0: rb_write_access.Checked := True;
    1: rb_read_access.Checked := True;
    2: rb_execute_access.Checked := True;
  end;
end;

procedure tfrm_deengvm_watch_config.btnOKClick(Sender: TObject);
var
  i: integer;
begin
  if edt_physical_address.Visible then
  begin
    try
      fPhysicalAddress := strtoint64('$' + edt_physical_address.Text);
    except
      messagedlg('The provided physical address ' + edt_physical_address.Text + ' is invalid',
        mtError, [mbOK], 0);
      exit;
    end;
  end;

  if TryStrToInt(edt_max_entries.Text, i) then
    modalresult := mrOk
  else
  begin
    beep;
    edt_max_entries.SetFocus;
    edt_max_entries.SelectAll;
  end;

end;

procedure tfrm_deengvm_watch_config.FormCreate(Sender: TObject);
var
  reg: Tregistry;
begin

  reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;

    if Reg.OpenKey('\Software\' + strDebloatEngine + '\DEENGVMWatch', False) then
    begin
      if reg.ValueExists('Lock Page') then cb_lock_page.Checked := reg.ReadBool('Lock Page');
      if reg.ValueExists('Log FPU') then cb_save_fpu.Checked := reg.ReadBool('Log FPU');
      if reg.ValueExists('Log Stack') then cb_save_stack.Checked := reg.ReadBool('Log Stack');
      if reg.ValueExists('Multiple matching RIP') then
        cb_multiple_rip.Checked := reg.ReadBool('Multiple matching RIP');
      if reg.ValueExists('Max number of entries') then
        edt_max_entries.Text := IntToStr(reg.ReadInteger('Max number of entries'));
      if reg.ValueExists('Log whole page') then
        cb_whole_page.Checked := reg.ReadBool('Log whole page');

      if reg.ValueExists('Watchtype') then Watchtype := reg.ReadInteger('Watchtype');
    end;

  finally
    reg.Free;
  end;
end;

procedure tfrm_deengvm_watch_config.FormDestroy(Sender: TObject);
var
  reg: tregistry;
  max: integer;
begin

  reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;

    if Reg.OpenKey('\Software\' + strDebloatEngine + '\DEENGVMWatch', True) then
    begin
      reg.writeBool('Lock Page', cb_lock_page.Checked);
      reg.writeBool('Log FPU', cb_save_fpu.Checked);
      reg.writeBool('Log Stack', cb_save_stack.Checked);
      reg.writeBool('Multiple matching RIP', cb_multiple_rip.Checked);
      reg.writeBool('Log whole page', cb_whole_page.Checked);

      if TryStrToInt(edt_max_entries.Text, max) then
        reg.WriteInteger('Max number of entries', max);

      reg.writeInteger('Watchtype', WatchType);
    end;
  finally
    reg.Free;
  end;
end;

procedure tfrm_deengvm_watch_config.lbl_physical_address_click(Sender: TObject);
begin

end;

procedure tfrm_deengvm_watch_config.setAddress(a: qword);
var
  x: ptruint;
  temp: dword;
  s: string;
begin
  {$ifdef windows}
  faddress:=a;
  lbl_virtual_address.caption:=format('Virtual Address=%.8x',[a]);

  if ReadProcessMemory(processhandle, pointer(a),@temp,1,x) then
  begin
    if GetPhysicalAddress(processhandle, pointer(a), fPhysicalAddress) then
      lbl_physical_address.caption:=format('Physical Address=%.8x',[fPhysicalAddress])
    else
    begin
      edt_physical_address.visible:=true;
      cb_lock_page.enabled:=false;
    end;

    btnOK.Enabled:=true;
  end;

  if not btnok.enabled then
  begin
    lbl_physical_address.caption:='Physical Address=invalid';
    lbl_physical_address.font.color:=clRed;
  end;
  {$endif}
end;

end.
