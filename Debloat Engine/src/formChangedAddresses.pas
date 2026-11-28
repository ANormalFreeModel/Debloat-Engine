unit formChangedAddresses;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CEFuncProc, ExtCtrls, ComCtrls, Menus, NewKernelHandler, LResources,
  disassembler, symbolhandler, byteinterpreter, CustomTypeHandler, maps, Math, Clipbrd,
  addressparser, commonTypeDefs, DBK32functions, vmxfunctions, betterControls,
  syncobjs, contexthandler;

const
  cb_display_type_index_byte = 0;
  cb_display_type_index_word = 1;
  cb_display_type_index_dword = 2;
  cb_display_type_index_qword = 3;
  cb_display_type_index_single = 4;
  cb_display_type_index_double = 5;
  cb_display_type_index_pointer = 6;

type
  tfrm_changed_addresses = class;

  t_address_entry = class
  private
    fcontext: Pointer;
    contexthandler: t_context_info;

    procedure setContext(c: pointer);
  public
    address: ptruint;
    base: ptruint;

    stack: record
      stack: pbyte;
      savedsize: PtrUInt;
      end;

    {$IFDEF WINDOWS}
    ipt: record
      log: pointer;
      size: integer;
    end;
    {$ENDIF}
    Count: integer;

    group: integer;
    owner: tfrm_changed_addresses;

    changed: boolean;

    procedure fill_base;
    procedure savestack;
    constructor Create(AOwner: tfrm_changed_addresses);
    destructor Destroy; override;

    property context: pointer read fContext write setContext;
  end;

  {$ifdef windows}
  TDEENGVMWatchExecutePollThread=class(TThread)
  private
    results: PPageEventListDescriptor;
    resultsize: integer;

    cr3disassembler: Tcr3Disassembler;
    procedure add_entries_to_list;
  public
    id: integer;
    fca: tfrm_changed_addresses;
    procedure execute; override;
  end;
  {$endif}

  tfrm_changed_addresses = class(TForm)
    ca_image_list: TImageList;
    edit_code_address: TEdit;
    label_code_address: TLabel;
    lbl_info: TLabel;
    mi_show_ipt_log: TMenuItem;
    micb_show_as_signed: TMenuItem;
    mi_code_address_copy: TMenuItem;
    mi_copy_value_to_clipboard: TMenuItem;
    mi_copy_address_to_clipboard: TMenuItem;
    MenuItem2: TMenuItem;
    mi_change_value: TMenuItem;
    mi_set_filter: TMenuItem;
    mi_code_address_disassemble_memory_region: TMenuItem;
    mi_code_address_browse_memory_region: TMenuItem;
    N1: TMenuItem;
    mi_commonalities_subgroup: TMenuItem;
    mi_mark_as_group1: TMenuItem;
    mi_mark_as_group2: TMenuItem;
    mi_scan_for_commonalities: TMenuItem;
    MenuItem7: TMenuItem;
    MenuItem8: TMenuItem;
    mi_group_clear: TMenuItem;
    mi_reset_count: TMenuItem;
    mi_delete_selected_entries: TMenuItem;
    mi_copy_to_addresslist: TMenuItem;
    mi_dissect: TMenuItem;
    micb_show_as_hexadecimal: TMenuItem;
    Panel1: TPanel;
    OKButton: TButton;
    Changedlist: TListView;
    cb_display_type: TComboBox;
    panel_content: TPanel;
    panel_address_info: TPanel;
    pm_code_address: TPopupMenu;
    Timer1: TTimer;
    PopupMenu1: TPopupMenu;
    Showregisterstates1: TMenuItem;
    Browsethismemoryregion1: TMenuItem;
    procedure changedlist_column_click(Sender: TObject; Column: TListColumn);
    procedure changedlist_compare(Sender: TObject; Item1, Item2: TListItem;
      Data: integer; var Compare: integer);
    procedure changedlist_custom_draw_item(Sender: TCustomListView;
      Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
    procedure mi_code_address_browse_memory_region_click(Sender: TObject);
    procedure mi_code_address_copy_click(Sender: TObject);
    procedure mi_code_address_disassemble_memory_region_click(Sender: TObject);
    procedure mi_copy_address_to_clipboard_click(Sender: TObject);
    procedure mi_change_value_click(Sender: TObject);
    procedure mi_copy_value_to_clipboard_click(Sender: TObject);
    procedure mi_set_filter_click(Sender: TObject);
    procedure mi_group_clear_click(Sender: TObject);
    procedure mi_mark_as_group_click(Sender: TObject);
    procedure mi_delete_selected_entries_click(Sender: TObject);
    procedure micb_show_as_hexadecimal_click(Sender: TObject);
    procedure mi_dissect_click(Sender: TObject);
    procedure mi_reset_count_click(Sender: TObject);
    procedure mi_scan_for_commonalities_click(Sender: TObject);
    procedure mi_show_ipt_log_click(Sender: TObject);
    procedure OKButtonClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure changedlist_dbl_click(Sender: TObject);
    procedure PopupMenu1Popup(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure showregisterstates1_click(Sender: TObject);
    procedure browsethismemoryregion1_click(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    hassetsizes: boolean;

    faddress: ptruint;
    defaultcolor: TColor;

    fdebuggerinterfacewatchid: integer;
    {$ifdef windows}
    deengvmwatchpollthread: TDEENGVMWatchExecutePollThread;
    {$endif}

    current_filter: string;
    current_filter_func: integer;
    filter_extra_regs: boolean;

    function check_filter(entry: t_address_entry): boolean;
    procedure rebuild_list_with_filter;

    procedure stopdeengvmwatch;
    procedure refetch_values(specificaddress: ptruint = 0; countonly: boolean = False);
    procedure setAddress(a: ptruint);
    procedure setdebuggerinterfacewatchid(id: integer);
  public
    equation: string;
    found_code_dialog: pointer;

    deengvmwatch_unlock: qword;

    breakpoint: pointer;

    addresslist: TMap;
    address_list_cs: TCriticalSection;

    foundcount: integer;

    newRecord: t_address_entry;

    procedure clearFilter;
    procedure AddRecord;
    property address: ptruint read fAddress write setAddress;
    property debuggerinterfacewatchid: integer read fdebuggerinterfacewatchid
      write setdebuggerinterfacewatchid;
  end;

implementation

uses CEDebugger, MainUnit, frmRegistersunit, MemoryBrowserFormUnit, debughelper,
  debugeventhandler, debuggertypedefinitions, FoundCodeUnit, StructuresFrm2,
  ProcessHandlerUnit, Globals, Parsers, frmStackViewUnit, frmSelectionlistunit,
  frmChangedAddressesCommonalityScannerUnit, LastDisassembleData, lua, lauxlib,
  lualib, luahandler, BreakpointTypeDef, DebuggerInterfaceAPIWrapper, iptlogdisplay;

resourcestring
  rs_stop = 'Stop';
  rs_close = 'Close';
  rs_no_description = 'No Description';
  rs_changed_addresses_by = 'Accessed addresses by %x';
  rs_designate_some_addresses = 'Please designate a group to at least some ' + 'addresses';
  rs_no_addresses_left_for_group = 'There are no addresses left for group %d';
  rs_invalid_groups = 'Invalid groups';
  rs_delete_addresses = 'Delete addresses';
  rs_are_you_wish_to_delete = 'Are you sure you wish to delete these entries(s)?';
  rs_code_accesses_single_address =
    'This address has been accessed by the code ' + 'you selected';
  rs_code_accesses_addresses = 'The following %d addresses have been accessed by '
    + 'the code you selected';
  rs_value_change = 'Value Change';
  rs_give_the_new_value = 'Give the new value';
  rsFilter = 'Filter';
  rs_enter_lua_formula = 'Enter a Lua formula to use to filter. E.g RCX==0x2301'
    + 'adc0.  Empty for no filter';

  rs_needs_ipt_find_what =
    'The debugger did not collect any IPT data. This may be due to the Intel PT feature not being enabled in settings/malfunctioning, or that the option to also log the trace in "find what..." results was disabled. Do you wish to enable this for this debugging session? You will need to recollect this information again though.'#13#10'(This is for this session only. If you wish to always turn it on from the start, go to settings->debugger options, and enable "Use Intel-PT feature" and the suboption for recording elements in "find what ..." routines)';

destructor t_address_entry.Destroy;
begin
  if stack.stack <> nil then
    freememandnil(stack.stack);

  {$IFDEF WINDOWS}
  if ipt.log<>nil then
    freememandnil(ipt.log);
  {$ENDIF}

  if fcontext <> nil then
    freememandnil(fcontext);

  inherited Destroy;
end;

constructor t_address_entry.Create(AOwner: tfrm_changed_addresses);
begin
  owner := aowner;
end;

procedure t_address_entry.setContext(c: pointer);
begin
  if fcontext <> nil then
    freememandnil(fcontext);

  contexthandler := get_best_context_handler;
  fcontext := contexthandler.getcopy(c);
end;

procedure t_address_entry.fill_base;
var
  ap: t_address_parser;
begin
  if (base = 0) and (owner <> nil) then
  begin
    ap := t_address_parser.Create;
    ap.set_special_context(fcontext);
    base := ap.get_base_address(owner.equation);
    ap.Free;
  end;
end;

procedure t_address_entry.savestack;
var
  stackbase: ptruint;
begin
  getmem(stack.stack, saved_stack_size);
  stackbase := contexthandler.stack_pointer_register^.getValue(fcontext);

  if not ReadProcessMemory(processhandle, pointer(stackbase), stack.stack,
    saved_stack_size, stack.savedsize) then
  begin

    stack.savedsize := 4096 - (stackbase mod 4096);
    ReadProcessMemory(processhandle, pointer(stackbase), stack.stack,
      stack.savedsize, stack.savedsize);
  end;
end;

{$IFDEF windows}
procedure TDEENGVMWatchExecutePollThread.add_entries_to_list;
var
  c: TContext;
  i,j: integer;
  opcode,desc: string;
  li: TListItem;
  ldi: t_last_disassemble_data;

  basicinfo: TPageEventBasic;

  basic: PPageEventBasicArray;
  extended: PPageEventExtendedArray absolute basic;
  basics: PPageEventBasicWithStackArray absolute basic;
  extendeds: PPageEventExtendedWithStackArray absolute basic;

  address, address2: ptruint;

  skip: boolean;

  debug,debug2: pointer;
  x: t_address_entry;
  haserror: boolean;
  s: string;
begin
  outputdebugstring('addEntriesToList ('+inttostr(results^.numberOfEntries)+')');

  try
    basic:=PPageEventBasicArray(ptruint(results)+sizeof(TPageEventListDescriptor));

    for i:=0 to results^.numberOfEntries-1 do
    begin

      case results^.entryType of
        0: basicinfo:=basic^[i];
        1: basicinfo:=extended^[i].basic;
        2: basicinfo:=basics^[i].basic;
        3: basicinfo:=extendeds^[i].basic;
      end;

      ZeroMemory(@c,sizeof(c));

      c.{$ifdef cpu64}Rax{$else}Eax{$endif}:=basicinfo.RAX;
      c.{$ifdef cpu64}Rbx{$else}Ebx{$endif}:=basicinfo.RBX;
      c.{$ifdef cpu64}Rcx{$else}Ecx{$endif}:=basicinfo.RCX;
      c.{$ifdef cpu64}Rdx{$else}Edx{$endif}:=basicinfo.RDX;
      c.{$ifdef cpu64}Rsi{$else}Esi{$endif}:=basicinfo.RSI;
      c.{$ifdef cpu64}Rdi{$else}Edi{$endif}:=basicinfo.RDI;
      c.{$ifdef cpu64}Rbp{$else}Ebp{$endif}:=basicinfo.RBP;
      c.{$ifdef cpu64}Rsp{$else}Esp{$endif}:=basicinfo.Rsp;
      c.{$ifdef cpu64}Rip{$else}Eip{$endif}:=basicinfo.Rip;
      {$ifdef cpu64}
      c.R8:=basicinfo.R8;
      c.R9:=basicinfo.R9;
      c.R10:=basicinfo.R10;
      c.R11:=basicinfo.R11;
      c.R12:=basicinfo.R12;
      c.R13:=basicinfo.R13;
      c.R14:=basicinfo.R14;
      c.R15:=basicinfo.R15;
      {$endif}

      address:=symhandler.get_address_from_name(fca.equation, false, haserror, @c);
      if not haserror then
      begin

        if fca.addresslist.GetData(address,x) then
        begin
          inc(x.count,basicinfo.Count+1);
          fca.refetch_values(x.address, true);
          continue;
        end;

        c.EFlags:=basicinfo.FLAGS;
        c.SegCs:=basicinfo.CS;
        c.SegSs:=basicinfo.SS;
        c.SegDs:=basicinfo.DS;
        c.SegEs:=basicinfo.ES;
        c.SegFs:=basicinfo.FS;
        c.SegGs:=basicinfo.GS;

        x:=t_address_entry.Create(fca);
        x.address:=address;
        x.count:=basicinfo.Count+1;

        case results^.entryType of
          1:
          begin

            copymemory(@c.{$ifdef cpu64}FltSave{$else}ext{$endif}, @extended^[i].fpudata, sizeof(c.{$ifdef cpu64}FltSave{$else}ext{$endif}));
          end;
          2:
          begin

            getmem(x.stack.stack, 4096);
            copymemory(x.stack.stack, @basics^[i].stack[0], 4096);
            x.stack.savedsize:=4096;
          end;

          3:
          begin

            copymemory(@c.{$ifdef cpu64}FltSave{$else}ext{$endif}, @extended^[i].fpudata, sizeof(c.{$ifdef cpu64}FltSave{$else}ext{$endif}));
            getmem(x.stack.stack, 4096);
            copymemory(x.stack.stack, @basics^[i].stack[0], 4096);
            x.stack.savedsize:=4096;
          end;
        end;

        x.context:=@c;

        OutputDebugString('adding to the lists');
        s:=inttohex(address,8);

        fca.addresslist.Add(address, x);

        if fca.check_filter(x) then
        begin
          li:=fca.changedlist.Items.add;
          li.caption:=s;
          li.SubItems.Add('');
          li.subitems.add('1');
          li.Data:=x;
        end;

        fca.refetch_values(x.address);
      end
      else
      begin
        OutputDebugString(fca.equation+' did not end up into an address');
      end;
    end;

  except
    on e: exception do
      outputdebugstring('TDEENGVMWatchPollThread.addEntriesToList error: '+e.message);
  end;
end;

procedure TDEENGVMWatchExecutePollThread.execute;
var
  i: integer;
  size: integer;
begin
  cr3disassembler:=TCR3Disassembler.create;
  getmem(results,4096);
  resultsize:=4096;
  zeromemory(results,resultsize);

  try
    while not terminated do
    begin
      size:=resultsize;
      i:=deengvm_watch_retrievelog(id, results, size);
      if i=0 then
      begin

        if results^.numberOfEntries>0 then
        begin

          synchronize(add_entries_to_list);
          sleep(10);
        end
        else
          sleep(50);
      end
      else
      if i=2 then
      begin

        outputdebugstring(inttostr(resultsize)+' is too small for the buffer. It needs to be at least '+inttostr(size));
        freememandnil(results);

        resultsize:=size*2;
        getmem(results, resultsize);
        zeromemory(results,resultsize);

        continue;
      end else
      begin
        outputdebugstring('deengvm_watch_retrievelog returned '+inttostr(i)+' which is not supported');
        exit;
      end;
    end;
  except
    on e: exception do
      outputdebugstring('TDEENGVMWatchExecutePollThread crash:'+e.Message);
  end;

  freememandnil(results);
  freeandnil(cr3disassembler);
end;
{$ENDIF}

procedure tfrm_changed_addresses.AddRecord;
var
  li: tlistitem;
begin
  Inc(foundcount);

  if check_filter(newRecord) then
  begin
    li := changedlist.Items.add;
    li.Caption := inttohex(newRecord.address, 8);
    li.SubItems.Add('');
    li.subitems.add('1');
    li.Data := newRecord;
  end;
  refetch_values(newRecord.address);

  if found_code_dialog <> nil then
  begin

    t_found_code_dialog(found_code_dialog).set_changed_address_count(
      newRecord.contexthandler.instruction_pointer_register^.getValue(newrecord.context));

    if (changedlist.Items.Count >= 8) then
      debuggerthread.find_what_code_accesses_stop(self);
  end;

  debuggerthread.guiupdate := True;
end;

procedure tfrm_changed_addresses.OKButtonClick(Sender: TObject);
var
  temp: dword;
  i: integer;
begin
  stopdeengvmwatch;

  if OKButton.Caption = rs_stop then
  begin
    debuggerthread.find_what_code_accesses_stop(self);
    okButton.Caption := rs_close;
  end
  else
    Close;

end;

procedure tfrm_changed_addresses.micb_show_as_hexadecimal_click(Sender: TObject);
begin
  refetch_values;
end;

procedure tfrm_changed_addresses.mi_dissect_click(Sender: TObject);
var
  i: integer;
  ae: t_address_entry;
  ap: t_address_parser;
  address: ptruint;

  s: TStringList;
  f: tfrm_selection_list;

  structurefrm: tfrm_structures2;
  new: boolean;

  maxoffset: dword;
begin
  ap := t_address_parser.Create;

  if changedlist.SelCount > 0 then
  begin

    s := TStringList.Create;

    if frm_structures2 = nil then
      raise Exception.Create(rs_the_structures_list_is_broken);

    for i := 0 to frm_structures2.Count - 1 do
      s.add(tfrm_structures2(frm_structures2[i]).Caption);

    s.add(rs_new_window);

    f := tfrm_selection_list.Create(self, s);

    f.Caption := rs_lock_and_add_to_structure_dissect;
    f.label1.Caption := rs_select_the_structure_dissect_window_you_wish_to_add_this_reg;

    if f.showmodal = mrOk then
    begin
      if f.ItemIndex = -1 then f.ItemIndex := 0;

      if f.ItemIndex >= frm_structures2.Count then
      begin
        structurefrm := tfrm_structures2.Create(application);
        structurefrm.Show;
      end
      else
        structurefrm := tfrm_structures2(frm_structures2[f.ItemIndex]);

      maxoffset := 4096;
      for i := 0 to changedlist.Items.Count - 1 do
      begin
        if changedlist.Items[i].Selected then
        begin
          ae := changedlist.items[i].Data;
          ap.set_special_context(ae.fcontext);
          address := ap.get_base_address(equation);

          maxoffset := max(maxoffset, 8 + strtoint64('$' + changedlist.Items[i].Caption) - address);

          if address <> 0 then
            structurefrm.addColumn.Address := address;
        end;
      end;

      structurefrm.Show;

      if structurefrm.main_struct = nil then
        structurefrm.define_new_structure(maxoffset);

    end;

  end;

  ap.Free;

end;

procedure tfrm_changed_addresses.changedlist_column_click(Sender: TObject; Column: TListColumn);
begin
  changedlist.SortColumn := Column.Index;
  changedlist.SortType := stData;
end;

procedure tfrm_changed_addresses.changedlist_compare(Sender: TObject;
  Item1, Item2: TListItem; Data: integer; var Compare: integer);
var
  i1, i2: t_address_entry;
  hex, hex2: qword;
  s: single absolute hex;
  s2: single absolute hex2;
  d: double absolute hex;
  d2: double absolute hex2;
  x: PtrUInt;
  varsize: integer;
  signedcompare: boolean;
begin
  signedcompare := micb_show_as_signed.Checked;

  compare := 0;
  i1 := t_address_entry(item1.Data);
  i2 := t_address_entry(item2.Data);

  if (i1 = nil) or (i2 = nil) then exit;

  case changedlist.SortColumn of
    0:
    begin
      compare := CompareValue(i1.address, i2.address);
    end;

    1:
    begin
      hex := 0;
      hex2 := 0;
      case cb_display_type.ItemIndex of
        cb_display_type_index_byte: varsize := 1;
        cb_display_type_index_word: varsize := 2;
        cb_display_type_index_dword: varsize := 4;
        cb_display_type_index_qword: varsize := 8;
        cb_display_type_index_single: varsize := 4;
        cb_display_type_index_double: varsize := 8;
        cb_display_type_index_pointer:
        begin
          if processhandler.is64Bit then
            varsize := 8
          else
            varsize := 4;
        end
        else
        begin
          Compare := 0;
          exit;
        end;
      end;

      if not ReadProcessMemory(processhandle, pointer(i1.address), @hex, VarSize, x) then
      begin
        compare := -1;
        exit;
      end;

      if not ReadProcessMemory(processhandle, pointer(i2.address), @hex2, VarSize, x) then
      begin
        compare := 1;
        exit;
      end;

      if micb_show_as_hexadecimal.Checked then
      begin
        compare := hex - hex2;
      end
      else
      begin
        case cb_display_type.ItemIndex of
          cb_display_type_index_byte: compare :=
              ifthen(signedcompare, CompareValue(int8(hex), int8(hex2)), CompareValue(uint8(hex), uint8(hex2)));
          cb_display_type_index_word: compare :=
              ifthen(signedcompare, CompareValue(int16(hex), int16(hex2)),
              CompareValue(uint16(hex), uint16(hex2)));
          cb_display_type_index_dword: compare :=
              ifthen(signedcompare, CompareValue(int32(hex), int32(hex2)),
              CompareValue(uint32(hex), uint32(hex2)));
          cb_display_type_index_qword: compare :=
              ifthen(signedcompare, CompareValue(int64(hex), int64(hex2)),
              CompareValue(uint64(hex), uint64(hex2)));
          cb_display_type_index_pointer:
          begin
            if processhandler.is64Bit then
              compare := ifthen(signedcompare, CompareValue(int64(hex), int64(hex2)),
                CompareValue(uint64(hex), uint64(hex2)))
            else
              compare := ifthen(signedcompare, CompareValue(int32(hex), int32(hex2)),
                CompareValue(uint32(hex), uint32(hex2)));
          end;

          cb_display_type_index_single:
          begin
            try
              if s > s2 then
                compare := 1
              else
              if s = s2 then
                compare := 0
              else
                compare := -1;

            except
              compare := -1;
            end;
          end;

          cb_display_type_index_double:
          begin
            try
              if d > d2 then
                compare := 1
              else
              if d = d2 then
                compare := 0
              else
                compare := -1;
            except
              compare := -1;
            end;
          end;

        end;
      end;
    end;

    2:
    begin
      compare := CompareValue(i1.Count, i2.Count);
    end;
  end;
end;

procedure tfrm_changed_addresses.changedlist_custom_draw_item(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
var
  e: t_address_entry;
  i: integer;
begin
  i := item.index;
  if TObject(item.Data) is t_address_entry then
  begin
    e := t_address_entry(item.Data);

    case e.group of
      1: Sender.Canvas.Font.color := clBlue;
      2: Sender.Canvas.Font.color := clRed;
      else
        Sender.Canvas.Font.color := clWindowtext;
    end;
  end
  else
  begin
    asm
      NOP
    end;
  end;

  DefaultDraw := True;
end;

procedure tfrm_changed_addresses.mi_code_address_copy_click(Sender: TObject);
begin
  clipboard.AsText := edit_code_address.Text;
end;

procedure tfrm_changed_addresses.mi_code_address_browse_memory_region_click(Sender: TObject);
begin
  memory_browser.hexview.address := faddress;
  memory_browser.Show;
end;

procedure tfrm_changed_addresses.mi_code_address_disassemble_memory_region_click(
  Sender: TObject);
begin
  memory_browser.disassemblerview.selected_address := faddress;
  memory_browser.Show;
end;

procedure tfrm_changed_addresses.mi_copy_address_to_clipboard_click(Sender: TObject);
var
  list: TStringList;
  i: integer;
begin
  list := TStringList.Create;
  for i := 0 to changedlist.Items.Count - 1 do
    if changedlist.Items[i].Selected then
      list.add(changedlist.Items[i].Caption);

  clipboard.AsText := list.Text;
  list.Free;
end;

procedure tfrm_changed_addresses.mi_copy_value_to_clipboard_click(Sender: TObject);
var
  list: TStringList;
  i: integer;
begin
  list := TStringList.Create;

  for i := 0 to changedlist.Items.Count - 1 do
    if changedlist.Items[i].Selected then
      list.add(changedlist.Items[i].SubItems[0]);

  clipboard.AsText := list.Text;
  list.Free;
end;

procedure tfrm_changed_addresses.mi_change_value_click(Sender: TObject);
var
  i: integer;
  a: ptruint;
  Value: string;

  vartype: t_variable_type;
  ct: t_custom_type;
begin
  Value := '';
  if changedlist.ItemIndex <> -1 then
    Value := changedlist.Items[changedlist.ItemIndex].SubItems[0];

  if not InputQuery(rs_value_change, rs_give_the_new_value, Value) then exit;

  for i := 0 to changedlist.Items.Count - 1 do
  begin
    if changedlist.items[i].Selected then
    begin
      a := symhandler.get_address_from_name(changedlist.items[i].Caption);

      vartype := vt_dword;
      ct := nil;

      ct := t_custom_type(cb_display_type.Items.Objects[cb_display_type.ItemIndex]);
      if ct = nil then
      begin
        case cb_display_type.ItemIndex of
          cb_display_type_index_byte: vartype := vt_byte;
          cb_display_type_index_word: vartype := vt_word;
          cb_display_type_index_dword: vartype := vt_dword;
          cb_display_type_index_qword: vartype := vtQWord;
          cb_display_type_index_single: vartype := vt_single;
          cb_display_type_index_double: vartype := vt_double;
          cb_display_type_index_pointer:
          begin
            if processhandler.is64Bit then
              vartype := vtQWord
            else
              vartype := vt_dword;
          end
        end;
      end
      else
        vartype := vt_custom;

      parse_string_and_write_to_address(Value, a, vartype, False, ct);
    end;
  end;

end;

function tfrm_changed_addresses.check_filter(entry: t_address_entry): boolean;
begin
  if current_filter_func = -1 then exit(True);

  lua_set_current_context_state(0, entry.fcontext, filter_extra_regs);
  lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, current_filter_func);
  if lua_pcall(lua_vm, 0, 1, 0) = 0 then
  begin
    Result := lua_toboolean(lua_vm, -1);
    lua_pop(lua_vm, 1);
  end
  else
  begin
    lua_settop(lua_vm, 0);
    Result := False;
  end;

end;

procedure tfrm_changed_addresses.rebuild_list_with_filter;
var
  mi: TMapIterator;
  entry: t_address_entry;
  address: ptruint;
  li: TListItem;
begin
  changedlist.Clear;

  mi := tmapiterator.Create(addresslist);
  mi.First;
  while not mi.eom do
  begin
    mi.GetData(entry);

    if check_filter(entry) then
    begin
      mi.GetID(address);

      li := changedlist.Items.add;
      li.Caption := inttohex(address, 8);
      li.SubItems.Add('');
      li.subitems.add(IntToStr(entry.Count));
      li.Data := entry;
    end;

    mi.Next;
  end;

  refetch_values;
end;

procedure tfrm_changed_addresses.clearFilter;
begin
  if current_filter_func <> -1 then
  begin
    luaL_unref(lua_vm, LUA_REGISTRYINDEX, current_filter_func);
    current_filter_func := -1;
  end;
  current_filter := '';
  mi_set_filter.Caption := rsFilter;
end;

procedure tfrm_changed_addresses.mi_set_filter_click(Sender: TObject);
var
  f: string;
  i: integer;
begin
  f := current_filter;
  if InputQuery(rsFilter, rs_enter_lua_formula, f) then
  begin
    if trim(f) <> '' then
    begin

      if luaL_loadstring(lua_vm, PChar('return ' + f)) = 0 then
      begin
        clearfilter;

        filter_extra_regs := (pos('XMM', f) > 0);
        if not filter_extra_regs then
        begin
          i := pos('FP', f);
          filter_extra_regs := (i > 0) and (i + 2 <= length(f)) and (f[i + 2] in ['0'..'7']);
        end;

        current_filter_func := luaL_ref(lua_vm, LUA_REGISTRYINDEX);
        current_filter := f;

        mi_set_filter.Caption := rsFilter + ' : ' + current_filter;

      end
      else
        MessageDlg('"' + f + '" is invalid', mtError, [mbOK], 0);

      lua_settop(lua_vm, 0);
    end
    else
      clearfilter;

    rebuild_list_with_filter;
  end;
end;

procedure tfrm_changed_addresses.mi_group_clear_click(Sender: TObject);
var
  i: integer;
  e: t_address_entry;
begin
  for i := 0 to Changedlist.Items.Count - 1 do
  begin
    e := t_address_entry(changedlist.items[i].Data);
    e.group := 0;
  end;
end;

procedure tfrm_changed_addresses.mi_mark_as_group_click(Sender: TObject);
var
  i: integer;
  e: t_address_entry;
begin
  for i := 0 to Changedlist.Items.Count - 1 do
    if changedlist.items[i].Selected then
    begin
      e := t_address_entry(changedlist.items[i].Data);

      e.group := tmenuitem(Sender).tag;
    end;

  changedlist.Refresh;
end;

procedure tfrm_changed_addresses.mi_reset_count_click(Sender: TObject);
var
  i: integer;
  ae: t_address_entry;
begin
  for i := changedlist.items.Count - 1 downto 0 do
  begin
    ae := t_address_entry(changedlist.Items[i].Data);
    ae.Count := 0;
  end;

  refetch_values;
end;

procedure tfrm_changed_addresses.mi_scan_for_commonalities_click(Sender: TObject);
var
  i, j, k: integer;
  g0: array of t_address_entry;
  g1: array of t_address_entry;
  g2: array of t_address_entry;
  e: t_address_entry;

  gs: array of t_address_entry;

  f: tfrm_changed_addresses_commonality_scanner;
begin
  setlength(g0, 0);
  setlength(g1, 0);
  setlength(g2, 0);
  setlength(gs, 0);

  for i := 0 to changedlist.items.Count - 1 do
  begin
    e := t_address_entry(changedlist.items[i].Data);
    e.fill_base;

    case e.group of
      0:
      begin
        setlength(g0, length(g0) + 1);
        g0[length(g0) - 1] := e;
      end;

      1:
      begin
        setlength(g1, length(g1) + 1);
        g1[length(g1) - 1] := e;
      end;

      2:
      begin
        setlength(g2, length(g2) + 1);
        g2[length(g2) - 1] := e;
      end;

      else
        raise Exception.Create(rs_invalid_groups);
    end;

    if changedlist.items[i].Selected then
    begin
      setlength(gs, length(gs) + 1);
      gs[length(gs) - 1] := e;
    end;
  end;

  if (length(g1) = 0) and (length(g2) = 0) then
  begin
    if length(gs) > 1 then
    begin
      g1 := gs;

      for i := 0 to length(g1) - 1 do
      begin
        for j := 0 to length(g0) - 1 do
          if g0[j] = g1[i] then
          begin

            for k := j to length(g0) - 2 do
              g0[k] := g0[k + 1];

            setlength(g0, length(g0) - 1);
          end;
      end;

    end
    else
      raise Exception.Create(rs_designate_some_addresses);
  end;

  if (length(g1) > 0) and (length(g2) = 0) then
  begin
    if length(g0) = 0 then raise Exception.Create(format(rs_no_addresses_left_for_group, [1]));
    g2 := g0;
  end
  else
  if (length(g1) = 0) and (length(g2) > 0) then
  begin
    if length(g0) = 0 then raise Exception.Create(format(rs_no_addresses_left_for_group, [1]));
    g2 := g0;
  end;

  f := tfrm_changed_addresses_commonality_scanner.Create(application);
  f.setgroup(1, g1);
  f.setgroup(2, g2);

  f.Show;

  f.initlist;
end;

procedure tfrm_changed_addresses.mi_show_ipt_log_click(Sender: TObject);
var
  f: tfrm_ipt_log_display;
  ae: t_address_entry;
begin
  {$IFDEF WINDOWS}
  if changedlist.Selected=nil then exit;

  ae:=t_address_entry(changedlist.Selected.Data);

  if (ae.ipt.log=nil) then
  begin
    if debuggerthread<>nil then
    begin
      if (not useintelptfordebug) or (not inteliptlogfindwhatroutines) then
      begin
        if messagedlg(rs_needs_ipt_find_what, mtConfirmation, [mbyes,mbno],0)=mryes then
        begin
          useintelptfordebug:=true;
          inteliptlogfindwhatroutines:=true;
          debuggerthread.init_intel_pt_tracing;
        end;
      end;
    end;
  end
  else
  begin
    f:=tfrm_ipt_log_display.create(application);
    f.show;
    f.loadlog('log'+faddress.ToHexString+GetTickCount64.ToHexString, ae.ipt.log, ae.ipt.size, faddress);
  end;
  {$ENDIF}
end;

procedure tfrm_changed_addresses.mi_delete_selected_entries_click(Sender: TObject);
var
  i: integer;
  ae: t_address_entry;
begin
  if changedlist.SelCount >= 1 then
  begin
    if MessageDlg(rs_delete_addresses, rs_are_you_wish_to_delete, mtConfirmation,
      [mbYes, mbNo], 0) = mrYes then
    begin
      i := 0;
      while i < changedlist.items.Count do
      begin
        if changedlist.items[i].Selected then
        begin
          ae := t_address_entry(changedlist.Items[i].Data);

          if addresslist <> nil then
            addresslist.Delete(ae.address);

          if ae <> nil then
            ae.Free;

          changedlist.Items[i].Data := nil;
          changedlist.Items[i].Delete;
        end
        else
          Inc(i);
      end;
    end;
  end;
end;

procedure tfrm_changed_addresses.FormClose(Sender: TObject; var Action: TCloseAction);
var
  temp: dword;
  i: integer;
  ae: t_address_entry;
  x: array of integer;
begin
  if OKButton.Caption = rs_stop then
    OKButton.Click;

  if breakpoint = nil then
    action := caFree
  else
  begin
    Dec(pbreakpoint(breakpoint).referencecount);
    action := cahide;
  end;

  setlength(x, 3);
  x[0] := changedlist.Column[0].Width;
  x[1] := changedlist.Column[1].Width;
  x[2] := changedlist.Column[2].Width;

  saveformposition(self, x);

  try

    self.Name := self.Name + '_tobedeleted' + inttohex(random(65535), 4) + inttohex(
      random(65535), 4) + inttohex(random(65535), 4) + inttohex(random(65535), 4) + '_' +
      inttohex(GetTickCount64, 1);
  except
  end;

end;

procedure tfrm_changed_addresses.FormShow(Sender: TObject);
begin

  defaultcolor := Changedlist.GetDefaultColor(dctFont);

  OKButton.Caption := rs_stop;

  if not hassetsizes then
  begin
    changedlist.Column[0].Width := max(changedlist.Column[0].Width,
      canvas.TextWidth('DDDDDDDDFFFFF'));
    changedlist.Column[1].Width := max(changedlist.Column[1].Width, canvas.TextWidth('9999999.999'));
    changedlist.Column[2].Width := max(changedlist.Column[2].Width, canvas.TextWidth('999999'));

    ClientWidth := max(clientwidth, integer(changedlist.Column[0].Width +
      changedlist.Column[1].Width + changedlist.Column[2].Width + 20));
    hassetsizes := True;
  end;
end;

procedure tfrm_changed_addresses.changedlist_dbl_click(Sender: TObject);
var
  i: integer;
  ad: dword;
  vartype: t_variable_type;
  ct: t_custom_type;
begin
  vartype := vt_dword;
  ct := nil;

  ct := t_custom_type(cb_display_type.Items.Objects[cb_display_type.ItemIndex]);
  if ct = nil then
  begin
    case cb_display_type.ItemIndex of
      cb_display_type_index_byte: vartype := vt_byte;
      cb_display_type_index_word: vartype := vt_word;
      cb_display_type_index_dword: vartype := vt_dword;
      cb_display_type_index_qword: vartype := vtQWord;
      cb_display_type_index_single: vartype := vt_single;
      cb_display_type_index_double: vartype := vt_double;
      cb_display_type_index_pointer:
      begin
        if processhandler.is64Bit then
          vartype := vtQWord
        else
          vartype := vt_dword;
      end
    end;
  end
  else
    vartype := vt_custom;

  for i := 0 to changedlist.Items.Count - 1 do
    if changedlist.Items[i].Selected then
      mainform.addresslist.addaddress(rs_no_description, changedlist.Items[i].Caption,
        [], 0, vartype, cb_display_type.Text);
end;

procedure tfrm_changed_addresses.PopupMenu1Popup(Sender: TObject);
begin
  Showregisterstates1.Enabled := changedlist.selected <> nil;
  Browsethismemoryregion1.Enabled := changedlist.selected <> nil;
  mi_delete_selected_entries.Enabled := changedlist.SelCount > 0;

  mi_dissect.Enabled := changedlist.SelCount > 0;

  micb_show_as_signed.Visible := cb_display_type.ItemIndex in
    [cb_display_type_index_byte, cb_display_type_index_word, cb_display_type_index_dword,
    cb_display_type_index_qword];
  micb_show_as_signed.Enabled := not micb_show_as_hexadecimal.Checked;
end;

procedure tfrm_changed_addresses.refetch_values(specificaddress: ptruint = 0;
  countonly: boolean = False);
var
  i: integer;
  s: string;
  handled: boolean;
  startindex: integer;
  stopindex: integer;

  e: t_address_entry;
begin
  s := '';
  if changedlist.Items.Count > 0 then
  begin
    if Changedlist.TopItem = nil then exit;

    startindex := Changedlist.TopItem.Index;
    stopindex := min(Changedlist.TopItem.Index + changedlist.VisibleRowCount,
      Changedlist.Items.Count - 1);

    for i := startindex to stopindex do
    begin
      e := t_address_entry(changedlist.items[i].Data);

      if (specificaddress <> 0) and (e.address <> specificaddress) then
        continue;

      if not countonly then
      begin
        case cb_display_type.ItemIndex of
          cb_display_type_index_byte: s :=
              read_and_parse_address(e.address, vt_byte, nil, micb_show_as_hexadecimal.Checked,
              micb_show_as_signed.Checked);
          cb_display_type_index_word: s :=
              read_and_parse_address(e.address, vt_word, nil, micb_show_as_hexadecimal.Checked,
              micb_show_as_signed.Checked);
          cb_display_type_index_dword: s :=
              read_and_parse_address(e.address, vt_dword, nil, micb_show_as_hexadecimal.Checked,
              micb_show_as_signed.Checked);
          cb_display_type_index_qword: s :=
              read_and_parse_address(e.address, vtQWord, nil, micb_show_as_hexadecimal.Checked,
              micb_show_as_signed.Checked);
          cb_display_type_index_single: s :=
              read_and_parse_address(e.address, vt_single, nil, micb_show_as_hexadecimal.Checked);
          cb_display_type_index_double: s :=
              read_and_parse_address(e.address, vt_double, nil, micb_show_as_hexadecimal.Checked);
          cb_display_type_index_pointer:
          begin
            if processhandler.is64Bit then
              s := read_and_parse_address(e.address, vtQWord, nil, True)
            else
              s := read_and_parse_address(e.address, vt_dword, nil, True);
          end;

          else
          begin

            s := read_and_parse_address(e.address, vt_custom,
              t_custom_type(cb_display_type.Items.Objects[cb_display_type.ItemIndex]),
              micb_show_as_hexadecimal.Checked, micb_show_as_signed.Checked);
          end;
        end;

      end;

      while Changedlist.Items[i].SubItems.Count < 2 do
        Changedlist.Items[i].SubItems.Add('');

      changedlist.items[i].SubItems[1] := IntToStr(t_address_entry(changedlist.items[i].Data).Count);

      if not countonly then
        Changedlist.Items[i].SubItems[0] := s;
    end;
  end;
end;

procedure tfrm_changed_addresses.Timer1Timer(Sender: TObject);
var
  c: integer;
  s: string;
begin
  refetch_values;
  c := changedlist.Items.Count;

  if c = 1 then
    s := rs_code_accesses_single_address
  else
    s := format(rs_code_accesses_addresses, [c]);

  lbl_info.Caption := s;

end;

procedure tfrm_changed_addresses.showregisterstates1_click(Sender: TObject);
var
  ae: t_address_entry;
begin
  if changedlist.Selected <> nil then
  begin
    with TRegisters.Create(self) do
    begin

      ae := t_address_entry(changedlist.Selected.Data);

      set_context_pointer(ae.context, ae.stack.stack, ae.stack.savedsize);

      Show;
    end;
  end;
end;

procedure tfrm_changed_addresses.browsethismemoryregion1_click(Sender: TObject);
begin
  if changedlist.Selected <> nil then
  begin
    memory_browser.memoryaddress := str_to_q_word_ex('$' + changedlist.Selected.Caption);
    if not memory_browser.Visible then
      memory_browser.Show;
  end;
end;

procedure tfrm_changed_addresses.setAddress(a: ptruint);
var
  a2: ptruint;
  ins: string;
begin
  faddress := a;
  Caption := format(rs_changed_addresses_by, [a]);

  a2 := a;
  disassemble(a2);
  ins := default_disassembler.LastDisassembleData.opcode +
    default_disassembler.LastDisassembleData.parameters;
  edit_code_address.Text := format('%x', [a]);
end;

procedure tfrm_changed_addresses.FormDestroy(Sender: TObject);
var
  i: integer;
  ae: t_address_entry;
begin
  stopDEENGVMWatch();

  for i := 0 to changedlist.Items.Count - 1 do
  begin
    ae := t_address_entry(changedlist.Items[i].Data);
    ae.Free;
  end;

  if addresslist <> nil then
    FreeAndNil(addresslist);

  if address_list_cs <> nil then
    FreeAndNil(address_list_cs);
end;

procedure tfrm_changed_addresses.FormCreate(Sender: TObject);
var
  x: array of integer;
  i: integer;
begin
  fdebuggerinterfacewatchid := -1;
  current_filter_func := -1;
  okbutton.Caption := rs_stop;

  setlength(x, 0);
  if load_form_position(self, x) then
  begin
    if length(x) > 0 then
    begin
      changedlist.Column[0].Width := x[0];
      changedlist.Column[1].Width := x[1];
      changedlist.Column[2].Width := x[2];
      hassetsizes := True;
    end;

  end;

  for i := 0 to custom_types.Count - 1 do
    cb_display_type.Items.AddObject(t_custom_type(custom_types[i]).Name, custom_types[i]);

  address_list_cs := TCriticalSection.Create;
  addresslist := TMap.Create(ituPtrSize, sizeof(pointer));

  mi_show_ipt_log.Visible := system_supports_intel_pt and not hideiptcapability and
    (current_debugger_interface <> nil) and current_debugger_interface.can_use_ipt;

end;

procedure tfrm_changed_addresses.stopdeengvmwatch;
begin
  {$IFDEF windows}
  if deengvmwatchpollthread<>nil then
  begin
    deengvmwatchpollthread.Terminate;
    deengvmwatchpollthread.WaitFor;
    freeandnil(deengvmwatchpollthread);
  end;

  if debuggerinterfacewatchid<>-1 then
  begin
    deengvm_watch_delete(debuggerinterfacewatchid);
    debuggerinterfacewatchid:=-1;
  end;

  if deengvmwatch_unlock<>0 then
  begin
    UnlockMemory(deengvmwatch_unlock);
    deengvmwatch_unlock:=0;
  end;
  {$ENDIF}
end;

procedure tfrm_changed_addresses.setdebuggerinterfacewatchid(id: integer);
begin
  {$IFDEF windows}
  fdebuggerinterfacewatchid:=id;

  if id<>-1 then
  begin
    if deengvmwatchpollthread<>nil then
      freeandnil(deengvmwatchpollthread);

    deengvmwatchpollthread:=TDEENGVMWatchExecutePollThread.Create(true);
    deengvmwatchpollthread.id:=id;
    deengvmwatchpollthread.fca:=self;
    deengvmwatchpollthread.Start;
  end;
  {$ENDIF}
end;

initialization
  {$i formChangedAddresses.lrs}

end.
