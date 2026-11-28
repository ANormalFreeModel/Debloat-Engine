unit frmEditHistoryUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ComCtrls, ExtCtrls, Menus, NewKernelHandler, syncobjs,
  symbolhandler, lua, lauxlib, lualib, betterControls;

type

  tfrm_edit_history = class(TForm)
    Button1: TButton;
    cb_log_writes: TCheckBox;
    edt_max_write_log_size: TEdit;
    wl_image_list: TImageList;
    Label1: TLabel;
    lv_write_log: TListView;
    mi_undo: TMenuItem;
    Panel1: TPanel;
    PopupMenu1: TPopupMenu;
    Timer1: TTimer;
    procedure Button1Click(Sender: TObject);
    procedure cb_log_writes_change(Sender: TObject);
    procedure edt_max_write_log_size_change(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_write_log_dbl_click(Sender: TObject);
    procedure mi_undo_click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
  public

    procedure refresh_write_log_view;
  end;

  t_write_log_entry = class
  public
    id: integer;
    address: ptruint;
    originalsize: dword;
    originalbytes: pbyte;

    newsize: dword;
    newbytes: pbyte;
    destructor Destroy; override;
  end;

var
  frm_edit_history: tfrm_edit_history;
  log_writes: boolean = False;

procedure add_write_log_entry_to_list(wle: t_write_log_entry);
procedure set_max_write_log_size(size: integer);
procedure clear_write_log;
procedure undo_last_write;

procedure initialize_lua_write_log;

function has_address_been_changed(address: ptruint): boolean;
function has_address_been_changed_range(startaddress, stop_address: ptruint): boolean;

procedure undowrite(address: ptruint); overload;

implementation

{$R *.lfm}

uses MemoryBrowserFormUnit, ProcessHandlerUnit, globals, luahandler, LuaClass,
  LuaByteTable, LuaObject, maps;

var
  nextid: integer;
  writelog: TList;
  writelogmap: TMap;
  writelogcs: TCriticalSection;
  maxwritelogsize: integer = 250;

destructor t_write_log_entry.Destroy;
begin
  if originalbytes <> nil then
    FreeMemAndNil(originalbytes);

  if newbytes <> nil then
    FreeMemAndNil(newbytes);

  inherited Destroy;
end;

procedure remove_bytes_from_write_log_map(wle: t_write_log_entry);
var
  i: integer;
  Data: TObject;
  a: ptruint;
  oldwle: t_write_log_entry;
begin
  for i := 0 to wle.newsize - 1 do
  begin
    a := wle.address + i;
    if writelogmap.GetData(a, Data) then
    begin
      if Data is t_write_log_entry then
        writelogmap.Delete(a)
      else
      begin
        TList(Data).Remove(wle);
        if TList(Data).Count = 1 then
        begin
          oldwle := t_write_log_entry(TList(Data)[0]);
          TList(Data).Free;
          writelogmap.SetData(a, oldwle);
        end;
      end;
    end;
  end;
end;

procedure erase_write_log_entry(i: integer);
var
  wle: t_write_log_entry;
begin

  writelogcs.Enter;
  try
    if i < writelog.Count then
    begin
      wle := writelog[i];
      writelog.Delete(i);
      remove_bytes_from_write_log_map(wle);
      wle.Free;

    end;

  finally
    writelogcs.Leave;
  end;
end;

procedure clear_write_log;
begin
  while writelog.Count > 0 do
    erase_write_log_entry(writelog.Count - 1);

  writelogmap.Clear;

end;

procedure add_bytes_to_write_log_map(wle: t_write_log_entry);
var
  i: integer;
  Data: TObject;

  newlist: TList;
  a: ptruint;
begin
  for i := 0 to wle.newsize - 1 do
  begin
    a := wle.address + i;
    if writelogmap.GetData(a, Data) then
    begin
      if Data is t_write_log_entry then
      begin

        newlist := TList.Create;
        newlist.add(Data);
        newlist.add(wle);

        writelogmap.SetData(a, newlist);
      end
      else
        TList(Data).Add(wle);
    end
    else
      writelogmap.Add(a, wle);
  end;

end;

procedure add_write_log_entry_to_list(wle: t_write_log_entry);
begin
  wle.id := nextid;
  Inc(nextid);

  writelogcs.Enter;
  try
    if writelog.Count > maxwritelogsize then
      erase_write_log_entry(0);

    writelog.Add(wle);

    add_bytes_to_write_log_map(wle);
  finally
    writelogcs.leave;
  end;

  if (MainThreadID = GetCurrentThreadId) and (frm_edit_history <> nil) and
    (not frm_edit_history.Timer1.Enabled) then
    frm_edit_history.Timer1.Enabled := True;

end;

procedure set_max_write_log_size(size: integer);
begin
  maxwritelogsize := size;

  while writelog.Count > maxwritelogsize do
    erase_write_log_entry(0);
end;

procedure undowrite_internal(id: integer); overload;
var
  i: integer;
  wle: t_write_log_entry;
  x: ptruint;
  oldprot: dword;

  old_log_writes: boolean;
  vpe: boolean;
begin
  writelogcs.enter;
  try
    for i := 0 to writelog.Count - 1 do
    begin
      wle := t_write_log_entry(writelog[i]);

      if wle.id = id then
      begin
        vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
          pointer(wle.address), wle.originalsize, PAGE_EXECUTE_READWRITE, oldprot);

        old_log_writes := log_writes;
        log_writes := False;
        WriteProcessMemory(processhandle, pointer(wle.address), wle.originalbytes,
          wle.originalsize, x);
        log_writes := old_log_writes;
        if vpe then VirtualProtectEx(processhandle, pointer(wle.address),
            wle.originalsize, oldprot, oldprot);
        erase_write_log_entry(i);
        break;
      end;
    end;
  finally
    writelogcs.leave;
  end;

  if frm_edit_history <> nil then
    frm_edit_history.refresh_write_log_view;
end;

procedure undowrite(address: ptruint); overload;
var
  Data: TObject;
  list: TList absolute Data;
begin
  if writelogmap.GetData(address, Data) then
  begin
    if Data is t_write_log_entry then
      undowrite_internal(t_write_log_entry(Data).id)
    else
      undowrite_internal(t_write_log_entry(list[list.Count - 1]).id);
  end;
end;

procedure undo_last_write;
begin
  writelogcs.enter;
  try
    if writelog.Count > 0 then
      undowrite_internal(t_write_log_entry(writelog[writelog.Count - 1]).id);
  finally
    writelogcs.leave;
  end;
end;

procedure tfrm_edit_history.refresh_write_log_view;
var
  i, j: integer;
  wle: t_write_log_entry;
  e: tlistitem;

  s: string;

  selectedids: TIntegerSet;
  mainselectedid: integer;
begin
  if lv_write_log.ItemIndex <> -1 then
    mainselectedid := integer(ptruint(lv_write_log.items[lv_write_log.ItemIndex].Data))
  else
    mainselectedid := -1;

  selectedids := [];
  for i := 0 to lv_write_log.Items.Count - 1 do
    if lv_write_log.Items[i].Selected then
      selectedids := selectedids + [integer(ptruint(lv_write_log.Items[i].Data))];

  lv_write_log.BeginUpdate;
  lv_write_log.Clear;
  writelogcs.enter;
  try
    for i := 0 to writelog.Count - 1 do
    begin
      wle := writelog[i];
      e := lv_write_log.Items.Add;
      e.Caption := symhandler.get_name_from_address(wle.address);

      s := '';
      for j := 0 to wle.originalsize - 1 do
        s := s + inttohex(wle.originalbytes[j], 2) + ' ';

      e.SubItems.add(s);

      s := '';
      for j := 0 to wle.newsize - 1 do
        s := s + inttohex(wle.newbytes[j], 2) + ' ';

      e.SubItems.add(s);

      e.Data := pointer(wle);
    end;

  finally
    writelogcs.leave;
  end;

  for i := 0 to lv_write_log.items.Count - 1 do
  begin
    if uintptr(lv_write_log.Items[i].Data) in selectedids then
      lv_write_log.Items[i].selected := True;

    if (mainselectedid <> -1) and (uintptr(lv_write_log.Items[i].Data) = mainselectedid) then
      lv_write_log.ItemIndex := i;
  end;

  lv_write_log.EndUpdate;
end;

procedure tfrm_edit_history.Button1Click(Sender: TObject);
begin
  refresh_write_log_view;
end;

procedure tfrm_edit_history.cb_log_writes_change(Sender: TObject);
begin
  log_writes := cb_log_writes.Checked;
end;

procedure tfrm_edit_history.edt_max_write_log_size_change(Sender: TObject);
var
  v: integer;
begin
  try
    set_max_write_log_size(StrToInt(edt_max_write_log_size.Text));
  except
  end;
end;

procedure tfrm_edit_history.FormShow(Sender: TObject);
begin
  cb_log_writes.Checked := log_writes;
  edt_max_write_log_size.Text := IntToStr(maxwritelogsize);
end;

procedure tfrm_edit_history.lv_write_log_dbl_click(Sender: TObject);
begin
  if lv_write_log.Selected <> nil then
    memory_browser.disassemblerview.selected_address :=
      symhandler.get_address_from_name(lv_write_log.Selected.Caption);
end;

procedure tfrm_edit_history.mi_undo_click(Sender: TObject);
var
  i: integer;
begin
  for i := lv_write_log.items.Count - 1 downto 0 do
  begin
    if lv_write_log.Items[i].Selected then
      undowrite(t_write_log_entry(lv_write_log.Items[i].Data).address);
  end;

end;

procedure tfrm_edit_history.Timer1Timer(Sender: TObject);
begin
  timer1.Enabled := False;
  refresh_write_log_view;
end;

type
  t_write_log = class
  private
    function get_write_log_status: boolean;
    procedure set_write_log_status(status: boolean);
    function get_write_log_size: integer;
    procedure set_write_log_size(size: integer);
  public
  published
    property status: boolean read get_write_log_status write set_write_log_status;
    property logsize: integer read get_write_log_size write set_write_log_size;
  end;

var
  _writelog: t_write_log;

function t_write_log.get_write_log_status: boolean;
begin
  Result := log_writes;
end;

procedure t_write_log.set_write_log_status(status: boolean);
begin
  log_writes := status;
end;

function t_write_log.get_write_log_size: integer;
begin
  Result := maxwritelogsize;
end;

procedure t_write_log.set_write_log_size(size: integer);
begin
  maxwritelogsize := size;
end;

function lua_get_write_log(L: PLua_state): integer; cdecl;
begin
  if _writelog = nil then
    _writelog := t_write_log.Create;

  luaclass_new_class(L, _writelog);
  Result := 1;
end;

function writelog_get_log(L: PLua_state): integer; cdecl;
var
  wle: t_write_log_entry;
  i: integer;
begin
  writelogcs.enter;
  try
    lua_newtable(L);

    for i := 0 to writelog.Count - 1 do
    begin
      lua_pushinteger(L, i);
      lua_newtable(L);
      wle := t_write_log_entry(writelog[i]);

      lua_pushstring(L, 'address');
      lua_pushinteger(L, wle.address);
      lua_settable(L, -3);

      lua_pushstring(L, 'original');
      create_byte_table_from_pointer(L, pbytearray(wle.originalbytes), wle.originalsize);
      lua_settable(L, -3);

      lua_pushstring(L, 'new');
      create_byte_table_from_pointer(L, pbytearray(wle.newbytes), wle.newsize);
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;

    Result := 1;
  finally
    writelogcs.leave;
  end;
end;

procedure writelog_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getLog', writelog_get_log);
end;

procedure initialize_lua_write_log;
begin
  luaclass_register(t_write_log, writelog_add_meta_data);
  lua_register(lua_vm, 'getWriteLog', lua_get_write_log);
end;

function has_address_been_changed(address: ptruint): boolean;
begin
  if log_writes then
    Result := writelogmap.HasId(address)
  else
    Result := False;
end;

function has_address_been_changed_range(startaddress, stop_address: ptruint): boolean;
var
  i: integer;

  startb: ptruint;
  stopb: ptruint;
  wle: t_write_log_entry;
begin
  if stop_address - startaddress < writelog.Count * 4 then
  begin
    while startaddress < stop_address do
    begin
      if has_address_been_changed(startaddress) then
        exit(True);

      Inc(startaddress);
    end;
  end
  else
  begin

    for i := 0 to writelog.Count - 1 do
    begin
      wle := t_write_log_entry(writelog[i]);
      startb := wle.address;
      stopb := wle.address + wle.newsize;

      if ((startaddress < stopb) and (startb < stop_address)) then
        exit(True);
    end;
  end;

  Result := False;

end;

initialization
  writelog := TList.Create;
  writelogmap := TMap.Create(itsPtrSize, sizeof(TObject));
  writelogcs := TCriticalSection.Create;

finalization

  while writelog.Count > 0 do
    erase_write_log_entry(writelog.Count - 1);

  writelog.Free;

  writelogcs.Free;

end.
