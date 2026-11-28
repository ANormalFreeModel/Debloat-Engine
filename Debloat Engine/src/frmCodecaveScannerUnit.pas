unit frmCodecaveScannerUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ComCtrls,{$ifndef net}NewKernelHandler,{$endif}CEFuncProc,
  ExtCtrls, Menus, Clipbrd, LResources, commonTypeDefs, symbolhandler, betterControls;

type
  t_code_cave_scanner = class(tthread)
  private
    found: qword;
    progress: integer;
    curraddr: qword;
    procedure updatelabel;
    procedure updateprogressbar;
    procedure done;
    procedure found_one;
  public
    startaddress: ptrUint;
    stop_address: ptrUint;
    size: qword;
    alsonx: boolean;
    procedure Execute; override;
  end;

type

  tfrm_codecave_scanner = class(TForm)
    btn_start: TButton;
    editSize: TEdit;
    edit_start: TEdit;
    edit_stop: TEdit;
    sfc_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    lb_codecave_list: TListBox;
    Panel1: TPanel;
    Panel2: TPanel;
    cb_no_execute: TCheckBox;
    Panel3: TPanel;
    ProgressBar1: TProgressBar;
    PopupMenu1: TPopupMenu;
    Copytoclipboard1: TMenuItem;
    procedure btn_start_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);
    procedure lb_codecave_list_dbl_click(Sender: TObject);
    procedure copytoclipboard1_click(Sender: TObject);
  private
  public
    codecavescanner: t_code_cave_scanner;
  end;

var
  frm_codecave_scanner: tfrm_codecave_scanner;

implementation

uses MainUnit2, MemoryBrowserFormUnit, ProcessHandlerUnit, Globals, Parsers,
  DPIHelper, Math;

resourcestring
  rs_please_provide_a_valid_start_address = 'Please provide a valid start address';
  rs_please_provide_a_valid_stop_address = 'Please provide a valid stop address';
  rs_please_tell_me_you_don_t_need_a_code_cave_this_small =
    'Please tell me you don''t need a code cave this small!!!';
  rs_please_provide_a_valid_size_for_the_wanted_code_cave =
    'Please provide a valid size for the wanted code cave';
  rs_closing_this_window_will_also_stop_the_scanner_are_you_sure =
    'Closing this window will also stop the scanner. Are you sure?';

procedure t_code_cave_scanner.updatelabel;
begin
  if frm_codecave_scanner <> nil then
    frm_codecave_scanner.Label4.Caption := inttohex(curraddr, 8);
end;

procedure t_code_cave_scanner.updateprogressbar;
begin
  if frm_codecave_scanner <> nil then
    frm_codecave_scanner.ProgressBar1.Position := progress;
end;

procedure t_code_cave_scanner.found_one;
begin
  if frm_codecave_scanner <> nil then
  begin
    frm_codecave_scanner.lb_codecave_list.Items.Add(IntToHex(found, 8));
    if frm_codecave_scanner.lb_codecave_list.Items.Count > 30000 then terminate;
  end;
end;

procedure t_code_cave_scanner.done;
begin
  if frm_codecave_scanner <> nil then
  begin
    frm_codecave_scanner.btn_start.Caption := strStart;
    frm_codecave_scanner.codecavescanner := nil;
    frm_codecave_scanner.progressbar1.Position := 0;
    frm_codecave_scanner.Label4.Caption := '';
  end;
end;

procedure t_code_cave_scanner.Execute;
var
  mbi: _MEMORY_BASIC_INFORMATION;
  currentpos: ptrUint;
  a: boolean;
  i, j: integer;
  x: ptrUint;
  memoryregion: array of tmemoryregion;
  currentbyte: byte;
  bytecount: dword;
  buf: array of byte;
begin

  freeonterminate := True;

  try

    currentpos := startaddress;
    setlength(buf, buffersize);

    while (not terminated) and (currentpos < stop_address) do
    begin
      progress := trunc(currentpos / stop_address * 1000);
      curraddr := currentpos;
      synchronize(updateprogressbar);
      synchronize(updatelabel);

      virtualqueryEx(processhandle, pointer(currentpos), mbi, sizeof(mbi));

      if alsonx then
        a := (mbi.Protect and (PAGE_EXECUTE or PAGE_EXECUTE_READ or PAGE_EXECUTE_READWRITE or
          PAGE_EXECUTE_WRITECOPY or PAGE_READONLY or PAGE_READWRITE)) > 0
      else
        a := (mbi.Protect and (PAGE_EXECUTE or PAGE_EXECUTE_READ or PAGE_EXECUTE_READWRITE or
          PAGE_EXECUTE_WRITECOPY)) > 0;

      if not a then
      begin
        Inc(currentpos, mbi.RegionSize);
        continue;
      end;

      x := mbi.RegionSize;
      setlength(memoryregion, 1 + (x div buffersize));
      i := 0;
      while x > 0 do
      begin
        memoryregion[i].BaseAddress := ptrUint(mbi.BaseAddress) + i * buffersize;
        if x < buffersize then
          memoryregion[i].MemorySize := x
        else
          memoryregion[i].MemorySize := buffersize;

        if i > 0 then memoryregion[i].IsChild := True;

        Dec(x, memoryregion[i].MemorySize);
        Inc(i);
      end;

      currentbyte := 0;
      bytecount := 0;
      i := 0;

      while (not terminated) and (i < length(memoryregion)) do
      begin
        progress := trunc(memoryregion[i].BaseAddress / stop_address * 1000);
        curraddr := memoryregion[i].BaseAddress;
        synchronize(updateprogressbar);
        synchronize(updatelabel);

        if ReadProcessmemory(processhandle, pointer(memoryregion[i].BaseAddress),
          @buf[0], memoryregion[i].MemorySize, x) then
        begin

          for j := 0 to memoryregion[i].MemorySize - 1 do
          begin
            if buf[j] = currentbyte then
              Inc(bytecount)
            else
            begin
              currentbyte := buf[j];
              bytecount := 1;
            end;

            if bytecount = size then
            begin
              found := memoryregion[i].BaseAddress + j - bytecount + 1;
              synchronize(found_one);
            end;
          end;
        end;

        Inc(i);
      end;

      Inc(currentpos, mbi.RegionSize);
    end;

  finally
    synchronize(done);
  end;
end;

procedure tfrm_codecave_scanner.btn_start_click(Sender: TObject);
var
  startaddress, stop_address: ptrUint;
  bytelength: Qword;
begin
  if codecavescanner = nil then
  begin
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

    try
      bytelength := str_to_q_word_ex('$' + editsize.Text);
      if bytelength < 3 then raise Exception.Create(
          rs_please_tell_me_you_don_t_need_a_code_cave_this_small);
    except
      raise Exception.Create(rs_please_provide_a_valid_size_for_the_wanted_code_cave);
    end;

    if startaddress > stop_address then
    begin
      startaddress := startaddress xor stop_address;
      stop_address := stop_address xor startaddress;
      startaddress := startaddress xor stop_address;
    end;

    codecavescanner := t_code_cave_scanner.Create(True);
    codecavescanner.startaddress := startaddress;
    codecavescanner.stop_address := stop_address;
    codecavescanner.size := bytelength;

    if not processhandler.is64bit then
      codecavescanner.AlsoNX := cb_no_execute.Checked
    else
      codecavescanner.AlsoNX := False;

    progressbar1.Min := 0;
    progressbar1.Max := 1000;
    progressbar1.Position := 0;
    btn_start.Caption := str_stop;
    lb_codecave_list.Clear;
    codecavescanner.start;
  end else
  begin
    codecavescanner.terminate;
    codecavescanner := nil;
    progressbar1.Position := 0;
    btn_start.Caption := strStart;
  end;
end;

procedure tfrm_codecave_scanner.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if codecavescanner <> nil then
    codecavescanner.Terminate;

  codecavescanner := nil;
end;

procedure tfrm_codecave_scanner.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  if codecavescanner <> nil then
    canclose := messagedlg(rs_closing_this_window_will_also_stop_the_scanner_are_you_sure,
      mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure tfrm_codecave_scanner.FormShow(Sender: TObject);
var
  fh: integer;
  b: TBitmap;
  preferedwidth: integer;
begin
  fh := GetFontData(font.reference.Handle).Height;
  edit_start.font.Height := fh;
  edit_stop.font.Height := fh;
  editsize.font.Height := fh;

  if processhandler.is64bit then
  begin

    if (edit_stop.Text = '') or (edit_start.Text = '') then
    begin
      edit_stop.Text := '7FFFFFFFFFFFFFFF';
      edit_start.Text := '0000000000000000';
    end;
    cb_no_execute.Checked := False;
    cb_no_execute.Enabled := False;
    cb_no_execute.Visible := False;
  end
  else
  begin

    if (edit_stop.Text = '') or (edit_start.Text = '') then
    begin
      edit_stop.Text := '7FFFFFFF';
      edit_start.Text := '00000000';
    end;
  end;
  b := tbitmap.Create;
  b.canvas.Font := edit_start.font;

  edit_start.Constraints.MinWidth :=
    dpihelper.get_edit_box_margins(edit_start) + canvas.GetTextWidth(' XXXXXXXXXXXXXXXX ');
  edit_stop.Constraints.MinWidth := edit_start.Constraints.MinWidth;

  edit_start.Width := edit_start.Constraints.MinWidth;
  edit_stop.Width := edit_start.Constraints.MinWidth;

  editSize.Constraints.MinWidth := dpihelper.get_edit_box_margins(edit_start) +
    canvas.GetTextWidth(' XXXXX ');
  editSize.Width := editSize.Constraints.MinWidth;

  progressbar1.Height := ceil(progressbar1.Height * dpihelper.get_dpi_scale_factor);

  DoAutoSize;
  autosize := False;
  preferedwidth := canvas.GetTextWidth('XXXXXXXXXXXXXX - XXXXXX') + panel1.Width;
  if clientwidth < preferedwidth then
    clientwidth := preferedwidth;
end;

procedure tfrm_codecave_scanner.lb_codecave_list_dbl_click(Sender: TObject);
begin
  if lb_codecave_list.ItemIndex <> -1 then
    memory_browser.memoryaddress :=
      str_to_q_word_ex('$' + lb_codecave_list.Items[lb_codecave_list.ItemIndex]);

end;

procedure tfrm_codecave_scanner.copytoclipboard1_click(Sender: TObject);
var
  i: integer;
  s: string;
begin
  S := '';
  for i := 0 to lb_codecave_list.Count - 1 do
    if lb_codecave_list.Selected[i] then
      s := s + lb_codecave_list.Items[i] + #13#10;

  if s <> '' then
  begin
    s := copy(s, 1, length(s) - 2);
    Clipboard.SetTextBuf(PChar(s));
  end;

end;

initialization
  {$i frmCodecaveScannerUnit.lrs}

end.
