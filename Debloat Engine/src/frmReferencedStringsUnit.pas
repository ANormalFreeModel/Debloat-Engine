unit frmReferencedStringsUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls, ExtCtrls, StdCtrls, syncobjs, CEFuncProc, NewKernelHandler,
  Math, Menus, LResources, betterControls;

type
  tfrm_referenced_strings = class;

  t_delayed_stringfiller = class(TThread)
  private
  public
    s: TStringList;
    cs_list: TCriticalSection;
    procedure Execute; override;
    constructor Create(suspended: boolean);
    destructor Destroy; override;
  end;

  tfrm_referenced_strings = class(TForm)
    rs_image_list: TImageList;

    lv_stringlist: TListView;
    lb_reflist: TListBox;
    Splitter1: TSplitter;
    MainMenu1: TMainMenu;
    Search1: TMenuItem;
    Find1: TMenuItem;
    find_next1: TMenuItem;
    find_dialog1: TFindDialog;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_stringlist_column_click(Sender: TObject; Column: TListColumn);
    procedure lv_stringlist_data(Sender: TObject; Item: TListItem);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure lv_stringlist_dbl_click(Sender: TObject);
    procedure lv_stringlist_select_item(Sender: TObject; Item: TListItem; Selected: boolean);
    procedure lb_reflist_dbl_click(Sender: TObject);
    procedure find1_click(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure find_next1_click(Sender: TObject);
  private
    stringlist: TStringList;
    stringfiller: t_delayed_stringfiller;
    procedure load_stringlist;
  public
  end;

var
  frm_referenced_strings: tfrm_referenced_strings;

implementation

uses DissectCodeunit, DissectCodeThread, MemoryBrowserFormUnit, ProcessHandlerUnit, Parsers;

function get_string_from_address(address: ptrUint; var isUnicode: boolean): string;
var
  c: pchar;
  wc: pwidechar absolute c;

  s: string;
  ws: widestring;
  x: ptrUint;
  i: integer;

  notascii: boolean;
begin
  Result := '-';
  isUnicode := False;
  getmem(c, 512);
  try
    if ReadProcessMemory(processhandle, pointer(address), c, 512, x) then
    begin

      notascii := False;
      for i := 0 to 511 do
        if not (c[i] in [#32..#127]) then
        begin
          if i >= 4 then
          begin
            c[i] := #0;
            s := c;
            Result := s;
            exit;
          end;

          notascii := True;
          break;
        end;

      if not notascii then
      begin
        c[511] := #0;
        s := c;
        Result := c;
        exit;
      end;

      for i := 0 to 255 do
        if not (word(wc[i]) in [32..127]) then
        begin
          wc[i] := #0;
          ws := wc;
          Result := ws;
          isUnicode := True;
          exit;
        end;

    end;

  finally
    freememandnil(c);
  end;
end;

constructor t_delayed_stringfiller.Create(suspended: boolean);
begin
  cs_list := TCriticalSection.Create;

  inherited Create(suspended);
end;

destructor t_delayed_stringfiller.Destroy;
begin
  if cs_list <> nil then
    cs_list.Free;

  inherited Destroy;
end;

procedure t_delayed_stringfiller.Execute;
var
  i: integer;
  x: t_string_reference;
  start: integer;
begin
  start := 0;

  while (not terminated) and (start < s.Count) do
  begin
    cs_list.Enter;
    try
      for i := start to min(s.Count, start + 512) - 1 do
      begin
        x := t_string_reference(s.Objects[i]);
        if x.s = '' then
          x.s := get_string_from_address(x.address, x.isUnicode);
      end;
    finally
      cs_list.Leave;
    end;

    sleep(10);
    Inc(start, 512);
  end;

end;

procedure tfrm_referenced_strings.load_stringlist;
var
  i: integer;
  x: t_string_reference;
begin
  if stringfiller <> nil then
  begin
    stringfiller.Terminate;
    stringfiller.WaitFor;
    stringfiller.Free;
    stringfiller := nil;
  end;

  if stringlist <> nil then
  begin
    for i := 0 to stringlist.Count - 1 do
    begin
      x := t_string_reference(stringlist.Objects[i]);
      x.Free;
      stringlist.Objects[i] := nil;
    end;
    stringlist.Free;
  end;

  stringlist := TStringList.Create;

  dissectcode.getstringlist(stringlist);

  stringfiller := t_delayed_stringfiller.Create(True);
  stringfiller.s := stringlist;
  stringfiller.start;

  lv_stringlist.Items.Count := stringlist.Count;
end;

procedure tfrm_referenced_strings.FormShow(Sender: TObject);
begin

  lb_reflist.items.Clear;
  lv_stringlist.Items.Clear;
  lv_stringlist.Items.Count := 0;

  if dissectcode <> nil then
    load_stringlist;
end;

procedure tfrm_referenced_strings.FormCreate(Sender: TObject);
var
  x: array of integer;
begin
  setlength(x, 0);
  if load_form_position(self, x) then
  begin
    lb_reflist.Width := x[0];
    lv_stringlist.Column[0].Width := x[1];
    lv_stringlist.Column[1].Width := x[2];
    lv_stringlist.Column[2].Width := x[3];
    lv_stringlist.Column[3].Width := x[4];
  end;
end;

procedure tfrm_referenced_strings.FormDestroy(Sender: TObject);
var
  x: array of integer;
begin
  setlength(x, 5);
  x[0] := lb_reflist.Width;
  x[1] := lv_stringlist.Column[0].Width;
  x[2] := lv_stringlist.Column[1].Width;
  x[3] := lv_stringlist.Column[2].Width;
  x[4] := lv_stringlist.Column[3].Width;

  saveformposition(self, x);
end;

function address_sort(List: TStringList; Index1, Index2: integer): integer;
begin
  Result := t_string_reference(list.Objects[index1]).address - t_string_reference(
    list.Objects[index2]).address;
end;

function string_sort(List: TStringList; Index1, Index2: integer): integer;
begin
  Result := CompareStr(t_string_reference(list.Objects[index1]).s,
    t_string_reference(list.Objects[index2]).s);
end;

function is_unicode_sort(List: TStringList; Index1, Index2: integer): integer;
var
  a, b: integer;
begin
  a := ifthen(t_string_reference(list.Objects[index1]).isUnicode, 1, 0);
  b := ifthen(t_string_reference(list.Objects[index2]).isUnicode, 1, 0);
  Result := a - b;
end;

function ref_sort(List: TStringList; Index1, Index2: integer): integer;
begin
  Result := length(t_string_reference(list.Objects[index1]).references) - length(
    t_string_reference(list.Objects[index2]).references);
end;

procedure tfrm_referenced_strings.lv_stringlist_column_click(Sender: TObject;
  Column: TListColumn);
begin
  case column.index of
    0: stringlist.CustomSort(address_sort);
    1: stringlist.CustomSort(ref_sort);
    2: stringlist.CustomSort(is_unicode_sort);
    3: stringlist.CustomSort(string_sort);
  end;

  lv_stringlist.Refresh;
end;

procedure tfrm_referenced_strings.lv_stringlist_data(Sender: TObject; Item: TListItem);
var
  x: t_string_reference;
begin
  if item.index < stringlist.Count then
  begin
    item.Caption := stringlist[item.Index];
    x := t_string_reference(stringlist.objects[item.index]);

    item.SubItems.Add(IntToStr(length(x.references)));

    stringfiller.cs_list.Enter;
    try
      if x.s = '' then
        x.s := get_string_from_address(x.address, x.isUnicode);
    finally
      stringfiller.cs_list.Leave;
    end;

    if x.isUnicode then
      item.SubItems.Add('✔')
    else
      item.SubItems.Add('❌');

    item.SubItems.Add(x.s);

  end;
end;

procedure tfrm_referenced_strings.FormClose(Sender: TObject; var Action: TCloseAction);
var
  i: integer;
  x: t_string_reference;
begin
  lb_reflist.items.Clear;
  lv_stringlist.Items.Clear;
  lv_stringlist.Items.Count := 0;

  if stringfiller <> nil then
  begin
    stringfiller.Terminate;
    stringfiller.WaitFor;
    stringfiller.Free;
    stringfiller := nil;
  end;

  if stringlist <> nil then
  begin
    for i := 0 to stringlist.Count - 1 do
    begin
      x := t_string_reference(stringlist.Objects[i]);
      x.Free;
      stringlist.Objects[i] := nil;
    end;
    FreeAndNil(stringlist);
  end;

end;

procedure tfrm_referenced_strings.lv_stringlist_dbl_click(Sender: TObject);
var
  x: t_string_reference;
begin
  if lv_stringlist.Selected <> nil then
  begin
    x := t_string_reference(stringlist.Objects[lv_stringlist.Selected.Index]);
    memory_browser.memoryaddress := x.address;
  end;
end;

procedure tfrm_referenced_strings.lv_stringlist_select_item(Sender: TObject;
  Item: TListItem; Selected: boolean);
var
  i: integer;
  x: t_string_reference;
begin
  if selected then
  begin
    lb_reflist.Clear;
    x := t_string_reference(stringlist.Objects[item.Index]);
    for i := 0 to length(x.references) - 1 do
      lb_reflist.Items.Add(inttohex(x.references[i], 8));
  end;
end;

procedure tfrm_referenced_strings.lb_reflist_dbl_click(Sender: TObject);
begin
  if lb_reflist.ItemIndex <> -1 then
    memory_browser.disassemblerview.selected_address :=
      str_to_q_word_ex('$' + lb_reflist.Items[lb_reflist.ItemIndex]);
end;

procedure tfrm_referenced_strings.find1_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_referenced_strings.find_next1_click(Sender: TObject);
begin
  if find_dialog1.FindText = '' then
    find_dialog1.Execute
  else
    find_dialog1_find(find_dialog1);
end;

procedure tfrm_referenced_strings.find_dialog1_find(Sender: TObject);
var
  i, startindex: integer;
begin
  startindex := lv_stringlist.ItemIndex;
  if startindex = -1 then startindex := 0;

  if frFindNext in find_dialog1.Options then
    Inc(startindex);

  for i := startindex to lv_stringlist.Items.Count - 1 do
  begin
    if pos(lowercase(find_dialog1.FindText), lowercase(lv_stringlist.Items[i].SubItems[2])) > 0 then
    begin
      lv_stringlist.Items[i].Selected := True;
      lv_stringlist.ItemIndex := i;
      lv_stringlist.Items[i].MakeVisible(False);
      exit;
    end;
  end;

  beep;
end;

initialization
  {$i frmReferencedStringsUnit.lrs}

end.
