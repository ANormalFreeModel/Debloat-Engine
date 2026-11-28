unit frmHeapsUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, ComCtrls, CEFuncProc, frmMemoryAllocHandlerUnit,
  LResources, betterControls;

type
  t_fill_heap_list = class(tthread)
  private
    c: integer;
    list: array [0..63] of record
      address: dword;
      size: integer;
      end;
    expanded: boolean;
    procedure enumerate_heap_list(const memreclist: p_mem_rec_table_array; level: integer);
    procedure updatelist;
  public
    node: ttreenode;
    procedure Execute; override;
  end;

type
  tfrm_heaps = class(TForm)
    Panel1: TPanel;
    Button1: TButton;
    ListView1: TListView;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure ListView1DblClick(Sender: TObject);
  private
    fillthread: t_fill_heap_list;
  public
  end;

var
  frm_heaps: tfrm_heaps;

implementation

uses MemoryBrowserFormUnit;

procedure t_fill_heap_list.updatelist;
var
  i: integer;
  li: tlistitem;
begin
  if GetCurrentThreadID <> MainThreadID then
    exit;

  if frm_heaps <> nil then
  begin
    with frm_heaps do
    begin
      listview1.Items.BeginUpdate;
      for i := 0 to c - 1 do
      begin
        li := listview1.Items.Add;
        li.Caption := inttohex(list[i].address, 8);
        li.SubItems.Add(IntToStr(list[i].size));
      end;

      listview1.Items.EndUpdate;
    end;
  end else
    terminate;

  c := 0;
end;

procedure t_fill_heap_list.enumerate_heap_list(const memreclist: p_mem_rec_table_array;
  level: integer);
var
  i: integer;
begin
  if terminated then exit;

  if level = 7 then
  begin

    for i := 0 to 15 do
    begin
      if memreclist[i].memallocevent <> nil then
      begin
        list[c].address := memreclist[i].memallocevent.BaseAddress;
        list[c].size := memreclist[i].memallocevent.hook_event.heap_alloc_event.Size;
        Inc(c);
        if c = 64 then
        begin
          synchronize(updatelist);
          sleep(100);
        end;
      end;
    end;

  end
  else
  begin
    for i := 0 to 15 do
    begin
      if memreclist[i].memrec_array <> nil then
        enumerate_heap_list(memreclist[i].memrec_array, level + 1);
    end;
  end;

end;

procedure t_fill_heap_list.Execute;
var
  check: boolean;
  id: dword;
  i: integer;
begin
  c := 0;
  frm_memory_alloc_handler.memrec_cs.Enter;
  try
    enumerate_heap_list(@frm_memory_alloc_handler.heap_baselevel, 0);
  finally
    frm_memory_alloc_handler.memrec_cs.Leave;
  end;

  if c > 0 then
    synchronize(updatelist);
end;

procedure tfrm_heaps.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if fillthread <> nil then
  begin
    fillthread.Terminate;
    fillthread.WaitFor;
    fillthread.Free;
  end;

  action := caFree;
  frm_heaps := nil;
end;

procedure tfrm_heaps.FormCreate(Sender: TObject);
begin
  if frm_memory_alloc_handler = nil then
    frm_memory_alloc_handler := tfrm_memory_alloc_handler.Create(memory_browser);

  if frm_memory_alloc_handler.wait_for_initialization_to_finish then
  begin

    button1.Left := (clientwidth div 2) - (button1.Width div 2);

    fillthread := t_fill_heap_list.Create(False);
  end;
end;

procedure tfrm_heaps.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_heaps.ListView1DblClick(Sender: TObject);
begin
  if listview1.ItemIndex <> -1 then
    memory_browser.memoryaddress := StrToInt('$' + listview1.Items[listview1.ItemIndex].Caption);
end;

initialization
  {$i frmHeapsUnit.lrs}

end.
