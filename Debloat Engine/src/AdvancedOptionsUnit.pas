unit AdvancedOptionsUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLType, math,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}

  symbolhandler, symbolhandlerstructs, LCLIntf, Messages, SysUtils, Classes,
  Graphics, Controls, Forms,
  Dialogs, StdCtrls, Buttons, CEDebugger, Menus, CEFuncProc, ExtCtrls, disassembler,
  SyncObjs, registry, ComCtrls, LResources, NewKernelHandler{$ifdef windows},win32proc{$endif},
  DPIHelper,
  betterControls;

type

  e_advanced_options_duplicate_exception = class(Exception);

  t_advanced_options_code_record = class
  private
  public
    before: array of byte;
    actualopcode: array of byte;
    after: array of byte;
    changed: boolean;
    symbolname: string;
  end;

  t_code_list_entry = class
  private
  public
    code: t_advanced_options_code_record;

    color: TColor;
    constructor Create;
    destructor Destroy; override;
  end;

  t_advanced_options = class(TForm)
    ao_image_list: TImageList;
    ColorDialog1: TColorDialog;
    MenuItem1: TMenuItem;
    mi_new_group: TMenuItem;
    mi_set_color: TMenuItem;
    N4: TMenuItem;
    mi_deengvm_find_what_code_accesses: TMenuItem;
    PopupMenu2: TPopupMenu;
    mi_replace_with_nops: TMenuItem;
    mi_restore_with_original: TMenuItem;
    Remove1: TMenuItem;
    Rename1: TMenuItem;
    Findoutwhatthiscodechanges1: TMenuItem;
    Openthedisassemblerhere1: TMenuItem;
    OpenDialog1: TOpenDialog;
    N1: TMenuItem;
    N2: TMenuItem;
    SaveDialog1: TSaveDialog;
    Replaceall1: TMenuItem;
    Timer1: TTimer;
    Panel1: TPanel;
    Button1: TButton;
    Panel2: TPanel;
    Pausebutton: TSpeedButton;
    Label1: TLabel;
    N3: TMenuItem;
    lv_codelist: TListView;
    procedure Button3Click(Sender: TObject);
    procedure lv_codelist_advanced_custom_draw(Sender: TCustomListView;
      const ARect: TRect; Stage: TCustomDrawStage; var DefaultDraw: boolean);
    procedure lv_codelist_advanced_custom_draw_item(Sender: TCustomListView;
      Item: TListItem; State: TCustomDrawState; Stage: TCustomDrawStage;
      var DefaultDraw: boolean);
    procedure lv_codelist_drag_drop(Sender, Source: TObject; X, Y: integer);
    procedure lv_codelist_drag_over(Sender, Source: TObject; X, Y: integer;
      State: TDragState; var Accept: boolean);
    procedure lv_codelist_resize(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_codelist_start_drag(Sender: TObject; var DragObject: TDragObject);
    procedure mi_new_group_click(Sender: TObject);
    procedure mi_set_color_click(Sender: TObject);
    procedure mi_deengvm_find_what_code_accesses_click(Sender: TObject);
    procedure popup_menu2_popup(Sender: TObject);
    procedure mi_restore_with_original_click(Sender: TObject);
    procedure mi_replace_with_nops_click(Sender: TObject);
    procedure remove1_click(Sender: TObject);
    procedure findoutwhatthiscodechanges1_click(Sender: TObject);
    procedure rename1_click(Sender: TObject);
    procedure findthiscodeinsideabinaryfile1_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure SaveButtonClick(Sender: TObject);
    procedure pausebutton_click(Sender: TObject);
    procedure pausebutton_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure replaceall1_click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
    procedure lv_codelist_dbl_click(Sender: TObject);
    procedure lv_codelist_custom_draw_item(Sender: TCustomListView;
      Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
  private
    plabel: string;

    red: boolean;
    oldpausestate: boolean;
    loaded_form_position: boolean;

    currently_dragged_over_item: TListItem;
    currently_dragged_over_before, currently_dragged_over_after: boolean;

    procedure hotkey(var Message: TMessage); {$ifdef windows}message WM_HOTKEY;{$endif}
    function getCount: integer;
    function getCode(index: integer): t_advanced_options_code_record;
    function getEntry(index: integer): t_code_list_entry;
    function getSelected(index: integer): boolean;
    procedure setSelected(index: integer; state: boolean);
  public
    pausehotkeystring: string;
    pausedbyhotkey: boolean;

    reader: boolean;
    function add_to_code_list(address: ptrUint; sizeofopcode: integer; changed: boolean;
      multiadd: boolean = False): boolean;
    procedure Clear;

  published
    property Count: integer read getCount;
    property code[index: integer]: t_advanced_options_code_record read getCode;
    property entries[index: integer]: t_code_list_entry read getEntry;
    property selected[index: integer]: boolean read getSelected write setSelected;
    property code_list2: TListView read lv_codelist;
  end;

procedure unpause;

var
  advanced_options: t_advanced_options;

resourcestring
  strnotreadable = 'This address is not readable';
  str_not_whatitshouldbe = 'The memory at this address is''nt what it should be! Continue?';

implementation

uses MainUnit, MemoryBrowserFormUnit,
  inputboxtopunit,
  formChangedAddresses,
  formhotkeyunit,
  formsettingsunit,
  MainUnit2,
  ProcessHandlerUnit,
  {$ifdef windows}
  DBK32functions,
  {$endif}
  GDBServerDebuggerInterface,
  DebuggerInterfaceAPIWrapper,
  globals;

resourcestring
  stralreadyinthelist = 'This byte is already part of another opcode already present in the list';
  str_part_of_opcode_in_the_list = 'At least one of these bytes is already in the list';
  str_add_anyhow = 'Add anyhow? (It will break restore and undo if overlapping entries get modified)';
  str_address_already_in_the_list = 'This address is already in the list';
  str_ce_code = 'Code:';
  str_name_ce_code = 'What name do you want to give this code?';
  str_change_of = 'Change of ';
  str_code = 'Code :';

constructor t_code_list_entry.Create;
begin
  color := clWindowText;
end;

destructor t_code_list_entry.Destroy;
begin
  if code <> nil then
    FreeAndNil(code);
  inherited Destroy;
end;

procedure unpause;
begin
  if advanced_options <> nil then
  begin
    if advanced_options.Pausebutton.Down then
    begin
      advanced_options.Pausebutton.Down := False;
      advanced_options.Pausebutton.Click;
    end;

  end;
end;

procedure t_advanced_options.hotkey(var Message: TMessage);
begin
  if Message.wparam = 0 then
  begin
    pausebutton.down := not pausebutton.down;
    pausebutton.Click;
  end;
end;

function t_advanced_options.getCount: integer;
begin
  Result := lv_codelist.Items.Count;
end;

function t_advanced_options.getCode(index: integer): t_advanced_options_code_record;
begin
  Result := nil;
  if entries[index] = nil then exit;
  Result := entries[index].code;
end;

function t_advanced_options.getEntry(index: integer): t_code_list_entry;
begin
  Result := nil;
  if (index < 0) or (index >= Count) then exit;

  Result := t_code_list_entry(lv_codelist.Items[index].Data);
end;

function t_advanced_options.getSelected(index: integer): boolean;
begin
  if (index < 0) or (index >= Count) then exit(False);
  Result := lv_codelist.Items[index].Selected;
end;

procedure t_advanced_options.setSelected(index: integer; state: boolean);
begin
  if (index < 0) or (index >= Count) then exit;
  lv_codelist.Items[index].Selected := state;
end;

procedure t_advanced_options.Clear;
var
  i: integer;
begin
  for i := 0 to lv_codelist.Items.Count - 1 do
    t_code_list_entry(lv_codelist.items[i].Data).Free;

  lv_codelist.Clear;
end;

function t_advanced_options.add_to_code_list(address: ptrUint;
  sizeofopcode: integer; changed: boolean; multiadd: boolean = False): boolean;
var
  i: integer;
  bread: PtrUInt;
  toread, toread2: dword;
  backupbytes: array[0..4] of byte;
  ignore: string;
  address2: ptrUint;

  starta, stopa, startb, stopb: ptrUint;
  modulename, modulebaseaddress: ptrUint;

  ths: thandle;
  me32: MODULEENTRY32;
  x: pchar;
  canceled: boolean;
  D, newstring: string;
  li: tlistitem;

  e: t_code_list_entry;

  msg: string;
begin

  for i := 0 to lv_codelist.Items.Count - 1 do
  begin

    e := t_code_list_entry(lv_codelist.Items[i].Data);
    if e = nil then raise Exception.Create('Codelist entry ' + IntToStr(i) + ' is not initialized');

    if e.code <> nil then
    begin
      try
        starta := symhandler.get_address_from_name(e.code.symbolname);
      except
        continue;
      end;

      stopa := starta + length(e.code.actualopcode) - 1;

      startb := address;
      stopb := address + sizeofopcode - 1;

      if ((starta >= startb) and (starta < stopb)) or ((startb >= starta) and
        (startb < stopa)) then
      begin
        if sizeofopcode = 1 then
          msg := stralreadyinthelist
        else
          msg := str_part_of_opcode_in_the_list;

        if MainThreadID = GetCurrentThreadId then
        begin
          msg := msg + #13#10 + str_add_anyhow;
          if MessageDlg(msg, mtError, [mbYes, mbNo], 0) <> mrYes then exit(False);
        end
        else
          raise e_advanced_options_duplicate_exception.Create(msg);

      end;
    end;
  end;

  address2 := address;
  d := disassemble(address2, ignore);
  split_disassembled_string(d, False, ignore, ignore, d, ignore);

  if changed then
    newstring := str_change_of + d
  else
    newstring := str_code + d;

  if not multiadd then
  begin
    newstring := input_box_top(str_ce_code, str_name_ce_code, newstring, True, canceled);
  end
  else
  begin
    canceled := False;
  end;

  Result := not canceled;

  if not Result then exit;

  if newstring = '' then newstring := str_no_description;

  e := t_code_list_entry.Create;

  bread := 0;
  toread := 5;
  toread2 := 5;
  e.code := t_advanced_options_code_record.Create;

  while bread < toread do
  begin
    toread := toread2;
    readprocessmemory(processhandle, pointer(address - 5 + (5 - toread)), addr(
      backupbytes[0]), toread, bread);
    if bread = toread then
    begin
      setlength(e.code.before, toread);
      for i := 0 to toread - 1 do e.code.before[i] := backupbytes[i];
    end;
    Dec(toread2);
  end;

  setlength(e.code.actualopcode, sizeofopcode);
  readprocessmemory(processhandle, pointer(address), addr(e.code.actualopcode[0]),
    sizeofopcode, bread);

  readprocessmemory(processhandle, pointer(address + sizeofopcode), @backupbytes[0], 5, bread);

  setlength(e.code.after, bread);
  for i := 0 to bread - 1 do e.code.after[i] := backupbytes[i];

  e.code.changed := changed;

  if ssctrl in GetKeyShiftState then
    e.code.symbolname := symhandler.get_name_from_address(address, True, True, False)
  else
    e.code.symbolname := symhandler.get_name_from_address(address, False, True, False);

  li := lv_codelist.Items.Add;
  li.Caption := e.code.symbolname;
  li.SubItems.Add(newstring);
  li.Data := e;

  mainform.editedsincelastsave := True;
end;

procedure t_advanced_options.lv_codelist_resize(Sender: TObject);
begin

end;

procedure t_advanced_options.Button3Click(Sender: TObject);
begin

end;

procedure t_advanced_options.lv_codelist_advanced_custom_draw(Sender: TCustomListView;
  const ARect: TRect; Stage: TCustomDrawStage; var DefaultDraw: boolean);
begin

end;

procedure t_advanced_options.lv_codelist_advanced_custom_draw_item(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; Stage: TCustomDrawStage; var DefaultDraw: boolean);
var
  c: TColor;
  linerect: trect;
  topfix: integer;
begin
  Sender.Canvas.Font.Style := Sender.canvas.font.style - [fsBold];
  Sender.Canvas.Font.Color := t_code_list_entry(item.Data).color;

  if (code[item.index] <> nil) and code[item.index].changed then
  begin
    Sender.Canvas.Font.Color := clred;
    Sender.Canvas.Font.Style := Sender.canvas.font.style + [fsBold];
  end;

  if currently_dragged_over_item = item then
  begin
    linerect := item.DisplayRect(drSelectBounds);

    if currently_dragged_over_before then
    begin
      if item.index = 0 then
        topfix := 1
      else
        topfix := 0;

      Sender.Canvas.Line(0, max(0, linerect.top - 1) + topfix, linerect.right, max(
        0, linerect.top - 1) + topfix);
    end
    else
      Sender.Canvas.Line(0, linerect.bottom - 1, linerect.right, linerect.bottom - 1);
  end;
end;

procedure t_advanced_options.lv_codelist_drag_drop(Sender, Source: TObject; X, Y: integer);
var
  r: trect;
  selectedItems: TList;
  i: integer;
  newindex: integer;

  target: TListItem;
  from: TListItem;

  fi, ti: integer;
begin
  if Source = Sender then
  begin
    currently_dragged_over_item := lv_codelist.GetItemAt(x, y);
    if currently_dragged_over_item <> nil then
    begin
      r := currently_dragged_over_item.DisplayRect(drSelectBounds);
      currently_dragged_over_before := y < r.top + (r.Height div 2);
      currently_dragged_over_after := y > r.top + (r.Height div 2);

      selectedItems := TList.Create;
      for i := 0 to lv_codelist.Items.Count - 1 do
      begin
        if lv_codelist.Items[i].Selected then
          selecteditems.Add(lv_codelist.Items[i]);
      end;

      target := currently_dragged_over_item;

      for i := 0 to selecteditems.Count - 1 do
      begin
        from := tlistitem(selecteditems[i]);
        fi := from.index;
        ti := currently_dragged_over_item.index;

        if from.Index < target.index then
        begin
          if currently_dragged_over_before then
            lv_codelist.Items.Move(fi, max(0, ti - 1))
          else
            lv_codelist.Items.Move(fi, ti);
        end
        else
        if from.Index = target.index then
        begin

        end
        else
        begin
          if currently_dragged_over_before then
            lv_codelist.Items.Move(fi, ti)
          else
            lv_codelist.Items.Move(fi, min(Count - 1, ti + 1));
        end;
      end;

      lv_codelist.ClearSelection;
      for i := 0 to selecteditems.Count - 1 do
        tlistitem(selectedItems[i]).Selected := True;

      mainform.editedsincelastsave := True;
    end;

  end;

  currently_dragged_over_item := nil;
  refresh;
end;

procedure t_advanced_options.lv_codelist_drag_over(Sender, Source: TObject;
  X, Y: integer; State: TDragState; var Accept: boolean);
var
  t: integer;
  r, r2: trect;
begin
  if Source = Sender then
  begin
    currently_dragged_over_item := lv_codelist.GetItemAt(x, y);
    currently_dragged_over_before := False;
    currently_dragged_over_after := False;

    if currently_dragged_over_item <> nil then
    begin
      r := currently_dragged_over_item.DisplayRect(drSelectBounds);

      currently_dragged_over_before := y < r.top + (r.Height div 2);
      currently_dragged_over_after := y > r.top + (r.Height div 2);
    end;

    accept := True;
    lv_codelist.refresh;
  end
  else
  begin
    accept := False;
    currently_dragged_over_item := nil;
  end;
end;

procedure t_advanced_options.FormDestroy(Sender: TObject);
begin
  saveformposition(self);
end;

procedure t_advanced_options.FormResize(Sender: TObject);
begin

end;

procedure t_advanced_options.FormShow(Sender: TObject);
begin
  if not loaded_form_position then
  begin
    Position := podesigned;
    Left := mainform.left - Width;
    Top := mainform.Top + mainform.Height - Height;

    if (Left < 0) or (Top + Height > screen.Height) then
    begin
      left := 0;
      Top := screen.Height - advanced_options.Height;
    end;

    loaded_form_position := True;
  end;
end;

procedure t_advanced_options.lv_codelist_start_drag(Sender: TObject; var DragObject: TDragObject);
begin

end;

procedure t_advanced_options.mi_new_group_click(Sender: TObject);
var
  groupname: string;
  groupcount: integer;
  li: TListitem;
  i: integer;
begin
  groupname := '';
  groupcount := 0;
  for i := 0 to Count - 1 do
    if code[i] = nil then
      Inc(groupcount);

  groupname := 'Group ' + IntToStr(groupcount);

  if InputQuery('Code List', 'New group name:', groupname) then
  begin
    li := lv_codelist.Items.Add;
    li.Data := t_code_list_entry.Create;
    li.Caption := groupname;
  end;
end;

procedure t_advanced_options.mi_set_color_click(Sender: TObject);
var
  i: integer;
  cle: t_code_list_entry;
begin
  if lv_codelist.Selected = nil then exit;

  cle := t_code_list_entry(lv_codelist.selected.Data);
  colordialog1.color := cle.color;
  if colordialog1.Execute then
  begin
    for i := 0 to Count - 1 do
      entries[i].color := colordialog1.Color;
  end;

  lv_codelist.Refresh;
end;

procedure t_advanced_options.mi_deengvm_find_what_code_accesses_click(Sender: TObject);
begin
  {$ifdef windows}
  try
    if code[lv_codelist.ItemIndex]<>nil then
      memory_browser.deengvm_findwhat_thiscode_accesses(symhandler.get_address_from_name(code[lv_codelist.ItemIndex].symbolname));
  except
  end;
  {$endif}
end;

resourcestring
  str_find_what_codeaccesses = 'Find out what addresses this code accesses';
  str_find_what_code_reads = 'Find out what addresses this code reads from';
  str_find_what_code_writes = 'Find out what addresses this code writes to';

procedure t_advanced_options.popup_menu2_popup(Sender: TObject);
var
  offset: ptrUint;
  opcode, desc: string;
  fb, nb: integer;
  seperator: integer;

  mi: tmoduleinfo;
begin

  mi_set_color.Visible := lv_codelist.ItemIndex <> -1;

  if (Count = 0) or (lv_codelist.ItemIndex = -1) or (code[lv_codelist.ItemIndex] = nil) then
  begin
    mi_replace_with_nops.Enabled := False;
    mi_restore_with_original.Enabled := False;
    rename1.Enabled := not ((Count = 0) or (lv_codelist.ItemIndex = -1));
    remove1.Enabled := not ((Count = 0) or (lv_codelist.ItemIndex = -1));
    Openthedisassemblerhere1.Enabled := False;
    Findoutwhatthiscodechanges1.Enabled := False;
    Replaceall1.Enabled := False;
  end else
  begin
    rename1.Enabled := True;
    remove1.Enabled := True;

    Replaceall1.Enabled := True;
    Openthedisassemblerhere1.Enabled := True;

    if code[lv_codelist.ItemIndex].changed then
    begin
      mi_replace_with_nops.Enabled := False;
      mi_restore_with_original.Enabled := True;
      Findoutwhatthiscodechanges1.Enabled := False;
    end else
    begin
      mi_replace_with_nops.Enabled := True;
      mi_restore_with_original.Enabled := False;

      try
        offset := symhandler.get_address_from_name(code[lv_codelist.ItemIndex].symbolname, False);
        opcode := disassemble(offset, desc);
      except
        Findoutwhatthiscodechanges1.Enabled := False;
        exit;
      end;

      Findoutwhatthiscodechanges1.Caption := str_find_what_codeaccesses;
      Findoutwhatthiscodechanges1.Enabled := False;
      fb := pos('[', opcode);
      if fb > 0 then
      begin
        nb := pos(']', opcode);
        if nb > fb then
        begin
          seperator := pos(',', opcode);
          if seperator > -1 then
          begin
            if seperator < fb then
            begin
              reader := True;
              FindOutWhatThisCodeChanges1.Caption := str_find_what_code_reads;
            end
            else
            begin
              reader := False;
              FindOutWhatThisCodeChanges1.Caption := str_find_what_code_writes;
            end;

            Findoutwhatthiscodechanges1.Enabled := True;
          end;
        end;
      end;

      Findoutwhatthiscodechanges1.Enabled := True;
    end;
  end;

  mi_deengvm_find_what_code_accesses.Enabled :=
  {$ifdef windows}
isDEENGVMCapable and Findoutwhatthiscodechanges1.enabled
    {$else}
    False
  {$endif}
  ;
  mi_deengvm_find_what_code_accesses.Caption := 'DEENGVM ' + Findoutwhatthiscodechanges1.Caption;

end;

resourcestring
  strcouldntrestorecode = 'Error when trying to restore this code!';
  strnotthesame = 'The memory at this address isn''t what it should be! Continue?';

procedure t_advanced_options.mi_restore_with_original_click(Sender: TObject);
var
  i, j: integer;
  a, address: ptrUint;
  lengthactualopcode: dword;
  written: PtrUInt;
  original: dword;
  x: dword;
  br: PtrUInt;
  temp: array of byte;
  temp2: array of byte;

  vpe: boolean;
begin
  for i := 0 to lv_codelist.items.Count - 1 do
  begin
    if not Selected[i] then continue;
    if code[i] = nil then continue;

    try
      address := symhandler.get_address_from_name(code[i].symbolname);
    except
      continue;
    end;

    lengthactualopcode := length(code[i].actualopcode);

    setlength(temp, lengthactualopcode);
    setlength(temp2, lengthactualopcode);
    for j := 0 to lengthactualopcode - 1 do
      temp[j] := $90;

    readprocessmemory(processhandle, pointer(Address), @temp2[0], lengthactualopcode, br);

    if br <> lengthactualopcode then
      raise Exception.Create(strNotReadable);

    if not comparemem(@temp[0], @temp2[0], lengthactualopcode) then
    begin

      if not comparemem(@temp[0], @code[i].actualopcode[0], lengthactualopcode) then
      begin

        if messagedlg(strnotthesame, mtWarning, [mbYes, mbNo], 0) = mrNo then exit;
      end
      else
      begin
        code[i].changed := False;
        lv_codelist.Repaint;
        exit;
      end;
    end;

    if system_supports_writable_executable_memory or skip_virtual_protect_ex then
      vpe := (not skip_virtual_protect_ex) and
        VirtualProtectEx(processhandle, pointer(Address), length(code[i].actualopcode),
        PAGE_EXECUTE_READWRITE, original)
    else
    begin
      if (current_debugger_interface is tgdb_server_debugger_interface) then
        tgdb_server_debugger_interface(current_debugger_interface).suspend_process
      else
        ntsuspendProcess(processhandle);

      vpe := (not skip_virtual_protect_ex) and
        VirtualProtectEx(processhandle, pointer(Address), length(code[i].actualopcode),
        PAGE_READWRITE, original);
    end;

    try

      written := 0;
      if (current_debugger_interface is tgdb_server_debugger_interface) and
        gdb_write_process_memory_code_only then
        tgdb_server_debugger_interface(current_debugger_interface).writeBytes(
          address, @code[i].actualopcode[0], length(code[i].actualopcode))
      else
        writeprocessmemory(processhandle, pointer(Address), @code[i].actualopcode[0],
          length(code[i].actualopcode), written);

      if written <> lengthactualopcode then
      begin
        messagedlg(strCouldntrestorecode, mtWarning, [mbOK], 0);
        if vpe then
          VirtualProtectEx(processhandle, pointer(Address), lengthactualopcode, original, x);
        exit;
      end;

      if vpe then VirtualProtectEx(processhandle, pointer(Address), lengthactualopcode, original, x);

    finally
      if not (system_supports_writable_executable_memory or skip_virtual_protect_ex) then
      begin
        if (current_debugger_interface is tgdb_server_debugger_interface) then
          tgdb_server_debugger_interface(current_debugger_interface).resume_process
        else
          ntresumeProcess(processhandle);
      end;
    end;

    {$ifdef windows}
    FlushInstructionCache(processhandle,pointer(Address),lengthactualopcode);
    {$endif}

    code[i].changed := False;
  end;

  lv_codelist.Repaint;

end;

resourcestring
  strcouldntwrite = 'The memory at this address couldn''t be written';
  rsDelete = 'Delete';
  rs_new_name = 'New name';
  rs_give_the_new_name_of_this_entry = 'Give the new name of this entry';
  rs_resume_the_game = 'Resume the game';
  rs_paused = 'paused';
  rs_pause_the_game = 'Pause the game';
  rs_the_memory_at_this_address_couldn_t_be_written =
    'The memory at this address couldn''t be written';
  rs_are_you_sure_you_wish_to_delete_these_entries =
    'Are you sure you wish to delete these entries?';

procedure t_advanced_options.mi_replace_with_nops_click(Sender: TObject);
var
  codelength: integer;
  written: PtrUInt;
  i, index: integer;
  nops: array of byte;
  a: ptrUint;
  b: ptruint;
  original: dword;
  vpe: boolean;
begin

  for index := 0 to lv_codelist.items.Count - 1 do
  begin
    if not Selected[index] then continue;
    if code[index] = nil then continue;

    try
      a := symhandler.get_address_from_name(code[index].symbolname);
    except
      continue;
    end;

    codelength := length(code[index].actualopcode);

    setlength(nops, codelength);
    readprocessmemory(processhandle, pointer(a), @nops[0], codelength, b);
    if b <> dword(codelength) then
      raise Exception.Create(strNotReadable);

    if not comparemem(@nops[0], @code[index].actualopcode[0], codelength) then
      if messagedlg(str_not_whatitshouldbe, mtWarning, [mbYes, mbNo], 0) = mrNo then exit;

    for i := 0 to codelength - 1 do
      nops[i] := $90;

    if system_supports_writable_executable_memory or skip_virtual_protect_ex then
      vpe := (not skip_virtual_protect_ex) and
        VirtualProtectEx(processhandle, pointer(a), codelength, PAGE_EXECUTE_READWRITE, original)
    else
    begin
      if (current_debugger_interface is tgdb_server_debugger_interface) then
        tgdb_server_debugger_interface(current_debugger_interface).suspend_process
      else
        ntsuspendProcess(processhandle);

      vpe := (not skip_virtual_protect_ex) and
        VirtualProtectEx(processhandle, pointer(a), codelength, PAGE_READWRITE, original);
    end;

    try
      if (current_debugger_interface is tgdb_server_debugger_interface) and
        gdb_write_process_memory_code_only then
        tgdb_server_debugger_interface(current_debugger_interface).writeBytes(a,
          @nops[0], codelength)
      else
        writeprocessmemory(processhandle, pointer(a), @nops[0], codelength, written);
      if written <> dword(codelength) then
      begin
        messagedlg(strcouldntwrite, mtError, [mbOK], 0);
        exit;
      end;

      if vpe then
        VirtualProtectEx(processhandle, pointer(a), codelength, original, original);

    finally
      if not (system_supports_writable_executable_memory or skip_virtual_protect_ex) then
      begin
        if (current_debugger_interface is tgdb_server_debugger_interface) then
          tgdb_server_debugger_interface(current_debugger_interface).resume_process
        else
          ntresumeProcess(processhandle);
      end;
    end;

    {$ifdef windows}
    FlushInstructionCache(processhandle,pointer(a),codelength);
    {$endif}

    code[index].changed := True;
  end;
  lv_codelist.Repaint;
end;

procedure t_advanced_options.remove1_click(Sender: TObject);
var
  i, j, index: integer;
  multidelete: boolean;
begin
  if lv_codelist.selected = nil then exit;

  multidelete := lv_codelist.SelCount > 1;
  if multidelete then
  begin
    if Dialogs.messagedlg(rs_are_you_sure_you_wish_to_delete_these_entries,
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then exit;
  end
  else
  begin
    if lv_codelist.selected.SubItems.Count = 0 then
    begin
      if Dialogs.messagedlg(rsDelete + ' ' + lv_codelist.selected.Caption + ' ?',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then exit;
    end
    else
    if Dialogs.messagedlg(rsDelete + ' ' + lv_codelist.selected.SubItems[0] + ' ?',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then exit;
  end;

  lv_codelist.Items.BeginUpdate;
  try

    for index := Count - 1 downto 0 do
    begin
      if lv_codelist.items[index].Selected then
      begin
        entries[index].Destroy;
        lv_codelist.Items.Delete(index);
      end;
    end;

  finally
    lv_codelist.Items.endUpdate;
  end;

end;

procedure t_advanced_options.findoutwhatthiscodechanges1_click(Sender: TObject);
begin
  try
    if code[lv_codelist.ItemIndex] <> nil then
      memory_browser.findwhat_thiscode_accesses(symhandler.get_address_from_name(
        code[lv_codelist.ItemIndex].symbolname));
  except
  end;
end;

procedure t_advanced_options.rename1_click(Sender: TObject);
var
  index: integer;
begin
  index := lv_codelist.ItemIndex;
  if index <> -1 then
  begin
    if t_code_list_entry(lv_codelist.Items[index].Data).code = nil then
      lv_codelist.Items[index].Caption :=
        inputbox(rs_new_name, rs_give_the_new_name_of_this_entry, lv_codelist.Items[index].Caption)
    else
      lv_codelist.Items[index].SubItems[0] :=
        inputbox(rs_new_name, rs_give_the_new_name_of_this_entry, lv_codelist.Items[index].SubItems[0]);
  end;
end;

procedure t_advanced_options.findthiscodeinsideabinaryfile1_click(Sender: TObject);
begin

end;

procedure t_advanced_options.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure t_advanced_options.SaveButtonClick(Sender: TObject);
begin

end;

procedure t_advanced_options.pausebutton_click(Sender: TObject);
var
  i: integer;
  ct: _Context;

  down: boolean;
  x: dword;
begin

  down := pausebutton.down;
  if down = oldpausestate then exit;

  try
    if processhandle = 0 then
    begin
      pausebutton.down := False;
      exit;
    end;

    if down then
    begin
      if processid = getcurrentprocessid then
      begin
        pausebutton.down := False;
        exit;
      end;

      {$ifdef windows}
if (assigned(ntsuspendprocess)) then 
      {$endif}
      begin

        if IsValidHandle(processhandle) then
        begin
          if (current_debugger_interface is tgdb_server_debugger_interface) then
            tgdb_server_debugger_interface(current_debugger_interface).suspend_process
          else
            x := ntsuspendProcess(processhandle);
          {$ifdef windows}
          if (x<>0) and (dbk_loaded) then DBKSuspendProcess(processid);
          {$endif}
        end
        {$ifdef windows}
   else
          if dbk_loaded then
            DBKSuspendProcess(processid)
        {$endif}
        ;
      end;

      pausebutton.Hint := rs_resume_the_game + pausehotkeystring;

      red := False;
      mainform.ProcessLabel.font.Color := clred;

      plabel := mainform.ProcessLabel.Caption;
      mainform.ProcessLabel.Caption := mainform.ProcessLabel.Caption + ' (' + rs_paused + ')';
      timer1.Enabled := True;
    end
    else
    if (not down) then
    begin

      {$ifdef windows}
if assigned(ntresumeprocess) then
      {$endif}
      begin
        if IsValidHandle(processhandle) then
        begin
          if (current_debugger_interface is tgdb_server_debugger_interface) then
            tgdb_server_debugger_interface(current_debugger_interface).resume_process
          else
            x := ntresumeprocess(processhandle);
          {$ifdef windows}
          if (x<>0) and (dbk_loaded) then DBKResumeProcess(processid);
          {$endif}
        end
        {$ifdef windows}
        else
          if dbk_loaded then
            DBKResumeProcess(processid)
        {$endif}
        ;
      end;

      pausebutton.Hint := rs_pause_the_game + pausehotkeystring;

      timer1.Enabled := False;
      mainform.ProcessLabel.Font.Color := clWindowtext;
      mainform.ProcessLabel.Caption := plabel;
    end;

  finally
    oldpausestate := pausebutton.down;
  end;

end;

procedure t_advanced_options.pausebutton_mouse_move(Sender: TObject;
  Shift: TShiftState; X, Y: integer);
begin
  if pausebutton.Down then
    pausebutton.hint := rs_resume_the_game + pausehotkeystring
  else
    pausebutton.hint := rs_pause_the_game + pausehotkeystring;
end;

procedure t_advanced_options.replaceall1_click(Sender: TObject);
var
  codelength: integer;
  written: PtrUInt;
  j, i, index: integer;
  nops: array of byte;
  a: ptrUint;
  b: PtrUInt;
  original: dword;
  mi: TModuleInfo;
  vpe: boolean;
begin

  for j := 0 to lv_codelist.Items.Count - 1 do
  begin
    index := j;
    if code[index] = nil then continue;
    if code[index].changed then continue;

    try
      a := symhandler.get_address_from_name(code[index].symbolname);
    except
      continue;
    end;
    codelength := length(code[index].actualopcode);

    setlength(nops, codelength);
    readprocessmemory(processhandle, pointer(a), @nops[0], codelength, b);
    if b <> dword(codelength) then
      raise Exception.Create(strNotReadable);

    if not comparemem(@nops[0], @code[index].actualopcode[0], codelength) then
      if messagedlg(str_not_whatitshouldbe, mtWarning, [mbYes, mbNo], 0) = mrNo then exit;

    for i := 0 to codelength - 1 do
      nops[i] := $90;

    if system_supports_writable_executable_memory or skip_virtual_protect_ex then
      vpe := (not skip_virtual_protect_ex) and
        VirtualProtectEx(processhandle, pointer(a), codelength, PAGE_EXECUTE_READWRITE, original)
    else
    begin
      if (current_debugger_interface is tgdb_server_debugger_interface) then
        tgdb_server_debugger_interface(current_debugger_interface).suspend_process
      else
        ntSuspendProcess(processhandle);

      vpe := (not skip_virtual_protect_ex) and
        VirtualProtectEx(processhandle, pointer(a), codelength, PAGE_READWRITE, original);
    end;
    try
      if (current_debugger_interface is tgdb_server_debugger_interface) and
        gdb_write_process_memory_code_only then
      begin
        if tgdb_server_debugger_interface(current_debugger_interface).writeBytes(
          a, @nops[0], codelength) then
          written := codelength;
      end
      else
        writeprocessmemory(processhandle, pointer(a), @nops[0], codelength, written);

      if written <> dword(codelength) then
      begin
        messagedlg(rs_the_memory_at_this_address_couldn_t_be_written, mtError, [mbOK], 0);
        exit;
      end;

      if vpe then
        VirtualProtectEx(processhandle, pointer(a), codelength, original, original);
    finally
      if not (system_supports_writable_executable_memory or skip_virtual_protect_ex) then
      begin
        if (current_debugger_interface is tgdb_server_debugger_interface) then
          tgdb_server_debugger_interface(current_debugger_interface).resume_process
        else
          ntResumeProcess(processhandle);
      end;
    end;
    {$ifdef windows}
    FlushInstructionCache(processhandle,pointer(a),codelength);
    {$endif}

    code[index].changed := True;
  end;
  lv_codelist.Repaint;
end;

procedure t_advanced_options.Timer1Timer(Sender: TObject);
begin
  if red then
  begin
    mainform.ProcessLabel.Font.Color := clred;
    red := False;
  end
  else
  begin
    mainform.ProcessLabel.Font.Color := clGreen;
    reD := True;
  end;
end;

resourcestring
  str_select_exe_for3d = 'Select the executable of the Direct-3D game';
  rs_ao_error_while_trying_to_create_the_shared_key_structure_etc =
    'Error while trying to create the shared key structure! (Which efficiently renders this whole feature useless)';
  rs_ao_debloat_engine_failed_to_get_into_the_config_of_selected_program =
    strDebloatEngine + ' failed to get into the config of the selected program.';
  rs_ao_you_can_only_load_exe_files = 'You can only load EXE files';

procedure t_advanced_options.Button4Click(Sender: TObject);
begin

end;

procedure t_advanced_options.FormCreate(Sender: TObject);
var
  x: array of integer;
begin
  {$ifdef windows}
  {$ifdef cpux64}

    if WindowsVersion=wvVista then
      lv_codelist.OnCustomDrawItem:=nil;
  {$endif}
  {$endif}

  setlength(x, 0);
  loaded_form_position := load_form_position(self, x);

  DPIHelper.adjust_speed_button_size(Pausebutton);
end;

procedure t_advanced_options.button2_click(Sender: TObject);
begin

end;

procedure t_advanced_options.panel1_resize(Sender: TObject);
begin

end;

procedure t_advanced_options.lv_codelist_dbl_click(Sender: TObject);
var
  mi: TModuleInfo;
  sn: string;
begin
  try
    if code[lv_codelist.ItemIndex] <> nil then
    begin
      sn := code[lv_codelist.ItemIndex].symbolname;
      memory_browser.disassemblerview.selected_address := symhandler.get_address_from_name(sn);

      if memory_browser.Height < (memory_browser.Panel1.Height + 100) then
        memory_browser.Height := memory_browser.Panel1.Height + 100;
      memory_browser.panel1.Visible := True;
      memory_browser.Show;
    end;

  except
  end;
end;

procedure t_advanced_options.lv_codelist_custom_draw_item(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
begin

end;

initialization
  {$i AdvancedOptionsUnit.lrs}

end.
