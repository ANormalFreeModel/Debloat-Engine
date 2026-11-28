unit frmMemoryViewExUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLType, LCLIntf,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs,
  ExtCtrls, StdCtrls, ComCtrls, Menus, memdisplay, newkernelhandler, cefuncproc,
  syncobjs, Math, savedscanhandler, foundlisthelper, CustomTypeHandler,
  symbolhandler, inputboxtopunit, commonTypeDefs, GL, GLext, Types, DPIHelper, betterControls;

type
  tmv_compare_method = (cm_or, cm_xor, cm_and);

type
  t_memory_data_source = class(TThread)
  private
    cs: TCriticalSection;
    address: ptruint;
    buf: pbytearray;
    bufsize: integer;
    faddresslistonly: boolean;
    fcompareagainstsavedscan: boolean;
    fvartype: t_variable_type;
    fvarsize: integer;

    compare_method: tmv_compare_method;

    temppagebuf: pbytearray;

    addresslist: t_found_list;
    previous_value_list: t_saved_scan_handler;
    ct: t_custom_type;

  public
    procedure lock;
    procedure unlock;
    procedure setRegion(address: ptruint; buf: pointer; size: integer);
    procedure Execute; override;
    procedure fetchmem;
    procedure setaddresslist(state: boolean; listname: string);
    procedure setcompare(state: boolean; compare_method: tmv_compare_method; listname: string);
    constructor Create(suspended: boolean);
  end;

  TMemEntry = record
    address: PtrUInt;
    size: integer;
  end;

  tfrm_memory_view_ex = class(TForm)
    btn_memmap: TButton;
    cb_addresslist: TComboBox;
    cb_addresslist_only: TCheckBox;
    cbColor: TComboBox;
    cb_compare: TCheckBox;
    cb_saved_list: TComboBox;
    cbType: TComboBox;
    edt_address: TEdit;
    edt_pitch: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    lbl_zoom: TLabel;
    lbl_address: TLabel;
    Panel4: TPanel;
    Panel5: TPanel;
    Panel6: TPanel;
    pb_mem: TPaintBox;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    rbAnd: TRadioButton;
    rb_or: TRadioButton;
    rb_xor: TRadioButton;
    sbVERT: TScrollBar;
    tb_pitch: TTrackBar;
    tb_zoom: TTrackBar;
    procedure btn_memmap_click(Sender: TObject);
    procedure cb_addresslist_change(Sender: TObject);
    procedure cb_addresslist_only_change(Sender: TObject);
    procedure cb_addresslist_drop_down(Sender: TObject);
    procedure cb_compare_change(Sender: TObject);
    procedure cb_saved_list_change(Sender: TObject);
    procedure cb_color_change(Sender: TObject);
    procedure cbTypeChange(Sender: TObject);
    procedure edt_address_key_down(Sender: TObject; var Key: word; Shift: TShiftState);

    procedure edt_pitch_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure panel1_click(Sender: TObject);
    procedure pb_mem_paint(Sender: TObject);
    procedure sb_vert_change(Sender: TObject);
    procedure sb_vert_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure tb_pitch_change(Sender: TObject);
    procedure tb_zoom_change(Sender: TObject);

    procedure md_mouse_down(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: integer);
    procedure md_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure md_mouse_up(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: integer);
    procedure md_mouse_wheel(Sender: TObject; Shift: TShiftState; WheelDelta: integer;
      MousePos: TPoint; var Handled: boolean);
    procedure md_recenter_drag;
  private
    buf: pbytearray;
    bufsize: integer;
    datasource: t_memory_data_source;
    showing_help: boolean;
    mem_map: TList;
    procedure panel1_dbl_click(Sender: TObject);
    function get_compare_method: tmv_compare_method;
    function ondata(newAddress: ptruint; prefered_minimum_size: integer;
      var newbase: pointer; var newsize: integer): boolean;
    procedure update_zoom_text(val: single);
    procedure update_address(val: PtrUInt);
    procedure update_zoom_bar(val: single);
    procedure UpdateScrollbar(val: PtrUInt);
    procedure clear_mem_map;
    procedure md_resize;
  public
    md: t_mem_display;
    procedure display_help;
  end;

implementation

uses MemoryBrowserFormUnit, MainUnit, ProcessHandlerUnit;

  {$R *.lfm}

constructor t_memory_data_source.Create(suspended: boolean);
begin
  cs := tcriticalsection.Create;

  getmem(temppagebuf, 4096);

  inherited Create(suspended);
end;

procedure t_memory_data_source.setcompare(state: boolean; compare_method: tmv_compare_method;
  listname: string);
begin
  if state then
  begin

    cs.Enter;
    try
      if previous_value_list <> nil then
        FreeAndNil(previous_value_list);

      previous_value_list := t_saved_scan_handler.Create(mainform.memscan.get_scan_folder, listname);
      previous_value_list.allow_not_found := True;
      previous_value_list.allow_random_access := True;

      self.compare_method := compare_method;

    finally
      cs.Leave;
    end;

  end;

  fcompareagainstsavedscan := state;
end;

procedure t_memory_data_source.setaddresslist(state: boolean; listname: string);
begin
  if state then
  begin

    cs.Enter;

    try
      if addresslist <> nil then
        FreeAndNil(addresslist);

      addresslist := t_found_list.Create(nil, mainform.memscan, listname);
      addresslist.Initialize;
      fvartype := mainform.memscan.VarType;
      ct := mainform.memscan.CustomType;
      fvarsize := mainform.memscan.Getbinarysize div 8;

    finally
      cs.leave;
    end;
  end;

  faddresslistonly := state;

  fetchmem;
end;

procedure t_memory_data_source.fetchmem;
var
  x: ptrUint;
  a, a2: ptruint;
  s: integer;

  s2: integer;

  p: PByteArray;
  i: qword;
  j: integer;

  toread: integer;
begin
  lock;

  if buf <> nil then
  begin

    a := address;
    i := qword(-1);
    if faddresslistonly then
      i := addresslist.find_closest_address(address - fvarsize + 1);

    toread := bufsize;

    while toread > 0 do
    begin
      s := minX((address + bufsize) - a, 4096 - (a mod 4096));

      x := 0;
      if faddresslistonly then
      begin

        zeromemory(@buf[a - address], s);

        if int64(i) <> -1 then
        begin
          a2 := addresslist.GetAddress(i);

          while (i < addresslist.Count - 1) and (a2 < a - fvarsize + 1) do
          begin
            Inc(i);
            a2 := addresslist.GetAddress(i);
          end;

          while (i < addresslist.Count - 1) and (a2 < a + s) do
          begin

            s2 := fvarsize;
            if integer(a2 - a) < 0 then
            begin
              Dec(s2, integer(a2 - a));
              Inc(a2, integer(a2 - a));
            end;

            if (a2 - a + s2) > s then
            begin
              s2 := s - (a2 - a);
            end;

            if s2 > 0 then
            begin
              x := 0;
              ReadProcessMemory(processhandle, pointer(a2), @buf[a2 - address], s2, x);

              if fcompareagainstsavedscan and (previous_value_list <> nil) then
              begin

                p := previous_value_list.getpointertoaddress(a2, fvartype, ct);
                if p <> nil then
                begin
                  case compare_method of
                    cm_or: for j := 0 to x - 1 do buf[a2 - address + j] := buf[a2 - address + j] or p[j];
                    cm_xor: for j := 0 to x - 1 do buf[a2 - address + j] := buf[a2 - address + j] xor p[j];
                    cm_and: for j := 0 to x - 1 do buf[a2 - address + j] := buf[a2 - address + j] and p[j];

                  end;

                end;

              end;

              Inc(i);
              a2 := addresslist.GetAddress(i);
            end;
          end;
        end;

      end
      else
      begin
        ReadProcessMemory(processhandle, pointer(a), @buf[a - address], s, x);
        if x < s then
          zeromemory(@buf[a - address], s - x);
      end;

      Dec(toread, s);

      a := a + s;
    end;

  end;
  unlock;
end;

procedure t_memory_data_source.Execute;
begin
  while not terminated do
  begin
    sleep(100);

    fetchmem;
  end;
end;

procedure t_memory_data_source.lock;
begin
  cs.enter;
end;

procedure t_memory_data_source.unlock;
begin
  cs.leave;
end;

procedure t_memory_data_source.setRegion(address: ptruint; buf: pointer; size: integer);
begin
  lock;
  self.address := address;
  self.buf := buf;
  bufsize := size;

  fetchmem;
  unlock;

end;

function tfrm_memory_view_ex.ondata(newAddress: ptruint; prefered_minimum_size: integer;
  var newbase: pointer; var newsize: integer): boolean;
begin
  datasource.lock;
  if bufsize < prefered_minimum_size then
  begin
    try
      ReAllocMem(buf, prefered_minimum_size + 4096);
    except
      beep;
    end;

    if buf = nil then
      bufsize := 0
    else
      bufsize := prefered_minimum_size + 4096;
  end;

  datasource.setRegion(newaddress, buf, bufsize);
  datasource.unlock;

  newbase := buf;
  newsize := bufsize;
  Result := newsize >= prefered_minimum_size;
end;

procedure tfrm_memory_view_ex.FormCreate(Sender: TObject);
begin

  mem_map := TList.Create;

  datasource := t_memory_data_source.Create(True);

  md := t_mem_display.Create(self);
  md.onData := ondata;
  md.OnMouseDown := md_mouse_down;
  md.OnMouseUp := md_mouse_up;
  md.OnMouseMove := md_mouse_move;
  md.OnMouseWheel := md_mouse_wheel;
  md.OnDblClick := panel1_dbl_click;
  md.OnClick := panel1_click;
  md.setPitch(1024);
  md.zoom := 1;
  md.Align := alClient;
  md.parent := panel1;

  bufsize := panel1.Height * md.pitch;
  getmem(buf, bufsize);

  datasource.setRegion(memory_browser.hexview.Address and ptruint(not $FFF), buf, bufsize);
  md.setPointer(memory_browser.hexview.Address and ptruint(not $FFF), buf, bufsize);

  update_zoom_bar(md.zoom);
  update_zoom_text(md.zoom);
  update_address(md.address);
  edt_pitch.Text := IntToStr(md.pitch);
  tb_pitch.Position := md.pitch;

  datasource.Start;
end;

procedure tfrm_memory_view_ex.md_resize;
var
  psize, newsize: integer;
  newp: Pointer;
  a: PtrUInt;
begin
  if (not Assigned(md)) then
    exit;
  if (not Assigned(datasource)) then
    exit;

  psize := (trunc(md.Height / md.zoom) + 16) * md.pitch;
  a := md.address;

  if (assigned(md.fOnData) and md.fOnData(a, psize, newp, newsize)) then
  begin
    md.p := newp;
    md.size := newsize;
  end;
end;

procedure tfrm_memory_view_ex.FormShow(Sender: TObject);
begin
  md_resize;

  adjust_combobox_size(cb_addresslist, canvas);
  adjust_combobox_size(cb_saved_list, canvas);

end;

procedure tfrm_memory_view_ex.FormResize(Sender: TObject);
begin
  md_resize;
end;

procedure tfrm_memory_view_ex.clear_mem_map;
var
  i: integer;
  entry: ^TMemEntry;
begin
  if (not Assigned(mem_map)) then
    exit;
  for i := 0 to mem_map.Count - 1 do
  begin
    entry := mem_map[i];
    Dispose(entry);
  end;
  mem_map.Clear;
end;

procedure tfrm_memory_view_ex.FormDestroy(Sender: TObject);
begin
  if datasource <> nil then
  begin
    datasource.Terminate;
    datasource.WaitFor;
    FreeAndNil(datasource);
  end;
  clear_mem_map;
end;

procedure tfrm_memory_view_ex.FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
begin
  if (key = VK_F1) then
  begin
    if (not showing_help) then
    begin
      showing_help := True;
      display_help;
      showing_help := False;
    end;
  end
  else if (key = VK_ESCAPE) then
    self.Close
  else if (key = VK_F5) then
    edt_address.SetFocus
  else if (key = Ord('g')) then
  begin
    if (ssCtrl in Shift) then
      edt_address.SetFocus;
  end;
end;

procedure tfrm_memory_view_ex.panel1_click(Sender: TObject);
begin
  sbVERT.SetFocus;
end;

procedure tfrm_memory_view_ex.pb_mem_paint(Sender: TObject);
var
  i: integer;
  entry: ^TMemEntry;
  max, a, b: double;
  y, y2, tmp, w: integer;
  lasty, lasty2: integer;
begin
  if (not Assigned(mem_map)) then
    exit;
  max := High(UINT);
  if (processhandler.is64Bit) then
    max := High(PtrUint);
  max := max / pb_mem.Height;
  if (max = 0) then
    exit;
  lasty := -1;
  lasty2 := -1;
  pb_mem.Canvas.Brush.Color := clDefault;
  pb_mem.Canvas.Clear;
  pb_mem.Canvas.Brush.Color := clRed;
  w := pb_mem.Width;
  for i := 0 to mem_map.Count - 1 do
  begin
    entry := mem_map[i];
    a := entry.address;
    b := a / max;
    y := Trunc(b);
    b := (a + entry.size) / max;
    y2 := trunc(b);
    if (y = lasty) then
    begin
      if (y2 = lasty2) then
        continue;
    end;
    tmp := y2;
    if (y2 = y) then
      tmp := y + 1;
    pb_mem.Canvas.FillRect(0, y, w, tmp);
    lasty := y;
    lasty2 := y2;
  end;
end;

procedure tfrm_memory_view_ex.sb_vert_change(Sender: TObject);
var
  i: integer;
  x, y: PtrUInt;
begin
  if (not Assigned(processhandler)) then
    exit;
  y := sbVERT.Max;
  if (y = 0) then
    exit;
  x := $FFFFFFFF;
  if (processhandler.is64Bit) then
    x := PtrUInt(-1);
  x := x div y;
  i := sbVERT.Position;
  x := x * i;
  md.MoveTo(0, 0);
  md.setPointer(x);
  update_address(x);
end;

procedure tfrm_memory_view_ex.sb_vert_key_down(Sender: TObject; var Key: word;
  Shift: TShiftState);
var
  i: integer;
  start_address, end_address, next_address: PtrUInt;
  entry: ^TMemEntry;
  found: boolean;
  Next: boolean;

  function is_range_valid(a, b: PtrUInt): boolean;
  var
    i: integer;
  begin
    Result := False;
    for i := 0 to mem_map.Count - 1 do
    begin
      entry := mem_map[i];
      if (entry.address >= a) then
      begin
        if (entry.address <= b) then
        begin
          Result := True;
          break;
        end;
      end;
      if ((entry.address + entry.size) >= a) then
      begin
        if ((entry.address + entry.size) <= b) then
        begin
          Result := True;
          break;
        end;
      end;
      if (a >= entry.address) then
      begin
        if (b <= (entry.address + entry.size)) then
        begin
          Result := True;
          break;
        end;
      end;
    end;
  end;

  procedure do_normal_scroll;
  var
    delta: PtrUInt;
    a, b, c: longword;
  begin
    if (processhandler.is64Bit) then
    begin
      delta := end_address - start_address;
    end
    else
    begin
      a := start_address;
      b := end_address;
      c := b - a;
      delta := c;
    end;
    case key of
      VK_RIGHT, VK_DOWN: delta := delta div 4;
      VK_LEFT, VK_UP: delta := -delta div 4;
      VK_NEXT: delta := (delta * 15) div 16;
      VK_PRIOR: delta := -(delta * 15) div 16;
    end;
    next_address := start_address + delta;
  end;

begin
  if (not (key in [VK_NEXT, VK_PRIOR, VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN])) then
    exit;
  if (not assigned(mem_map)) then
    exit;

  found := False;

  start_address := md.get_address_from_screen_position(0, 0);
  end_address := md.get_address_from_screen_position(0, md.Height - 1);

  next_address := start_address;

  if (is_range_valid(start_address, end_address) or (mem_map.Count = 0)) then
  begin
    do_normal_scroll;
    found := True;
  end
  else
  begin
    next_address := start_address;
    Next := False;
    if (key in [VK_NEXT, VK_RIGHT, VK_DOWN]) then
      Next := True;

    if (Next) then
    begin
      for i := 0 to mem_map.Count - 1 do
      begin
        entry := mem_map[i];
        if (entry.address > end_address) then
        begin
          next_address := entry.address;
          found := True;
          break;
        end;
      end;
      if (not found) then
      begin
        if (mem_map.Count > 0) then
        begin
          entry := mem_map[0];
          next_address := entry.address;
        end
        else
          do_normal_scroll;
        found := True;
      end;
    end
    else
    begin
      for i := mem_map.Count - 1 downto 0 do
      begin
        entry := mem_map[i];
        if ((entry.address + entry.size) < start_address) then
        begin
          next_address := entry.address + entry.size;
          found := True;
          break;
        end;
      end;
      if (not found) then
      begin
        if (mem_map.Count > 0) then
        begin
          entry := mem_map[mem_map.Count - 1];
          next_address := entry.address;
        end
        else
          next_address := 0;
        found := True;
      end;
    end;
  end;

  if (found) then
  begin
    md.MoveTo(0, 0);
    md.setPointer(next_address);
    update_address(next_address);
    UpdateScrollbar(next_address);
    key := 0;
  end;
end;

procedure tfrm_memory_view_ex.cb_addresslist_only_change(Sender: TObject);
begin
  cb_addresslist.Enabled := cb_addresslist_only.Checked;
  cb_compare.Enabled := cb_addresslist_only.Checked;
  cb_saved_list.Enabled := cb_addresslist_only.Checked;

  if datasource <> nil then
    datasource.setaddresslist(cb_addresslist_only.Checked, 'TMP');
end;

procedure tfrm_memory_view_ex.cb_addresslist_change(Sender: TObject);
begin
  if cb_addresslist.ItemIndex = 0 then
    datasource.setaddresslist(cb_addresslist_only.Checked, 'TMP')
  else
    datasource.setaddresslist(cb_addresslist_only.Checked, cb_addresslist.Text);
end;

procedure tfrm_memory_view_ex.btn_memmap_click(Sender: TObject);
var
  mbi: _MEMORY_BASIC_INFORMATION;
  address: PtrUInt;
  mappedfilename: string;
  kernelmode: boolean = False;
  entry: ^TMemEntry;
begin
  if (not Assigned(md)) then
    exit;
  if (not Assigned(mem_map)) then
    exit;

  if dbk_loaded then
    kernelmode := ssCtrl in GetKeyShiftState;

  clear_mem_map;

  address := 0;
  mbi.RegionSize := $1000;
  while (get_region_info(processhandle, pointer(address), mbi, sizeof(mbi), mappedfilename) <> 0) and
    ((address + mbi.RegionSize) > address) do
  begin
    if (mbi.State = MEM_COMMIT) then
    begin
      New(entry);
      entry.address := address;
      entry.size := mbi.RegionSize;
      mem_map.Add(Pointer(entry));
    end;

    Inc(address, mbi.RegionSize);
    if not kernelmode then
    begin
      if processhandler.is64Bit then
      begin
        {$IFDEF CPU64}
        if (address>=QWORD($8000000000000000)) then exit;
        {$ENDIF}
      end
      else
      if (address >= $80000000) then exit;
    end;
  end;
  pb_mem.Repaint;
end;

procedure tfrm_memory_view_ex.cb_addresslist_drop_down(Sender: TObject);
begin
  TComboBox(Sender).Items.Clear;
  TComboBox(Sender).DropDownCount := mainform.memscan.getsavedresults(TComboBox(Sender).Items) + 1;
  TComboBox(Sender).Items.Insert(0, 'Current scanlist');
end;

function tfrm_memory_view_ex.get_compare_method: tmv_compare_method;
begin
  Result := cm_or;
  if rb_xor.Checked then
    Result := cm_xor
  else
  if rbAnd.Checked then
    Result := cm_and;

end;

procedure tfrm_memory_view_ex.cb_compare_change(Sender: TObject);
begin
  cb_saved_list.Enabled := cb_compare.Checked;
  rb_or.Enabled := cb_compare.Checked;
  rbAnd.Enabled := cb_compare.Checked;
  rb_xor.Enabled := cb_compare.Checked;

  datasource.setcompare(cb_compare.Checked, get_compare_method, 'TMP');
end;

procedure tfrm_memory_view_ex.cb_saved_list_change(Sender: TObject);
begin
  if cb_saved_list.ItemIndex = 0 then
    datasource.setcompare(cb_compare.Checked, get_compare_method, 'TMP')
  else
    datasource.setcompare(cb_compare.Checked, get_compare_method, cb_saved_list.Text);
end;

procedure tfrm_memory_view_ex.cb_color_change(Sender: TObject);
begin
  case cbcolor.ItemIndex of
    0: md.setFormat(GL_COLOR_INDEX);
    1: md.setFormat(GL_RGB);
    2: md.setFormat(GL_BGR);
    3: md.setFormat(GL_RGBA);
    4: md.setFormat(GL_BGRA);
  end;
end;

procedure tfrm_memory_view_ex.cbTypeChange(Sender: TObject);
begin

  case cbtype.ItemIndex of
    0: md.setType(GL_UNSIGNED_BYTE);
    1: md.setType(GL_UNSIGNED_SHORT);
    2: md.setType(GL_SHORT);
    3: md.setType(GL_UNSIGNED_INT);
    4: md.setType(GL_INT);
    5: md.setType(GL_FLOAT);
    6: md.setType(GL_UNSIGNED_BYTE_3_3_2);
    7: md.setType(GL_UNSIGNED_BYTE_2_3_3_REV);
    8: md.setType(GL_UNSIGNED_SHORT_5_6_5);
    9: md.setType(GL_UNSIGNED_SHORT_5_6_5_REV);
    10: md.setType(GL_UNSIGNED_SHORT_4_4_4_4);
    11: md.setType(GL_UNSIGNED_SHORT_4_4_4_4_REV);
    12: md.setType(GL_UNSIGNED_SHORT_5_5_5_1);
    13: md.setType(GL_UNSIGNED_SHORT_1_5_5_5_REV);
    14: md.setType(GL_UNSIGNED_INT_8_8_8_8);
    15: md.setType(GL_UNSIGNED_INT_8_8_8_8_REV);
    16: md.setType(GL_UNSIGNED_INT_10_10_10_2);
    17: md.setType(GL_UNSIGNED_INT_2_10_10_10_REV);
  end;
end;

procedure tfrm_memory_view_ex.panel1_dbl_click(Sender: TObject);
var
  c: tpoint;
  address: ptruint;
begin
  c := md.ScreenToClient(mouse.cursorpos);
  address := md.get_address_from_screen_position(c.x, c.y);
  memory_browser.hexview.Address := address;
  memory_browser.Show;
end;

procedure tfrm_memory_view_ex.edt_pitch_change(Sender: TObject);
var
  newpitch: integer;
  cb: TNotifyEvent;
  x: integer;
begin
  try
    newpitch := StrToInt(edt_pitch.Caption);
    md.setPitch(newpitch);
    edt_pitch.Font.Color := clDefault;
    if (md.fPitch <> newpitch) then
    begin
      cb := edt_pitch.OnChange;
      edt_pitch.OnChange := nil;
      edt_pitch.Caption := IntToStr(md.fPitch);
      edt_pitch.OnChange := cb;
    end;
    md_resize;
    cb := tb_pitch.OnChange;
    tb_pitch.OnChange := nil;
    x := md.fPitch;
    if (x > tb_pitch.Max) then
      x := tb_pitch.Max;
    tb_pitch.Position := x;
    tb_pitch.OnChange := cb;
  except
    edt_pitch.Font.Color := clred;
  end;
end;

procedure tfrm_memory_view_ex.tb_pitch_change(Sender: TObject);
var
  cb: TNotifyEvent;
  pos: integer;
begin
  cb := edt_pitch.OnChange;
  edt_pitch.OnChange := nil;
  pos := tb_pitch.position;
  if ((GetKeyState(VK_CONTROL) and $8000) <> 0) then
    pos := pos * 10;
  edt_pitch.Caption := IntToStr(pos);
  edt_pitch.OnChange := cb;
  md.setPitch(pos);
  md_resize;
end;

procedure tfrm_memory_view_ex.update_zoom_text(val: single);
begin
  lbl_zoom.Caption := Format('Zoom:%f', [val]);
end;

procedure tfrm_memory_view_ex.update_zoom_bar(val: single);
var
  i: integer;
begin
  if (val <= 1) then
  begin
    i := Round(val * 256);
    tb_zoom.Position := i;
  end
  else
  begin
    i := Round(((val - 1) * 8) + 256);
    tb_zoom.Position := i;
  end;
end;

procedure tfrm_memory_view_ex.tb_zoom_change(Sender: TObject);
var
  i: integer;
  tmp: single;
begin
  i := tb_zoom.Position;
  if (i > 256) then
  begin
    tmp := i - 256;
    tmp := tmp / 8;
    tmp := tmp + 1;
    md.zoom := tmp;
  end
  else
  begin
    tmp := i;
    tmp := tmp / 256.0;
    md.zoom := tmp;
  end;
  update_zoom_text(md.zoom);
  md.render;
end;

procedure tfrm_memory_view_ex.UpdateScrollbar(val: PtrUInt);
var
  y: double;
  x: Qword;
  cb: TNotifyEvent;
begin
  if (not Assigned(processhandler)) then
    exit;
  x := $FFFFFFFF;
  if (processhandler.is64Bit) then
    x := qword(-1);
  y := val / x;
  y := Abs(y * sbVERT.Max);
  cb := sbVERT.OnChange;
  sbVERT.OnChange := nil;
  sbVERT.Position := Round(y);
  sbVERT.OnChange := cb;
end;

procedure tfrm_memory_view_ex.update_address(val: PtrUInt);
var
  s: string;
  fmt: string;
begin
  fmt := '%.8X';
  if ((val and $FFFFFFFF00000000) <> 0) then
    fmt := '%.16X';
  s := Format(fmt, [val]);
  edt_address.Caption := s;
  edt_address.SelLength := 0;
end;

procedure tfrm_memory_view_ex.edt_address_key_down(Sender: TObject; var Key: word;
  Shift: TShiftState);
var
  val: PtrUInt;
begin
  if (key = VK_RETURN) then
  begin
    md.MoveTo(0, 0);
    val := symhandler.get_address_from_name(edt_address.Text);
    md.setPointer(val);
    update_address(val);
    UpdateScrollbar(val);
  end;
end;

procedure tfrm_memory_view_ex.md_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  a: PtrUInt;
begin
  if button = mbleft then
  begin
    md.isDragging := True;
    md.DragOrigin.x := x;
    md.DragOrigin.y := y;
    md.pos_origin.x := md.fXpos;
    md.pos_origin.y := md.fYpos;

    md.drag_address := ssCtrl in shift;
    if (md.drag_address) then
      md.address_origin := md.address;
    a := md.get_address_from_screen_position(0, 0);
    update_address(a);
    UpdateScrollbar(a);
  end;
end;

procedure tfrm_memory_view_ex.md_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
var
  a: ptruint;
  newp: pointer;
  newsize: integer;
begin
  if (md.isDragging) then
  begin
    with md do
    begin
      if (drag_address) then
      begin

        a := address_origin - trunc((pos_origin.x - (DragOrigin.x - x)) / zoom) * f_pixel_byte_size;
        if assigned(fOnData) and fOnData(a, size, newp, newsize) then
        begin
          address := a;
          p := newp;
          size := newsize;
          limit_coordinates;
        end;
        render;
      end
      else
        MoveTo(pos_origin.x - (DragOrigin.x - x), pos_origin.y + (DragOrigin.y - y));
      a := md.get_address_from_screen_position(0, 0);
      update_address(a);
      UpdateScrollbar(a);
    end;
  end;
end;

procedure tfrm_memory_view_ex.md_mouse_up(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if button = mbleft then
    md.isDragging := False;

  md.render;
end;

procedure tfrm_memory_view_ex.md_mouse_wheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: integer;
  MousePos: TPoint;
  var Handled: boolean);
var
  oldx, oldy: single;
  tmp: ptruint;
  val: integer;
  a: PtrUInt;
begin
  with md do
  begin
    if (ssctrl in Shift) then
    begin
      oldx := (-fXpos + (MousePos.x)) / fZoom;
      oldy := (fYpos + (MousePos.y)) / fZoom;
      if WheelDelta > 0 then
      begin
        if (fzoom <= 32) then
        begin

          if ssShift in Shift then
            fZoom := fZoom * 1.2
          else
            fZoom := fZoom * 2;

          fXpos := trunc(-oldx * fZoom + (MousePos.x));
          fypos := trunc(oldy * fZoom - (MousePos.y));
        end;
      end
      else if WheelDelta < 0 then
      begin
        if (fZoom > 0.2) then
        begin

          if ssShift in Shift then
            fZoom := fZoom / 1.2
          else
            fZoom := fZoom / 2;

          fXpos := trunc(-oldx * fZoom + (MousePos.x));
          fypos := trunc(oldy * fZoom - (MousePos.y));
        end;
      end;
      update_zoom_text(fZoom);
      update_zoom_bar(fZoom);
    end
    else if (ssshift in Shift) then
    begin
      val := 10;
      if (ssRight in shift) then
        val := 1;
      if (WheelDelta < 0) then
        setPitch(fPitch - (val * f_pixel_byte_size))
      else
        setPitch(fPitch + (val * f_pixel_byte_size));
      edt_pitch.Caption := IntToStr(fPitch);
      tb_pitch.Position := fPitch;
    end
    else
    begin
      val := 1;
      if (ssRight in shift) then
      begin
        val := 4;
        if (ssAlt in shift) then
          val := 40;
      end
      else if (ssAlt in shift) then
        val := 10;
      val := val * (-WheelDelta);
      fYpos := fYpos + val;
    end;

    limit_coordinates;
    setupFont;
    render;
    a := md.get_address_from_screen_position(0, 0);
    update_address(a);
    UpdateScrollbar(a);
  end;
end;

procedure tfrm_memory_view_ex.display_help;
var
  s, msg: string;
begin
  msg := 'ctrl+wheel=zoom'#13#10 + 'shift+wheel=pitch'#13#10 +
    '(+RMB)'#13#10 + 'wheel=scroll'#13#10 + '(+RMB or +alt)'#13#10 +
    'ctrl+click=move address'#13#10;
  s := Format(#13#10'xpos=%d ypos=%d'#13#10 + 'pixelsize=%d'#13#10 +
    'size=%.8X'#13#10 + 'addr=%.8X'#13#10 +
    'width=%d'#13#10 + 'height=%d'#13#10 +
    'ptr=%p'#13#10, [md.fXpos, md.fYpos,
    md.f_pixel_byte_size, md.size,
    md.address, md.Width, md.Height,
    md.p]);
  msg := msg + s;
  MessageBox(self.Handle, pansichar(msg), 'MV HELP', MB_OK
    {$ifdef windows}
or MB_SYSTEMMODAL
    {$endif}
    );
end;

procedure tfrm_memory_view_ex.md_recenter_drag;
var
  p: tpoint;
begin
  if (md.isDragging) then
  begin
    p := self.ScreenToClient(mouse.cursorpos);

    md_mouse_down(self, mbLeft, [], p.x, p.y);
  end;
end;

end.
