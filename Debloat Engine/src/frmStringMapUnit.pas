unit frmStringMapUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, Math, ComCtrls, ExtCtrls, StdCtrls, maps, Menus, cefuncproc,
  MemFuncs, NewKernelHandler, AvgLvlTree, bigmemallochandler, symbolhandler,
  oldRegExpr, commonTypeDefs, LCLIntf, LCLType, betterControls;

type

  Pstringdata = ^t_string_data;

  t_string_data = record
    address: ptruint;
    stringsize: integer;
    unicode: boolean;
    previous: PStringData;
    Next: PStringdata;
  end;

  t_string_scan = class(tthread)
  private
    f: tfilestream;
    regex: TREGExprEngine;
    muststartwithregex: boolean;
    progressbar: TProgressBar;
    stringtree: TAvgLvlTree;
    bma: t_big_memory_alloc_handler;
    procedure AddString(address: ptruint; size: integer; unicode: boolean);

    procedure docleanup;
  public
    procedure Execute; override;
    constructor Create(suspended: boolean; progressbar: TProgressbar;
      stringtree: TAvgLvlTree; bma: t_big_memory_alloc_handler; regex: TREGExprEngine;
      muststartwithregex: boolean; filename: string);
  end;

  tfrm_string_map = class(TForm)
    btn_free: TButton;
    btn_scan: TButton;
    btn_show_list: TButton;
    cb_reg_exp: TCheckBox;
    cb_case_sensitive: TCheckBox;
    cb_must_be_start: TCheckBox;
    cb_save_to_disk: TCheckBox;
    edt_reg_exp: TEdit;
    find_dialog1: TFindDialog;
    sm_image_list: TImageList;
    lbl_string_count: TLabel;
    ListView1: TListView;
    mi_find: TMenuItem;
    mi_next: TMenuItem;
    Panel1: TPanel;
    Panel2: TPanel;
    pm_string_list: TPopupMenu;
    ProgressBar1: TProgressBar;
    SaveDialog1: TSaveDialog;
    procedure btn_scan_click(Sender: TObject);
    procedure btn_free_click(Sender: TObject);
    procedure btn_show_list_click(Sender: TObject);
    procedure cb_reg_exp_change(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure ListView1DblClick(Sender: TObject);
    procedure mi_find_click(Sender: TObject);
    procedure mi_next_click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
  private

    bma: t_big_memory_alloc_handler;
    isfillinglist: boolean;
    regex: TRegExprEngine;
  public
    scanner: t_string_scan;
    stringtree: TAvgLvlTree;

    procedure dosearch;
    function treecompare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
    procedure cleanup;
    function isString(address: ptruint): boolean;
    function getString(address: ptruint): PStringData;
    function find_nearest_string(address: ptruint): PStringData;
  end;

var
  frm_string_map: tfrm_string_map;

implementation

uses MemoryBrowserFormUnit, ProcessHandlerUnit;

resourcestring
  rs_stop = 'Stop';
  rs_generate_string_map = 'Generate string map';
  rs_stringcount = 'Stringcount: %s';
  rs_btn_show_list = '<<Show list';
  rs_no_readable_memory_found = 'No readable memory found';
  rsError = 'Error=';
  rs_unhandled_t_string_scan_crash = 'Unhandled TStringScan crash';
  rs_generate_reg_expr_engine_failed = 'GenerateRegExprEngine failed';

procedure t_string_scan.docleanup;
begin
  if frm_string_map <> nil then
  begin
    progressbar.Position := 0;

    with frm_string_map do
    begin
      btn_scan.Caption := rs_generate_string_map;
      lbl_string_count.Caption := Format(rs_stringcount, [IntToStr(stringtree.Count)]);
      btn_free.Enabled := True;
    end;
  end;

end;

procedure t_string_scan.AddString(address: ptruint; size: integer; unicode: boolean);
var
  e: Pstringdata;
  n: TAvgLvlTreeNode;
  prev, Next: TAvgLvlTreeNode;

  s: pchar;
  ws: pwidechar;
  x: dword;
begin
  if size > 1024 then exit;
  if symhandler.in_system_module(address) then exit;

  e := bma.alloc(sizeof(t_string_data));
  e.address := address;
  e.stringsize := size;
  e.unicode := unicode;

  n := stringtree.Add(e);
  prev := stringtree.FindPrecessor(n);
  Next := stringtree.FindSuccessor(n);

  if prev = nil then
    e.previous := nil
  else
  begin
    e.previous := prev.Data;
    pstringdata(prev.Data).Next := e;
  end;

  if Next = nil then
    e.Next := nil
  else
  begin
    e.Next := Next.Data;
    pstringdata(Next.Data).previous := e;
  end;
end;

procedure t_string_scan.Execute;
var
  buf: PByteArray;
  maxbuf: uint64;
  address: ptruint;

  total: ptruint;
  totalhandled: ptruint;

  mr: t_memory_regions;
  i, j: integer;

  s: integer;
  currentbufsize: ptruint;
  currentpos: ptruint;
  x: ptruint;

  unicode: boolean;
  start: integer;

  str: string;
  index, len: integer;

  savetofile: boolean;
begin
  totalhandled := 0;

  try

    buf := nil;
    try
      setlength(mr, 0);
      total := getallmemoryregions(mr);
      if total > 0 then
      begin
        maxbuf := 0;
        for i := 0 to length(mr) - 1 do
        {$if FPC_FULLVERSION<30200}
          maxbuf := max(int64(mr[i].MemorySize), maxbuf);
        {$else}
          maxbuf:=max(mr[i].MemorySize, maxbuf);
        {$endif}

        if maxbuf = 0 then
          raise Exception.Create(rs_no_readable_memory_found);

        {$if FPC_FULLVERSION<30200}
        maxbuf := min(maxbuf, 512 * 1024);
        {$else}
        maxbuf:=min(maxbuf, qword(512*1024));
        {$endif}

        getmem(buf, maxbuf);

      end
      else
        raise Exception.Create(rs_no_readable_memory_found);

      for i := 0 to length(mr) - 1 do
      begin
        if terminated then break;

        currentpos := 0;
        while (not terminated) and (currentpos < mr[i].MemorySize) do
        begin
          unicode := False;
          s := mr[i].MemorySize;
          currentbufsize := 4096;
          if ReadProcessMemory(processhandle, pointer(mr[i].BaseAddress + currentpos)
            , buf, currentbufsize, x) then
          begin

            currentbufsize := x;

            start := -1;
            for j := 0 to currentbufsize - 2 do
            begin

              if (buf[j] in [$20..$7f]) or (unicode and (buf[j] = 0) and
                ((j <> 0) and (buf[j - 1] <> 0))) then
              begin

                if start = -1 then
                begin
                  start := j;
                  if buf[j + 1] = 0 then
                    unicode := True;
                end;
              end
              else
              begin
                if start <> -1 then
                begin

                  if ((not unicode) and (j - start > 4)) or (unicode and (j - start > 9)) then
                  begin

                    if regex <> nil then
                    begin
                      buf[j] := 0;

                      if unicode then
                      begin
                        buf[j - 1] := 0;
                        str := pwidechar(@buf[start]);
                      end
                      else
                        str := PChar(@buf[start]);

                      index := 0;
                      len := 0;
                      if RegExprPos(regex, PChar(str), index, len) then
                      begin
                        if (not muststartwithregex) or (muststartwithregex and (index = 0)) then
                        begin
                          AddString(mr[i].BaseAddress + currentpos + start, j - start, unicode);

                          if f <> nil then
                          begin
                            str := inttohex(mr[i].BaseAddress + currentpos + start, 8) + ' - ' + str + #13#10;
                            f.WriteBuffer(str[1], length(str));
                          end;

                        end;
                      end;
                    end
                    else
                    begin
                      AddString(mr[i].BaseAddress + currentpos + start, j - start, unicode);
                      if f <> nil then
                      begin

                        if unicode then
                        begin
                          buf[j] := 0;
                          buf[j - 1] := 0;

                          str := pwidechar(@buf[start]);
                        end
                        else
                        begin
                          buf[j] := 0;
                          str := PChar(@buf[start]);
                        end;

                        str := inttohex(mr[i].BaseAddress + currentpos + start, 8) + ' - ' + str + #13#10;
                        f.WriteBuffer(str[1], length(str));
                      end;
                    end;

                  end;
                end;

                start := -1;
                unicode := False;
              end;
            end;

          end
          else
          begin
            currentbufsize := 4096;
          end;

          Inc(currentpos, currentbufsize);
          Inc(totalhandled, currentbufsize);
          progressbar.Position := trunc((totalhandled / total) * 100);
        end;
      end;
    finally
      if buf <> nil then
        FreeMemAndNil(buf);

      if f <> nil then
        FreeAndNil(f);

      synchronize(docleanup);
    end;
  except
    on e: Exception do
      MessageBox(0, PChar(ansitoutf8(rsError + e.message)), PChar(rs_unhandled_t_string_scan_crash),
        MB_OK or MB_ICONERROR);
  end;
end;

constructor t_string_scan.Create(suspended: boolean; progressbar: TProgressbar;
  stringtree: TAvgLvlTree; bma: t_big_memory_alloc_handler; regex: TRegExprEngine;
  muststartwithregex: boolean; filename: string);
begin
  self.stringtree := stringtree;
  self.progressbar := progressbar;
  self.bma := bma;
  self.regex := regex;
  self.muststartwithregex := muststartwithregex;
  if filename <> '' then
    f := tfilestream.Create(filename, fmCreate);

  progressbar.Position := 0;
  progressbar.max := 100;

  inherited Create(suspended);
end;

function tfrm_string_map.treecompare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
begin

  Result := CompareValue(pstringdata(Data1).address, pstringdata(Data2).address);
end;

procedure tfrm_string_map.cleanup;
var
  n: TAvgLvlTreeNode;
  i: integer;
  t, p: Pstringdata;
begin
  isfillinglist := False;

  listview1.BeginUpdate;
  listview1.Clear;
  listview1.EndUpdate;

  if scanner <> nil then
  begin
    scanner.Terminate;
    scanner.WaitFor;
    scanner.Free;
    scanner := nil;
  end;

  if stringtree <> nil then
  begin
    stringtree.Clear;
    stringtree.Free;
    stringtree := nil;
  end;

  if bma <> nil then
  begin
    bma.Free;
    bma := nil;
  end;

  if regex <> nil then
  begin
    regex.Free;
    regex := nil;
  end;

  lbl_string_count.Caption := Format(rs_stringcount, ['0']);
end;

procedure tfrm_string_map.btn_scan_click(Sender: TObject);
var
  map_id_type: TMapIdType;
  regflags: tregexprflags;
  filename: string;
begin

  isfillinglist := False;

  if btn_scan.Caption = rs_stop then
  begin
    Cleanup;
    Caption := rs_generate_string_map;
  end
  else
  begin
    Cleanup;

    if ProcessHandler.is64Bit then
      map_id_type := itu8
    else
      map_id_type := itu4;

    stringtree := TAvgLvlTree.CreateObjectCompare(treecompare);

    bma := t_big_memory_alloc_handler.Create;

    if cb_reg_exp.Checked then
    begin
      if cb_case_sensitive.Checked then
        regflags := []
      else
        regflags := [ref_caseinsensitive];

      regex := GenerateRegExprEngine(PChar(edt_reg_exp.Text), regflags);

      if regex = nil then
        raise Exception.Create(rs_generate_reg_expr_engine_failed);
    end
    else
      regex := nil;

    btn_scan.Caption := rs_stop;

    if cb_save_to_disk.Checked and SaveDialog1.Execute then
      filename := savedialog1.filename
    else
      filename := '';

    scanner := t_string_scan.Create(False, progressbar1, stringtree, bma, regex,
      cb_must_be_start.Checked, filename);
  end;

end;

procedure tfrm_string_map.btn_free_click(Sender: TObject);
begin
  cleanup;
end;

procedure tfrm_string_map.btn_show_list_click(Sender: TObject);
var
  n: TAvgLvlTreeNode;
  p: Pstringdata;

  buf: pansichar;
  wbuf: pwidechar absolute buf;
  x: ptruint;
  li: tlistitem;

  i: integer;

  s: string;
begin
  if not isfillinglist then
  begin
    listview1.Clear;

    if stringtree <> nil then
    begin
      if stringtree.Count > 0 then
      begin
        n := stringtree.FindLowest;
        if n <> nil then
        begin
          isfillinglist := True;
          btn_show_list.Caption := rs_stop;

          getmem(buf, 512);

          try
            p := n.Data;
            i := 0;

            while p <> nil do
            begin
              Inc(i);

              if ReadProcessMemory(processhandle, pointer(p.address), buf,
                min(509, p.stringsize), x) then
              begin
                li := listview1.items.add;

                li.Caption := inttohex(p.address, 8);
                li.Data := pointer(p.address);

                buf[min(510, p.stringsize)] := #0;
                buf[min(510, p.stringsize) + 1] := #0;

                if p.unicode then
                  s := wbuf
                else
                  s := ansitoutf8(buf);

                li.SubItems.Add(s);

              end;

              if i mod 25 = 0 then application.ProcessMessages;
              if not isfillinglist then break;

              p := p.Next;
            end;

          finally
            FreeMemAndNil(buf);
            isfillinglist := False;
            btn_show_list.Caption := rs_btn_show_list;
          end;
        end;
      end;
    end;
  end
  else
  begin
    isfillinglist := False;
    btn_show_list.Caption := rs_btn_show_list;
  end;
end;

procedure tfrm_string_map.cb_reg_exp_change(Sender: TObject);
begin
  cb_case_sensitive.Enabled := cb_reg_exp.Checked;
  cb_must_be_start.Enabled := cb_reg_exp.Checked;
  edt_reg_exp.Enabled := cb_reg_exp.Checked;
end;

procedure tfrm_string_map.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  isfillinglist := False;
end;

procedure tfrm_string_map.FormDestroy(Sender: TObject);
begin
  cleanup;
end;

procedure tfrm_string_map.FormResize(Sender: TObject);
begin
  listview1.Column[listview1.ColumnCount - 1].Width :=
    listview1.ClientWidth - listview1.Column[0].Width - 3;
end;

procedure tfrm_string_map.ListView1DblClick(Sender: TObject);
begin
  if listview1.Selected <> nil then
    memory_browser.hexview.address := ptruint(listview1.Selected.Data);
end;

procedure tfrm_string_map.dosearch;
var
  i: integer;
  lookfor, s: string;
  casesensitive: boolean;
begin
  lookfor := find_dialog1.FindText;
  casesensitive := frMatchCase in find_dialog1.Options;
  if not casesensitive then
    lookfor := LowerCase(lookfor);

  for i := listview1.ItemIndex + 1 to listview1.Items.Count - 1 do
  begin
    s := listview1.Items[i].SubItems[0];
    if not casesensitive then s := lowercase(s);
    if pos(lookfor, s) > 0 then
    begin
      listview1.Items[i].MakeVisible(False);
      listview1.Selected := listview1.Items[i];
      listview1.ItemIndex := i;
      break;
    end;
  end;
end;

procedure tfrm_string_map.find_dialog1_find(Sender: TObject);
begin
  if find_dialog1.FindText <> '' then
  begin
    dosearch;
    mi_next.Enabled := True;
  end;

  find_dialog1.CloseDialog;
end;

procedure tfrm_string_map.mi_find_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_string_map.mi_next_click(Sender: TObject);
begin
  if find_dialog1.FindText <> '' then
    dosearch;
end;

procedure tfrm_string_map.panel1_resize(Sender: TObject);
begin
  btn_show_list.Top := (panel1.clientheight) - (btn_show_list.Height) - 3;
end;

function tfrm_string_map.find_nearest_string(address: ptruint): PStringData;
var
  k: t_string_data;
  p: PStringData;
  n: TAvgLvlTreeNode;
begin
  Result := nil;
  if stringtree <> nil then
  begin
    k.address := address;
    n := stringtree.FindNearest(@k);

    if n <> nil then
    begin
      p := PStringData(n.Data);
      while (p <> nil) and (p.address > k.address) do
        p := p.previous;

      if (p <> nil) and (p.address + p.stringsize < address) then
        p := p.Next;

      Result := p;
    end;

  end;

end;

function tfrm_string_map.getString(address: ptruint): PStringData;
var
  p: PStringData;
begin
  Result := nil;
  p := find_nearest_string(address);

  if p <> nil then
  begin
    if p.address + p.stringsize > address then
      Result := p;
  end;

end;

function tfrm_string_map.isString(address: ptruint): boolean;
begin
  Result := getString(address) <> nil;
end;

initialization
  {$I frmStringMapUnit.lrs}

end.
