unit frmFindstaticsUnit;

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
  Dialogs, StdCtrls, ExtCtrls, ComCtrls, disassembler, CEFuncProc, NewKernelHandler,
  symbolhandler, LResources, commonTypeDefs, betterControls;

type
  t_staticlist = record
    s: ptrUint;
    isstruct: boolean;
    referencecount: dword;

  end;

type
  t_update_type = (AddEntry, UpdateEntry);

type
  t_staticscanner = class(TThread)
  private
    updatetype: t_update_type;
    updateline: integer;

    memoryregion: array of tmemoryregion;
    procedure UpdateList;
    procedure done;
  public
    filterstart: ptrUint;
    filterstop: ptrUint;
    startaddress: ptrUint;
    stop_address: ptrUint;
    onlyexecutable: boolean;
    progressbar: TProgressbar;
    procedure Execute; override;
  end;

type

  tfrm_find_statics = class(TForm)
    ProgressBar1: TProgressBar;
    Panel1: TPanel;
    Button1: TButton;
    Panel2: TPanel;
    CheckBox1: TCheckBox;
    Edit1: TEdit;
    Edit2: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Edit3: TEdit;
    Label6: TLabel;
    Edit4: TEdit;
    Panel3: TPanel;
    ListView1: TListView;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure list_view1_column_click(Sender: TObject; Column: TListColumn);
    procedure FormShow(Sender: TObject);
    procedure list_view1_compare(Sender: TObject; Item1, Item2: TListItem;
      Data: integer; var Compare: integer);
    procedure ListView1DblClick(Sender: TObject);
  private
    Staticscanner: t_staticscanner;
  public
  end;

var
  frm_find_statics: tfrm_find_statics;
  staticlist: array of t_staticlist;

  last_sorted_column: integer;
  Ascending: boolean;

implementation

uses MemoryBrowserFormUnit, ProcessHandlerUnit, Parsers;

resourcestring
  strScan = 'Scan';
  str_stop = 'Stop';
  str_stopping = 'Stopping...';
  rs_fs_struct_or_array = 'struct or array';
  rs_fs_unreadable_pointer = 'Unreadable pointer';

procedure t_staticscanner.UpdateList;
var
  x: tlistitem;
  i: integer;
  point: ptrUint;
  ar: ptrUint;
begin
  if updatetype = Addentry then
  begin
    i := length(staticlist) - 1;

    x := frm_find_statics.ListView1.Items.Add;
    x.Caption := IntToHex(staticlist[i].s, 8);
    if staticlist[i].isstruct then
      x.SubItems.Add(rs_fs_struct_or_array)
    else
    begin
      point := 0;
      if ReadProcessMemory(processhandle, pointer(staticlist[i].s), @point,
        processhandler.pointersize, ar) then
      begin
        x.SubItems.add(IntToHex(point, 8));
      end
      else
        x.SubItems.add(rs_fs_unreadable_pointer);
    end;

    x.SubItems.Add('1');
  end
  else
  begin

    x := frm_find_statics.ListView1.Items[updateline];
    if staticlist[updateline].isstruct then
      x.SubItems[0] := rs_fs_struct_or_array;

    x.SubItems[1] := IntToStr(staticlist[updateline].referencecount);
  end;
end;

procedure t_staticscanner.done;
begin
  progressbar.position := 0;
  frm_find_statics.Button1.Caption := strScan;
  frm_find_statics.staticscanner := nil;
end;

procedure t_staticscanner.Execute;
var
  oldpos, currentpos: ptrUint;
  i, j, k: integer;
  x, opcode: string;

  hexcount, hexstart: integer;
  isstruct: boolean;
  isstatic: boolean;
  _static: ptrUint;
  found: boolean;

  mbi: _MEMORY_BASIC_INFORMATION;

  oldshowsymbols: boolean;
  oldshowmodules: boolean;
  d: t_disassembler;
  s: string;
begin
  freeonterminate := True;

  currentpos := startaddress;
  i := 0;

  try
    d := t_disassembler.Create;
    d.showmodules := False;
    d.showsymbols := False;
    d.showsections := False;

    while (not terminated) and (currentpos <= stop_address) do
    begin
      virtualqueryEx(processhandle, pointer(currentpos), mbi, sizeof(mbi));
      if (mbi.State <> mem_commit) or
        ((onlyexecutable and ((mbi.AllocationProtect and (PAGE_EXECUTE or
        PAGE_EXECUTE_READ or PAGE_EXECUTE_READWRITE or PAGE_EXECUTE_WRITECOPY)) = 0)) or
        (not onlyexecutable)) then
      begin
        Inc(currentpos, mbi.RegionSize);

        Inc(i);
        i := i mod 40;
        if i = 0 then progressbar.position := (currentpos - startaddress);
        continue;
      end;

      oldpos := currentpos;

      opcode := d.disassemble(currentpos, x);

      j := pos('[', opcode);
      if j > 0 then
      begin

        x := copy(opcode, j + 1, pos(']', opcode) - j - 1);

        hexcount := 0;
        hexstart := -1;
        isstruct := False;
        isstatic := False;

        for j := 1 to length(x) do
          if x[j] in ['0'..'9', 'a'..'f', 'A'..'F'] then
          begin
            if hexstart = -1 then hexstart := j;
            Inc(hexcount);
            if hexcount >= 8 then
            begin

              s := '';
              for k := j to length(x) do
                if not (x[k] in ['0'..'9', 'a'..'f', 'A'..'F']) then
                  s := copy(x, hexstart, k - hexstart + 1);

              if s = '' then s := copy(x, hexstart, length(x) - hexstart + 1);

              _static := str_to_q_word_ex('$' + s);
              isstatic := True;
            end;
          end else
          begin
            hexcount := 0;
            hexstart := -1;
            isstruct := True;
          end;
      end;

      if isstatic and (_static >= filterstart) and (_static <= filterstop) then
      begin
        found := False;
        for j := 0 to length(staticlist) - 1 do
          if staticlist[j].s = _static then
          begin
            Inc(staticlist[j].referencecount);
            updatetype := updateEntry;
            updateline := j;
            synchronize(updatelist);

            found := True;
            break;
          end;

        if not found then
        begin

          k := length(staticlist);
          setlength(staticlist, k + 1);
          staticlist[k].s := _static;
          staticlist[k].isstruct := isstruct;
          staticlist[k].referencecount := 1;

          updatetype := addentry;
          synchronize(updatelist);
        end;
      end;

      Inc(i);
      i := i mod 40;
      if i = 0 then progressbar.position := (currentpos - startaddress);
    end;

  finally
    synchronize(done);

    d.Free;
  end;

end;

procedure tfrm_find_statics.FormClose(Sender: TObject; var Action: TCloseAction);
var
  i: integer;
begin
  if staticscanner <> nil then
  begin
    staticscanner.Terminate;
    staticscanner := nil;
  end else
  begin

    setlength(staticlist, 0);
  end;
end;

procedure tfrm_find_statics.FormCreate(Sender: TObject);
var
  ths: thandle;
  me32: MODULEENTRY32;
  x: pchar;
  First: boolean;
  diff: integer;
begin
  if processhandler.is64bit then
  begin
    diff := edit1.Width;
    edit1.MaxLength := 16;
    edit2.MaxLength := 16;
    edit3.MaxLength := 16;
    edit4.MaxLength := 16;

    edit1.Width := edit1.Width * 2;
    edit2.Width := edit1.Width;
    Edit3.Width := edit1.Width;
    Edit4.Width := edit1.Width;

    Edit3.Text := '0000000000000000';
    Edit4.Text := '7fffffffffffffff';

    Width := Width + diff;
    panel1.Width := panel1.Width + diff;
    button1.left := (panel1.clientwidth div 2) - (button1.Width div 2);
  end;

  ths := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE, processid);
  if ths <> 0 then
  begin
    try
      First := True;
      zeromemory(@me32, sizeof(me32));
      me32.dwSize := sizeof(me32);
      if module32first(ths, me32) then
      begin
        edit1.Text := inttohex(ptrUint(me32.modBaseAddr), 8);
        edit2.Text := inttohex(ptrUint(me32.modBaseAddr) + me32.modBaseSize, 8);
      end;
    finally
      closehandle(ths);
    end;
  end;

  last_sorted_column := -1;
  Ascending := True;
  button1.Caption := strScan;

end;

procedure tfrm_find_statics.Button1Click(Sender: TObject);
begin
  if button1.Caption = str_stopping then exit;

  if button1.Caption = str_stop then
  begin
    button1.Caption := str_stopping;
    staticscanner.Terminate;
    staticscanner := nil;
  end
  else
  begin
    listview1.Clear;
    setlength(staticlist, 0);

    staticscanner := t_staticscanner.Create(True);
    staticscanner.startaddress := str_to_q_word_ex('$' + edit1.Text);
    staticscanner.stop_address := str_to_q_word_ex('$' + edit2.Text);
    staticscanner.filterstart := str_to_q_word_ex('$' + edit3.Text);
    staticscanner.filterstop := str_to_q_word_ex('$' + edit4.Text);

    staticscanner.progressbar := progressbar1;
    button1.Caption := str_stop;

    progressbar1.Max := staticscanner.stop_address - staticscanner.startaddress;

    staticscanner.onlyexecutable := checkbox1.Checked;

    staticscanner.start;
  end;

end;

procedure tfrm_find_statics.list_view1_column_click(Sender: TObject; Column: TListColumn);
var
  i: integer;
begin

  if staticscanner <> nil then exit;

  if Column.Index = last_sorted_column then
    Ascending := not Ascending
  else
    last_sorted_column := Column.Index;

  TListView(Sender).SortColumn := column.index;
end;

procedure tfrm_find_statics.FormShow(Sender: TObject);
var
  diff: integer;
begin
  listview1.Clear;

  if processhandler.is64Bit then
  begin
    edit1.Constraints.MinWidth := canvas.TextWidth('DDDDDDDDDDDDDDDD') + 4;
  end;

end;

procedure tfrm_find_statics.list_view1_compare(Sender: TObject; Item1, Item2: TListItem;
  Data: integer; var Compare: integer);
begin
  case Data of
    0: Compare := AnsiCompareText(Item1.Caption, Item2.Caption);
    1: Compare := AnsiCompareText(Item1.SubItems[0], Item2.SubItems[0]);
    2: Compare := str_to_q_word_ex(Item1.SubItems[1]) - str_to_q_word_ex(Item2.SubItems[1]);
  end;

  if not Ascending then
    Compare := -Compare;
end;

procedure tfrm_find_statics.ListView1DblClick(Sender: TObject);
begin
  if listview1.Selected <> nil then
    memory_browser.memoryaddress := str_to_q_word_ex('$' + listview1.selected.Caption);
end;

initialization
  {$i frmFindstaticsUnit.lrs}

end.
