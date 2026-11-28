unit ServiceDescriptorTables;

{$MODE Delphi}

interface

uses
  {$ifdef windows}
  windows, imagehlp,
  {$endif}LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, CEFuncProc, NewKernelHandler, Menus, ComCtrls, symbolhandler, disassembler,
  StdCtrls, LResources, commonTypeDefs;

  {$ifdef windows}
type tenummodules= class(tthread)
  private
    symbolname: string;
    callnumber: dword;
    procedure done;
    procedure found_one;
  public
    procedure execute; override;
end;
  {$endif}

type
  tfrm_service_descriptor_tables = class(TForm)
    TreeView1: TTreeView;
    MainMenu1: TMainMenu;
    File1: TMenuItem;
    Open1: TMenuItem;
    Save1: TMenuItem;
    N1: TMenuItem;
    Scancallnumbersandnames1: TMenuItem;
    cancel_scan1: TMenuItem;
    OpenDialog1: TOpenDialog;
    SaveDialog1: TSaveDialog;
    find_dialog1: TFindDialog;
    PopupMenu1: TPopupMenu;
    Find1: TMenuItem;
    goto_st_daddress1: TMenuItem;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure scancallnumbersandnames1_click(Sender: TObject);
    procedure cancel_scan1_click(Sender: TObject);
    procedure save1_click(Sender: TObject);
    procedure tree_view1_dbl_click(Sender: TObject);
    procedure open1_click(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure find1_click(Sender: TObject);
    procedure goto_st_daddress1_click(Sender: TObject);
  private
  public
  end;

var
  frm_service_descriptor_tables: tfrm_service_descriptor_tables;

implementation

uses MemoryBrowserFormUnit, dbk32functions, ProcessHandlerUnit;

resourcestring
  rs_service_descriptor_table = 'Service Descriptor Table';
  rs_service_descriptor_table_shadow = 'Service Descriptor Table Shadow';
  rs_parameter = 'parameter';
  rs_parameters = 'parameters';
  rs_unknownname = 'unknownname';
  rs_incompatible_sdt = 'Incompatible Service Descriptor Table. This table '
    + 'contains more or less than in the file';
  rs_incompatible_ssdt = 'Incompatible Service Descriptor Table Shadow. This '
    + 'table contains more or less than in the file';
  rs_nothing_found = 'Nothing found';

var
  symbolname: string;
  canceled: boolean;

procedure tfrm_service_descriptor_tables.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
  frm_service_descriptor_tables := nil;
end;

procedure tfrm_service_descriptor_tables.FormCreate(Sender: TObject);
type
  t_sdt_struct = record
    functionpointers: pointer;
    reserved: dword;
    nrofpointers: dword;
    parametercounts: pointer;
  end;
var
  sdtstruct: t_sdt_struct;
  sdt: ptrUint;
  x: ttreenode;
  second: boolean;
  p: thandle;
  nrofbytes: PtrUInt;

  functionpointers: PDwordArray;
  parametercounts: PByteArray;
  i: integer;
  s: string;
begin

  {$ifdef windows}
  p:=dbk32functions.OP(PROCESS_ALL_ACCESS,true,getcurrentprocessid);

  second:=true;

  repeat
    second:=not second;

    if not second then
    begin
      sdt:=newkernelhandler.GetSDT;
      x:=treeview1.Items.Add(nil, rs_service_descriptor_table);
    end
    else
    begin
      sdt:=newkernelhandler.GetSDTShadow;
      x:=treeview1.Items.Add(nil, rs_service_descriptor_table_shadow);
    end;

    if RPM(p,pointer(sdt),@sdtstruct,sizeof(sdtstruct),nrofbytes) then
    begin
      getmem(functionpointers,sdtstruct.nrofpointers*4);
      getmem(parametercounts,sdtstruct.nrofpointers);
      try
        if RPM(p,sdtstruct.parametercounts,parametercounts,sdtstruct.nrofpointers,nrofbytes) then
          if RPM(p,sdtstruct.functionpointers,functionpointers,sdtstruct.nrofpointers*4,nrofbytes) then
          begin
            for i:=0 to sdtstruct.nrofpointers-1 do
            begin
              s:=inttohex(functionpointers[i],8)+' ('+inttostr(parametercounts[i] div 4);
              if parametercounts[i]=4 then
                s:=s+' '+rs_parameter+')'
              else
                s:=s+' '+rs_parameters+')';

                s:=s+' - '+rs_unknownname;

              treeview1.Items.AddChild(x,s);
            end;
          end;
      finally
        freemem(parametercounts);
        freemem(functionpointers);
      end;
    end;

  until second;

  if IsValidHandle(p) then
    closehandle(p);
  {$endif}
end;

{$ifdef windows}
function ES(SymName: LPSTR; SymbolAddress, SymbolSize: ULONG; UserContext: Pointer): Bool; stdcall;
var buf: array[0..14] of byte;
    ar: ptrUint;
begin
  if readprocessmemory(processhandle,pointer(ptrUint(SymbolAddress)),@buf[0],15,ar) then
  begin
    if (buf[0]=$b8) and (buf[3]=$00) and (buf[4]=$00) and (buf[5]=$ba) and (buf[10]=$ff) and (buf[11]=$12) and (buf[12]=$c2) and (buf[14]=$00) then
    begin

      tenummodules(UserContext).symbolname:=SymName;
      tenummodules(UserContext).callnumber:=pdword(@buf[1])^;
      tenummodules(UserContext).synchronize(tenummodules(UserContext).found_one);
    end;
  end;

  result:=not canceled;
end;

function EM(ModuleName: LPSTR; BaseOfDll: ULONG; UserContext: Pointer): Bool; stdcall;
begin
  result:=not canceled;
  SymEnumerateSymbols(processhandle,BaseOfDLL,@ES,usercontext);
end;

procedure tenummodules.found_one;
var tablenr: integer;
    entrynr: integer;
    x: ttreenode;
    s: string;
begin
  if frm_service_descriptor_tables<>nil then
  begin
    tablenr:=callnumber shr 12;
    if tablenr>1 then exit;

    entrynr:=callnumber and $fff;
    with frm_service_descriptor_tables do
    begin
      x:=treeview1.Items.GetFirstNode;
      if tablenr=1 then
      x:=x.getNextSibling;

      s:=x.Items[entrynr].Text;
      s:=copy(s,1,pos(' - ',s)-1);
      s:=s+' - '+symbolname;
      x.Items[entrynr].Text:=s;
    end;

  end;
end;

procedure tenummodules.done;
begin
  if frm_service_descriptor_tables<>nil then
  begin
    with frm_service_descriptor_tables do
    begin
      cancel_scan1.visible:=false;
      Scancallnumbersandnames1.enabled:=true;
    end;
  end;
end;

procedure tenummodules.execute;
begin
  freeonterminate:=true;
  Priority:=tpLower;

  symhandler.waitforsymbolsloaded;

  if not canceled then
    SymEnumerateModules(processhandle,@EM,self);

  synchronize(done);
end;

{$endif}

procedure tfrm_service_descriptor_tables.scancallnumbersandnames1_click(Sender: TObject);
begin
  {$ifdef windows}
  Scancallnumbersandnames1.Enabled:=false;
  cancel_scan1.Visible:=true;
  canceled:=false;
  tenummodules.Create(false);
  {$endif}
end;

procedure tfrm_service_descriptor_tables.cancel_scan1_click(Sender: TObject);
begin
  Canceled := True;
end;

procedure tfrm_service_descriptor_tables.save1_click(Sender: TObject);
var
  f: textfile;
  i: integer;
  t: ttreenode;
  s: string;
begin
  if savedialog1.Execute then
  begin
    assignfile(f, savedialog1.FileName);
    rewrite(f);

    t := treeview1.Items.GetFirstNode;
    writeln(f, t.Count);
    for i := 0 to t.Count - 1 do
    begin
      s := t[i].Text;
      s := copy(s, pos(' - ', s) + 3, length(s));
      writeln(f, s);
    end;

    t := t.getNextSibling;
    writeln(f, t.Count);
    for i := 0 to t.Count - 1 do
    begin
      s := t[i].Text;
      s := copy(s, pos(' - ', s) + 3, length(s));
      writeln(f, s);
    end;

    closefile(f);
  end;
end;

procedure tfrm_service_descriptor_tables.tree_view1_dbl_click(Sender: TObject);
var
  x: dword;
  i: integer;
begin
  if (treeview1.Selected <> nil) and (treeview1.Selected.Level = 1) then
  begin
    val('$' + treeview1.Selected.Text, x, i);
    memory_browser.disassemblerview.selected_address := x;
  end;
end;

procedure tfrm_service_descriptor_tables.open1_click(Sender: TObject);
var
  f: textfile;
  i: integer;
  t: ttreenode;
  s, s2: string;
  x: integer;
begin
  if opendialog1.Execute then
  begin
    assignfile(f, opendialog1.FileName);
    reset(f);
    try
      readln(f, x);
      t := treeview1.Items.GetFirstNode;
      if x <> t.Count then
        raise Exception.Create(rs_incompatible_sdt);

      for i := 0 to x - 1 do
      begin
        s := t.Items[i].Text;
        s := copy(s, 1, pos(' - ', s) - 1);
        s := s + ' - ';
        readln(f, s2);
        s := s + s2;
        t.Items[i].Text := s;
      end;

      readln(f, x);
      t := t.getNextSibling;
      if x <> t.Count then
        raise Exception.Create(rs_incompatible_ssdt);

      for i := 0 to x - 1 do
      begin
        s := t.Items[i].Text;
        s := copy(s, 1, pos(' - ', s) - 1);
        s := s + ' - ';
        readln(f, s2);
        s := s + s2;
        t.Items[i].Text := s;
      end;

    finally
      closefile(f);
    end;
  end;

end;

procedure tfrm_service_descriptor_tables.find_dialog1_find(Sender: TObject);
var
  t: ttreenode;
begin
  t := treeview1.Selected;
  if t = nil then
    t := treeview1.Items.GetFirstNode
  else
    t := t.GetNext;

  while t <> nil do
  begin
    if pos(uppercase(find_dialog1.FindText), uppercase(t.Text)) > 0 then
    begin
      treeview1.Selected := t;
      exit;
    end;

    t := t.GetNext;
  end;

  ShowMessage(rs_nothing_found);

end;

procedure tfrm_service_descriptor_tables.find1_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_service_descriptor_tables.goto_st_daddress1_click(Sender: TObject);
var
  table: integer;
  a: ptrUint;
  x, y: ptrUint;
begin
  {$ifdef windows}
  if (treeview1.Selected=nil) or (treeview1.Selected.Level<>1) then exit;
  table:=treeview1.Selected.Parent.Index;

  if table=0 then
    a:=GetSDT
  else
    a:=GetSDTShadow;

  y:=0;

  readprocessmemory(processhandle,pointer(a),@y,4,x);
  inc(y,treeview1.Selected.Index*4);
  memory_browser.memoryaddress:=y;
  {$endif}
end;

initialization
  {$i ServiceDescriptorTables.lrs}

end.
