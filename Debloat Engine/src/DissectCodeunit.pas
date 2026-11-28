unit DissectCodeunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ComCtrls, ExtCtrls, DissectCodeThread, CEFuncProc,
  symbolhandler, LResources, Menus, frmReferencedStringsUnit, newkernelhandler,
  MemFuncs, commonTypeDefs, ProcessHandlerUnit, betterControls;

type
  t_on_done_dissect = (od_do_nothing, od_open_refered_string_list, od_open_refered_functions_list);

type

  tfrm_dissect_code = class(TForm)
    edt_custom_range_start: TEdit;
    edt_custom_range_stop: TEdit;
    Label10: TLabel;
    Label8: TLabel;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    OpenDialog1: TOpenDialog;
    ProgressBar1: TProgressBar;
    SaveDialog1: TSaveDialog;
    Timer1: TTimer;
    Panel1: TPanel;
    lb_module_list: TListBox;
    Panel2: TPanel;
    Label2: TLabel;
    Label3: TLabel;
    Panel3: TPanel;
    Label6: TLabel;
    Label7: TLabel;
    btn_start: TButton;
    cb_include_system_modules: TCheckBox;
    Label4: TLabel;
    lbl_string_ref: TLabel;
    Label5: TLabel;
    lbl_conditional_jumps: TLabel;
    Label9: TLabel;
    lbl_un_conditional_jumps: TLabel;
    Label11: TLabel;
    lbl_calls: TLabel;
    Label1: TLabel;
    lbl_max_offset: TLabel;
    procedure btn_start_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure menu_item3_click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure cb_includesystem_modules_click(Sender: TObject);
  private
    starttime: dword;
    procedure clean_module_list;
    procedure fill_module_list(with_system_modules: boolean);
  public
    ondone: t_on_done_dissect;

  end;

var
  frm_dissect_code: tfrm_dissect_code;

implementation

uses frmReferencedFunctionsUnit, PEInfounit;

resourcestring
  rs_stop = 'Stop';
  rs_start = 'Start';
  rs_please_select_something_to_scan = 'Please select something to scan or enter a custom range';
  rs_done = 'done';
  rs_dissect_data_loaded = 'Dissect data loaded';

procedure tfrm_dissect_code.btn_start_click(Sender: TObject);
var
  start, stop: PtrUInt;
  tempregions: t_memory_regions;
  i, j: integer;
  temp: tmemoryregion;
  h, m, s, ms: word;
  n: integer;
  flipped: boolean;

  custom_range_start: ptruint;
  custom_range_stop: ptruint;
  has_custom_range: boolean = False;
begin
  if btn_start.Caption = rs_stop then
  begin
    timer1.Enabled := False;
    if dissectcode <> nil then
    begin
      dissectcode.cancelscan;
      dissectcode.Clear;
    end;
    Timer1Timer(timer1);

    btn_start.Caption := rs_start;

    exit;
  end;

  if (trim(edt_custom_range_start.Text) <> '') and (trim(edt_custom_range_stop.Text) <> '') then
  begin
    custom_range_start := symhandler.get_address_from_name(edt_custom_range_start.Text);
    custom_range_stop := symhandler.get_address_from_name(edt_custom_range_stop.Text);

    has_custom_range := True;
  end;

  if (lb_module_list.SelCount = 0) and (not has_custom_range) then
    raise Exception.Create(rs_please_select_something_to_scan);

  if dissectcode = nil then
    dissectcode := t_dissect_code_thread.Create(False);

  dissectcode.Clear;

  setlength(dissectcode.memoryregion, 0);

  if has_custom_range then
  begin
    getexecutablememoryregionsfromregion(custom_range_start, custom_range_stop, tempregions);
    setlength(dissectcode.memoryregion, length(dissectcode.memoryregion) + length(tempregions));

    for i := 0 to length(tempregions) - 1 do
    begin
      if tempregions[i].BaseAddress < custom_range_start then
      begin
        Dec(tempregions[i].MemorySize, custom_range_start - tempregions[i].BaseAddress);
        tempregions[i].BaseAddress := custom_range_start;
      end;

      if (tempregions[i].BaseAddress + tempregions[i].MemorySize) > custom_range_stop then
        tempregions[i].MemorySize := custom_range_stop - tempregions[i].BaseAddress;

      dissectcode.memoryregion[length(dissectcode.memoryregion) - length(tempregions) + i] :=
        tempregions[i];
    end;
  end;

  for i := 0 to lb_module_list.items.Count - 1 do
  begin
    if lb_module_list.Selected[i] then
    begin
      getexecutablememoryregionsfromregion(tmoduledata(lb_module_list.Items.Objects[i]).moduleaddress, tmoduledata(lb_module_list.Items.Objects[i]).moduleaddress +
        tmoduledata(lb_module_list.Items.Objects[i]).modulesize, tempregions);
      setlength(dissectcode.memoryregion, length(dissectcode.memoryregion) + length(tempregions));

      for j := 0 to length(tempregions) - 1 do
        dissectcode.memoryregion[length(dissectcode.memoryregion) - length(tempregions) + j] :=
          tempregions[j];
    end;
  end;

  n := length(dissectcode.memoryregion);
  for i := 0 to n - 1 do
  begin
    flipped := False;
    for j := 0 to n - 2 - i do
    begin
      if dissectcode.memoryregion[j + 1].BaseAddress < dissectcode.memoryregion[j].BaseAddress then
      begin
        temp := dissectcode.memoryregion[j + 1];
        dissectcode.memoryregion[j + 1] := dissectcode.memoryregion[j];
        dissectcode.memoryregion[j] := temp;
        flipped := True;
      end;
    end;

    if not flipped then break;
  end;

  btn_start.Caption := rs_stop;
  timer1.Enabled := True;

  starttime := gettickcount;

  dissectcode.dowork;

end;

procedure tfrm_dissect_code.FormCreate(Sender: TObject);
begin
  btn_start.Caption := rs_start;

  if load_form_position(self) then
    autosize := False;
end;

procedure tfrm_dissect_code.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_dissect_code.MenuItem2Click(Sender: TObject);
begin
  if opendialog1.Execute then
  begin
    if dissectcode = nil then
      dissectcode := t_dissect_code_thread.Create(False);

    dissectcode.loadFromFile(opendialog1.filename);

    lbl_string_ref.Caption := IntToStr(dissectcode.nrofstring);
    lbl_conditional_jumps.Caption := IntToStr(dissectcode.nrofconditionaljumps);
    lbl_un_conditional_jumps.Caption := IntToStr(dissectcode.nrofunconditionaljumps);
    lbl_calls.Caption := IntToStr(dissectcode.nrofcalls);
    lbl_max_offset.Caption := IntToStr(dissectcode.maxoffset);

    ShowMessage(rs_dissect_data_loaded);
  end;
end;

procedure tfrm_dissect_code.menu_item3_click(Sender: TObject);
begin
  if savedialog1.Execute then
  begin
    if dissectcode = nil then
      dissectcode := t_dissect_code_thread.Create(False);

    dissectcode.saveTofile(savedialog1.filename);
  end;
end;

procedure tfrm_dissect_code.Timer1Timer(Sender: TObject);
var
  h, m, s, ms: word;
  currenttime: int64;

  x: double;
begin
  currenttime := gettickcount;
  currenttime := currenttime - starttime;

  x := dissectcode.totalread / currenttime;
  if x = 0 then beep;

  x := (dissectcode.totalmemory - dissectcode.totalread) / x;
  currenttime := trunc(x);

  ms := currenttime mod 1000;
  currenttime := currenttime div 1000;
  s := currenttime mod 60;
  currenttime := currenttime div 60;
  m := currenttime mod 60;
  currenttime := currenttime div 60;
  h := currenttime;
  label7.Caption := format('%.2d:%.2d:%.2d', [h, m, s]);

  lbl_string_ref.Caption := IntToStr(dissectcode.nrofstring);
  lbl_conditional_jumps.Caption := IntToStr(dissectcode.nrofconditionaljumps);
  lbl_un_conditional_jumps.Caption := IntToStr(dissectcode.nrofunconditionaljumps);
  lbl_calls.Caption := IntToStr(dissectcode.nrofcalls);
  lbl_max_offset.Caption := IntToStr(dissectcode.maxoffset);

  progressbar1.position := dissectcode.percentagedone;

  progressbar1.Hint := inttohex(dissectcode.currentaddress, 8);
  if dissectcode.done then
  begin
    timer1.Enabled := False;
    btn_start.Caption := rs_start;
    ProgressBar1.Position := 0;
    label7.Caption := rs_done;

    if ondone = od_open_refered_string_list then
    begin
      Close;
      if frm_referenced_strings = nil then
        frm_referenced_strings := tfrm_referenced_strings.Create(self);

      frm_referenced_strings.Show;
    end;

    if ondone = od_open_refered_functions_list then
    begin
      Close;
      if frm_referenced_functions = nil then
        frm_referenced_functions := tfrm_referenced_functions.Create(self);

      frm_referenced_functions.Show;
    end;

    ondone := od_do_nothing;
  end;
end;

procedure tfrm_dissect_code.FormClose(Sender: TObject; var Action: TCloseAction);
var
  i: integer;
begin
  autosize := False;
  clean_module_list;

end;

procedure tfrm_dissect_code.clean_module_list;
begin
  cefuncproc.clean_module_list(lb_module_list.items);
end;

procedure tfrm_dissect_code.fill_module_list(with_system_modules: boolean);
var
  i: integer;
  md: tmoduledata;

  buf: array [0..4096] of byte;
  x: ptruint;

  base: ptruint;
  codebase: ptruint;
  codesize: integer;
begin
  cefuncproc.get_module_list(lb_module_list.Items, with_system_modules);

  for i := 0 to lb_module_list.Count - 1 do
  begin
    md := tmoduledata(lb_module_list.Items.Objects[i]);
    base := md.moduleaddress;

    if ReadProcessMemory(processhandle, pointer(base), @buf[0], 4096, x) then
    begin
      codebase := peinfo_getcodebase(@buf[0], 4096);
      codesize := peinfo_getcodesize(@buf[0], 4096);

      if (codebase > 0) and (codesize > 0) then
      begin
        md.moduleaddress := base + codebase;
        md.modulesize := codesize;
      end;
    end;
  end;

end;

procedure tfrm_dissect_code.FormShow(Sender: TObject);
begin
  fill_module_list(cb_include_system_modules.Checked);

  if (lb_module_list.Count > 0) and (trim(edt_custom_range_start.Text) = '') and
    (trim(edt_custom_range_stop.Text) = '') then
  begin
    lb_module_list.ItemIndex := 0;
    lb_module_list.Selected[0] := True;
  end;

  if autosize then
  begin
    autosize := False;
    if panel1.clientwidth < label3.Width then
      Width := Width + (label3.Width - panel1.clientwidth);

    if panel3.Height < (edt_custom_range_stop.Top + edt_custom_range_stop.Height + 3) then
      Height := Height + (edt_custom_range_stop.Top + edt_custom_range_stop.Height + 3) - panel3.Height;
  end;

end;

procedure tfrm_dissect_code.cb_includesystem_modules_click(Sender: TObject);
begin
  fill_module_list(cb_include_system_modules.Checked);
end;

initialization
  {$i DissectCodeunit.lrs}

end.
