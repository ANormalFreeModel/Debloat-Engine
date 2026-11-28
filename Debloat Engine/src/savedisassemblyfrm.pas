unit savedisassemblyfrm;

{$MODE Delphi}

interface

uses
  LCLIntf, LResources, Messages, LMessages, SysUtils, Variants, Classes, Graphics,
  Controls, Forms, Dialogs, symbolhandler, symbolhandlerstructs, disassembler,
  StdCtrls, ComCtrls, ActnList, Clipbrd, ExtCtrls, strutils, Parsers, betterControls;

type
  tfrm_savedisassembly = class;

  t_save_disassembly_thread = class(TThread)
  private
    procedure closeform;
  public
    progressbar: tprogressbar;
    startaddress: ptrUint;
    stop_address: ptrUint;
    address: boolean;
    bytes: boolean;
    opcode: boolean;
    comment: boolean;
    copymode: boolean;
    filename: string;
    form: tfrm_savedisassembly;

    procedure Execute; override;
  end;

  tfrm_savedisassembly = class(TForm)
    Button1: TButton;
    cb_address: TCheckBox;
    cb_bytes: TCheckBox;
    cb_opcode: TCheckBox;
    cb_comment: TCheckBox;
    Edit1: TEdit;
    Edit2: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    SaveDialog1: TSaveDialog;
    ProgressBar1: TProgressBar;
    procedure Button1Click(Sender: TObject);
    procedure act_cancel_execute(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    save_disassembly_thread: t_save_disassembly_thread;
    FCopyMode: boolean;
    procedure set_copy_mode(mode: boolean);
  public
    property copymode: boolean read FCopyMode write set_copy_mode;
    procedure wait_till_done;
  end;

implementation

uses MemoryBrowserFormUnit, disassemblerComments, ProcessHandlerUnit;

resourcestring
  rs_copy_disassembled_output = 'Copy disassembled output';
  rs_copy = 'Copy';
  rs_save_disassembled_output = 'Save disassembled output';
  rsSave = 'Save';
  rs_stop_copying = 'Stop copying';
  rs_stop_saving = 'Stop saving';

procedure t_save_disassembly_thread.Execute;
var
  old_address, currentaddress: ptrUint;
  f: textfile;
  temps: string;
  temps2: string;
  addresspart, bytepart, opcodepart, specialpart: string;
  i: integer;
  cpbuf: TStringList;
  y, z: string;
  mi: TModuleInfo;

  disassembler: t_disassembler;
  desc: string;

  addresslength: integer;
begin
  disassembler := t_disassembler.Create;
  disassembler.showmodules := memory_browser.mi_show_module_addresses.Checked;
  disassembler.showsymbols := memory_browser.mi_show_symbols.Checked;
  disassembler.showsections := memory_browser.mi_show_section_addresses.Checked;

  currentaddress := startaddress;

  if copymode then
  begin
    cpbuf := TStringList.Create;

  end
  else
  begin
    cpbuf := nil;
    assignfile(f, filename);
    rewrite(f);
  end;

  i := 0;
  temps := '';
  temps2 := '';

  addresslength := 0;

  while (not terminated) and (currentaddress <= stop_address) do
  begin
    old_address := currentaddress;
    temps2 := disassembler.disassemble(currentaddress, desc);
    split_disassembled_string(temps2, True, addresspart, bytepart, opcodepart, specialpart);

    if disassembler.showsymbols then
    begin
      addresspart := symhandler.get_name_from_address(old_address);
    end
    else
    if disassembler.showmodules then
    begin

      if symhandler.get_module_by_address(old_address, mi) then
      begin
        y := inttohex(old_address, 8);
        z := mi.modulename + '+' + inttohex(old_address - mi.baseaddress, 4);

        opcodepart := stringreplace(opcodepart, y, z, [rfReplaceAll]);
        addresspart := stringreplace(addresspart, y, z, [rfReplaceAll]);
      end;
    end;

    if addresslength = 0 then
      addresslength := length(addresspart) + 1;

    if dassemblercomments <> nil then
      specialpart := dassemblercomments.comments[old_address]
    else
      specialpart := '';

    if specialpart = '' then
      specialpart := disassembler.decode_last_parameters_to_string;

    if address then
    begin
      temps := PadRight(addresspart, addresslength);
      if bytes or opcode then temps := temps + '- ';
    end;

    if bytes then
    begin
      temps := temps + padright(bytepart, 21);

      if opcode then
        temps := temps + ' - ';

    end;

    if opcode then temps := temps + opcodepart;

    if (comment) and (specialpart <> '') then temps := temps + ' { ' + specialpart + ' }';

    if (address or opcode or comment) or (currentaddress > stop_address) then
    begin

      if copymode then
      begin

        cpbuf.Add(temps);
      end
      else
        writeln(f, temps);

      temps := '';
    end;

    progressbar.position := trunc(currentaddress / stop_address * 1000);

  end;
  if copymode then
  begin
    clipboard.AsText := cpbuf.GetText;
    cpbuf.Free;
  end
  else
  begin
    flush(f);
    closefile(f);
  end;

  disassembler.Free;

  {$ifdef windows}
  if not terminated then postmessage(form.handle,wm_close,0,0);
  {$else}
  queue(CloseForm);
  {$endif}

end;

procedure t_save_disassembly_thread.closeform;
begin
  form.Close;
end;

procedure tfrm_savedisassembly.set_copy_mode(mode: boolean);
begin
  FCopyMode := mode;

  if mode then
  begin

    Caption := rs_copy_disassembled_output;
    button1.Caption := rs_copy;
  end
  else
  begin

    Caption := rs_save_disassembled_output;
    button1.Caption := rsSave;
  end;
end;

procedure tfrm_savedisassembly.Button1Click(Sender: TObject);
var
  startaddress, stop_address: ptrUint;
begin
  if save_disassembly_thread <> nil then
  begin
    save_disassembly_thread.Terminate;
    save_disassembly_thread.WaitFor;
    FreeAndNil(save_disassembly_thread);
    if FCopyMode then
      button1.Caption := rs_copy
    else
      button1.Caption := rsSave;
    exit;
  end;

  try
    startaddress := str_to_q_word_ex('$' + edit1.Text);
  except
    startaddress := symhandler.get_address_from_name(edit1.Text);
  end;

  try
    stop_address := str_to_q_word_ex('$' + edit2.Text);
  except
    stop_address := symhandler.get_address_from_name(edit2.Text);
  end;

  if startaddress > stop_address then
  begin
    startaddress := startaddress xor stop_address;
    stop_address := stop_address xor startaddress;
    startaddress := startaddress xor stop_address;
  end;

  if (FCopyMode) or savedialog1.Execute then
  begin
    save_disassembly_thread := t_save_disassembly_thread.Create(True);
    save_disassembly_thread.address := cb_address.Checked;
    save_disassembly_thread.bytes := cb_bytes.Checked;
    save_disassembly_thread.opcode := cb_opcode.Checked;
    save_disassembly_thread.comment := cb_comment.Checked;
    save_disassembly_thread.startaddress := startaddress;
    save_disassembly_thread.stop_address := stop_address;
    save_disassembly_thread.filename := savedialog1.FileName;
    save_disassembly_thread.copymode := fcopymode;

    save_disassembly_thread.form := self;

    progressbar1.Min := 0;
    progressbar1.Max := 1000;
    progressbar1.Position := 0;
    if not progressbar1.Visible then progressbar1.Visible := True;

    save_disassembly_thread.progressbar := progressbar1;

    if fcopymode then
      button1.Caption := rs_stop_copying
    else
      button1.Caption := rs_stop_saving;

    save_disassembly_thread.start;

  end;
end;

procedure tfrm_savedisassembly.act_cancel_execute(Sender: TObject);
begin
  Close;
end;

procedure tfrm_savedisassembly.FormDestroy(Sender: TObject);
begin
  if save_disassembly_thread <> nil then
  begin
    save_disassembly_thread.Terminate;
    save_disassembly_thread.WaitFor;
    FreeAndNil(save_disassembly_thread);
  end;
end;

procedure tfrm_savedisassembly.FormShow(Sender: TObject);
begin
  if processhandler.is64bit then
  begin

    if (edit1.Text = '') or (edit2.Text = '') then
    begin
      edit2.Text := '7FFFFFFFFFFFFFFF';
      edit1.Text := '0000000000000000';
    end;
  end
  else
  begin

    if (edit1.Text = '') or (edit2.Text = '') then
    begin
      edit2.Text := '7FFFFFFF';
      edit1.Text := '00000000';
    end;
  end;
  edit1.Constraints.MinWidth := canvas.GetTextWidth('XXXXXXXXXXXXXXXX');
  edit2.Constraints.MinWidth := edit1.Constraints.MinWidth;
end;

procedure tfrm_savedisassembly.wait_till_done;
begin
  if save_disassembly_thread <> nil then
    save_disassembly_thread.WaitFor;
end;

initialization
  {$i savedisassemblyfrm.lrs}

end.
