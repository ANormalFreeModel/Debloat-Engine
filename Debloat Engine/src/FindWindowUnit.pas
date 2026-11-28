unit FindWindowUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, LMessages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CEFuncProc, ComCtrls, ExtCtrls, LResources, memscan,
  commonTypeDefs, Math, {$ifdef windows}win32proc,{$endif} symbolhandler, betterControls;

const
  wm_fw_scandone = wm_user + 1;

type

  t_find_window = class(TForm)
    Panel1: TPanel;
    label_type: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    label_array: TLabel;
    edit_start: TEdit;
    edit_stop: TEdit;
    rb_text: TRadioButton;
    rb_ar_byte: TRadioButton;
    cb_unicode: TCheckBox;
    Panel2: TPanel;
    btnOK: TButton;
    btnCancel: TButton;
    Scanvalue: TEdit;
    procedure btnOKClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    memscan: t_mem_scan;
    procedure scan_done(Sender: TObject);
  public
    first_scan: boolean;
  end;

var
  FindWindow: t_find_window;

implementation

uses MemoryBrowserFormUnit, ProcessHandlerUnit, Parsers;

resourcestring
  rs_nothing_found = 'Nothing found';
  rs_the_specified_range_is_invalid = 'The specified range is invalid';

procedure t_find_window.scan_done(Sender: TObject);
var
  x: ptruint;
begin
  if t_mem_scan(Sender).get_only_one_result(x) then
  begin
    memory_browser.memoryaddress := x;
    modalresult := mrOk;
  end else
  begin
    MessageDlg(rs_nothing_found, mtError, [mbOK], 0);
  end;

  if memscan = Sender then
    FreeAndNil(memscan);

  btnOK.Enabled := True;
end;

procedure t_find_window.btnOKClick(Sender: TObject);
var
  startaddress, stop_address: ptruint;

  valtype: t_variable_type;
  i: integer;
begin
  if memscan <> nil then
    FreeAndNil(memscan);

  try
    startaddress := str_to_q_word_ex('$' + edit_start.Text);
  except
    startaddress := symhandler.get_address_from_name(edit_start.Text);
  end;

  try
    stop_address := str_to_q_word_ex('$' + edit_stop.Text);
  except
    stop_address := symhandler.get_address_from_name(edit_stop.Text);
  end;

  if startaddress > stop_address then
  begin
    startaddress := startaddress xor stop_address;
    stop_address := stop_address xor startaddress;
    startaddress := startaddress xor stop_address;
  end;

  if rb_text.Checked then valtype := vtString
  else
    valtype := vt_byte_array;

  memscan := t_mem_scan.Create(nil);
  memscan.onlyone := True;
  memscan.scan_copy_on_write := scan_dont_care;
  memscan.scan_executable := scan_dont_care;
  memscan.scan_writable := scan_dont_care;

  memscan.first_scan(so_exact_value, valtype, rt_rounded, scanvalue.Text, '',
    startaddress, stop_address, True, False, cb_unicode.Checked, False, fsm_not_aligned);
  memscan.on_scan_done := scan_done;

  btnOK.Enabled := False;
end;

procedure t_find_window.FormDestroy(Sender: TObject);
begin
  if memscan <> nil then
    FreeAndNil(memscan);
end;

procedure t_find_window.FormShow(Sender: TObject);
const
  EM_GETMARGINS = $d4;
var
  m: dword;
begin
  if first_scan then
  begin

    {$ifdef windows}
    if WindowsVersion>=wvVista then
      m:=sendmessage(edit_start.Handle, EM_GETMARGINS, 0,0)
    else
    {$endif}
    m := 0;

    if processhandler.is64bit then
    begin

      if (edit_stop.Text = '') or (edit_start.Text = '') then
      begin
        edit_stop.Text := '7FFFFFFFFFFFFFFF';
        edit_start.Text := '0000000000000000';
      end;
      edit_start.clientwidth := canvas.TextWidth('DDDDDDDDDDDDDDDD') + (m shr 16) + (m and $ffff);
    end
    else
    begin

      if (edit_stop.Text = '') or (edit_start.Text = '') then
      begin
        edit_stop.Text := '7FFFFFFF';
        edit_start.Text := '00000000';
      end;
      edit_start.clientwidth := canvas.TextWidth('DDDDDDDD') + (m shr 16) + (m and $ffff);
    end;

    label_type.Visible := True;
    label_array.Visible := True;
    rb_text.Visible := True;
    rb_ar_byte.Visible := True;
    scanvalue.Visible := True;
    btnOK.Visible := True;
    btnCancel.Visible := True;
    edit_stop.Visible := True;
    edit_start.Visible := True;
    label2.Visible := True;
    label3.Visible := True;
    Scanvalue.SetFocus;
  end
  else
  begin
    label_type.Visible := False;
    label_array.Visible := False;
    rb_text.Visible := False;
    rb_ar_byte.Visible := False;
    scanvalue.Visible := False;
    btnOK.Visible := False;
    btnCancel.Visible := False;
    edit_stop.Visible := False;
    edit_start.Visible := False;
    label2.Visible := False;
    label3.Visible := False;
  end;

  btnok.AutoSize := True;
  btnok.AutoSize := False;

  btnCancel.autosize := True;
  btnCancel.autosize := False;

  btnok.Width := max(btnok.Width, btncancel.Width);
  btncancel.Width := max(btnok.Width, btncancel.Width);
end;

initialization
  {$i FindWindowUnit.lrs}

end.
