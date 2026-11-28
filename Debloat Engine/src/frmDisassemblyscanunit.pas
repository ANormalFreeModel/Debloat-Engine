unit frmDisassemblyscanunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, disassembler,{$ifndef net}NewKernelHandler,{$endif}CEFuncProc, ExtCtrls, StdCtrls,
  ComCtrls, LResources, LCLProc, Menus, strutils, OldRegExpr, RegExpr, Clipbrd, betterControls;

type
  t_assembly_scan_result_found_event = procedure(address: ptruint; s: string) of object;
  tfrm_disassemblyscan = class;

  t_disassemblerthread = class(tthread)
  private
    found_address: ptruint;
    foundline: string;
    disassembler: t_disassembler;
    function check_address(x: ptruint): ptruint;
  public
    currentaddress: ptrUint;
    startaddress: ptrUint;
    stop_address: ptruint;
    regexpressions: array of TRegExpr;
    ownerform: tfrm_disassemblyscan;
    procedure Execute; override;
    procedure found_one;
    constructor Create(suspended: boolean);
    destructor Destroy; override;
  end;

  tfrm_disassemblyscan = class(TForm)
    btnCancel: TButton;
    as_image_list: TImageList;
    ListBox1: TListBox;
    Label1: TLabel;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    Panel1: TPanel;
    PopupMenu1: TPopupMenu;
    ProgressBar1: TProgressBar;
    Timer1: TTimer;
    procedure MenuItem1Click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure btn_cancel_click(Sender: TObject);
    procedure list_box1_dbl_click(Sender: TObject);
  private
    Disassemblerthread: t_disassemblerthread;
    f_strings_to_find: TStrings;
    f_on_result_found: t_assembly_scan_result_found_event;
    f_on_scan_done: TNotifyEvent;
    procedure set_strings_to_find(s: TStrings);
    procedure result_found(address: ptruint; s: string);
  public
    startaddress: ptrUint;
    stop_address: ptruint;
    property stringstofind: TStrings read f_strings_to_find write set_strings_to_find;
    property on_result_found: t_assembly_scan_result_found_event
      read f_on_result_found write f_on_result_found;
    property on_scan_done: TNotifyEvent read f_on_scan_done write f_on_scan_done;
  end;

implementation

uses MemoryBrowserFormUnit, ProcessHandlerUnit;

resourcestring
  rs_done = 'Done';
  rs_ds_scan_error = 'scan error';
  rs_ds_close = 'Close';

procedure t_disassemblerthread.found_one;
begin
  ownerform.result_found(found_address, foundline);
end;

constructor t_disassemblerthread.Create(suspended: boolean);
begin
  inherited Create(suspended);

  disassembler := t_disassembler.Create;
  disassembler.aggressivealignment := True;
end;

destructor t_disassemblerthread.Destroy;
var
  i: integer;
begin
  if disassembler <> nil then
    FreeAndNil(disassembler);

  for i := 0 to length(regexpressions) - 1 do
    if regexpressions[i] <> nil then
      regexpressions[i].Free;

  inherited Destroy;
end;

function t_disassemblerthread.check_address(x: ptruint): PtrUInt;
var
  ok: boolean;
  d: string;
  y: string;

  ignore: string;
  opcode: string;

  i, j: integer;
  matchpos, offset: integer;
  address: ptruint;
begin
  Result := 0;
  address := x;
  for i := 0 to length(regexpressions) - 1 do
  begin

    d := uppercase(disassembler.disassemble(x, y));

    split_disassembled_string(d, False, ignore, ignore, opcode, ignore);

    if i = 0 then
    begin
      foundline := d;
      Result := x;
    end;

    d := d + '  ';
    matchpos := 0;
    offset := 1;

    ok := regexpressions[i].Exec(opcode);

    if (not ok) or (regexpressions[i].MatchPos[0] = 0) then exit;

  end;

  found_address := address;
  synchronize(found_one);
end;

procedure t_disassemblerthread.Execute;
var
  x: ptrUint;
  i, j: ptrUint;
  br: ptrUint;
  d, y: string;
  found: boolean;

  maxaddress: ptruint;
begin
  try
    x := startaddress;
    currentaddress := x;
    maxaddress := currentaddress;

    while (not terminated) and (maxaddress <= x) and (currentaddress < stop_address) do
    begin
      maxaddress := currentaddress;

      currentaddress := x;
      if (x mod 4096) = 0 then
      begin
        i := 0;
        if not readprocessmemory(processhandle, pointer(x), @i, processhandler.pointersize, br) then
        begin
          Inc(x, 4096);
          continue;
        end;
      end;

      x := check_address(x);

    end;
  except
    on e: Exception do
      messagebox(0, PChar(e.message), PChar(rs_ds_scan_error), 0);
  end;
end;

procedure tfrm_disassemblyscan.Timer1Timer(Sender: TObject);
begin
  if disassemblerthread <> nil then
  begin
    if not disassemblerthread.Finished then
    begin
      label1.Caption := inttohex(disassemblerthread.currentaddress, 8);

      if Disassemblerthread.stop_address > disassemblerthread.startaddress then
        progressbar1.Position := trunc(
          (disassemblerthread.currentaddress - disassemblerthread.startaddress) /
          (Disassemblerthread.stop_address - disassemblerthread.startaddress) * 100);
    end
    else
    begin
      label1.Caption := rs_done;
      progressbar1.Position := 100;
      if assigned(f_on_scan_done) then
        f_on_scan_done(self);
    end;
  end;
end;

procedure tfrm_disassemblyscan.MenuItem1Click(Sender: TObject);
begin
  listbox1.OnDblClick(listbox1);
end;

procedure tfrm_disassemblyscan.MenuItem2Click(Sender: TObject);
var
  i: integer;
  sl: TStringList;
begin
  sl := TStringList.Create;

  for i := 0 to listbox1.Items.Count - 1 do
    if listbox1.Selected[i] then
      sl.add(listbox1.items[i]);

  clipboard.AsText := sl.Text;
  sl.Free;
end;

procedure tfrm_disassemblyscan.panel1_resize(Sender: TObject);
begin
  btnCancel.top := panel1.Height - btnCancel.clientheight - 2;
end;

procedure tfrm_disassemblyscan.result_found(address: ptruint; s: string);
begin
  ListBox1.Items.Add(s);
  if assigned(f_on_result_found) then
    f_on_result_found(address, s);
end;

procedure tfrm_disassemblyscan.FormShow(Sender: TObject);
var
  i, j: integer;
  c: integer;
  s: string;
begin

  disassemblerthread := t_disassemblerthread.Create(True);

  i := 0;
  while i < stringstofind.Count do
  begin
    if trim(stringstofind[i]) = '' then
      stringstofind.Delete(i)
    else
    begin
      s := escape_string_for_reg_ex(stringstofind[i]);
      s := StringReplace(s, '\*', '.*', [rfReplaceAll]);
      s := StringReplace(s, '\^', '^', [rfReplaceAll]);
      s := StringReplace(s, '\$', '$', [rfReplaceAll]);
      s := StringReplace(s, '\?', '.', [rfReplaceAll]);
      stringstofind[i] := s;
      Inc(i);
    end;
  end;

  setlength(disassemblerthread.regexpressions, stringstofind.Count);
  for i := 0 to length(Disassemblerthread.regexpressions) - 1 do
    Disassemblerthread.regexpressions[i] := nil;

  try
    for i := 0 to length(disassemblerthread.regexpressions) - 1 do
    begin
      s := stringstofind[i];
      disassemblerthread.regexpressions[i] := TRegExpr.Create;
      disassemblerthread.regexpressions[i].Expression := stringstofind[i];
      disassemblerthread.regexpressions[i].ModifierI := True;
    end;
  except
    on e: Exception do
    begin
      disassemblerthread.Free;
      disassemblerthread := nil;
      raise Exception.Create(e.message);
    end;
  end;

  disassemblerthread.startaddress := startaddress;
  disassemblerthread.stop_address := stop_address;

  disassemblerthread.ownerform := self;
  disassemblerthread.start;
end;

procedure tfrm_disassemblyscan.FormDestroy(Sender: TObject);
begin
  if disassemblerthread <> nil then
  begin
    disassemblerthread.Terminate;
    disassemblerthread.WaitFor;
    disassemblerthread.Free;
    disassemblerthread := nil;
  end;

  if f_strings_to_find <> nil then
    FreeAndNil(f_strings_to_find);
end;

procedure tfrm_disassemblyscan.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_disassemblyscan.btn_cancel_click(Sender: TObject);
begin
  if disassemblerthread <> nil then
  begin
    disassemblerthread.Terminate;
    disassemblerthread.WaitFor;
    disassemblerthread.Free;
    disassemblerthread := nil;

    btnCancel.Caption := rs_ds_close;
  end else
    Close;

end;

procedure tfrm_disassemblyscan.list_box1_dbl_click(Sender: TObject);
var
  x: ptrUint;
  err: integer;
  s: string;
begin
  if listbox1.ItemIndex <> -1 then
  begin
    s := listbox1.Items[listbox1.ItemIndex];
    s := copy(s, 1, pos('-', s) - 2);
    val('$' + s, x, err);
    memory_browser.disassemblerview.selected_address := x;
  end;
end;

procedure tfrm_disassemblyscan.set_strings_to_find(s: TStrings);
begin
  if f_strings_to_find = nil then
    f_strings_to_find := TStringList.Create;

  f_strings_to_find.Assign(s);
end;

initialization
  {$i frmDisassemblyscanunit.lrs}

end.
