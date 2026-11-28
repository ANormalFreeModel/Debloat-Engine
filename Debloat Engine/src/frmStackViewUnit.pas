unit frmStackViewUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  cefuncproc, newkernelhandler, Classes, SysUtils, FileUtil, LResources,
  Forms, Controls, Graphics, Dialogs, StdCtrls, Menus, stacktrace2, Clipbrd, ComCtrls,
  strutils, frmSelectionlistunit, maps, betterControls, contexthandler;

type

  tfrm_stack_view = class(TForm)
    ColorDialog1: TColorDialog;
    find_dialog1: TFindDialog;
    sv_image_list: TImageList;
    lv_stack: TListView;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    mi_add_ref: TMenuItem;
    mi_set_color: TMenuItem;
    mi_find_next: TMenuItem;
    mi_find: TMenuItem;
    mi_lock_and_trace: TMenuItem;
    mi_copy_value: TMenuItem;
    mi_copy_secondary: TMenuItem;
    mi_copy_address: TMenuItem;
    mi_add_esp: TMenuItem;
    mi_add_ebp: TMenuItem;
    PopupMenu1: TPopupMenu;
    procedure find_dialog1_find(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_stack_custom_draw_item(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: boolean);
    procedure lv_stack_dbl_click(Sender: TObject);
    procedure menu_item3_click(Sender: TObject);
    procedure mi_add_ref_click(Sender: TObject);
    procedure mi_set_color_click(Sender: TObject);
    procedure mi_find_click(Sender: TObject);
    procedure mi_lock_and_trace_click(Sender: TObject);
    procedure mi_add_esp_click(Sender: TObject);
    procedure mi_copy_address_click(Sender: TObject);
    procedure PopupMenu1Popup(Sender: TObject);
  private
    c: pointer;
    contexthandler: t_context_info;
    stack: pbyte;
    size: integer;

    allocs: TList;

    colors: TMap;
    stack_reference: ptruint;
  public
    procedure set_context_pointer(c: pointer; stack: pbyte; size: integer);
  end;

var
  frm_stack_view: tfrm_stack_view;

resourcestring
  rs_the_structures_list_is_broken = 'The structures list is broken';
  rs_new_window = '<New window>';
  rs_lock_and_add_to_structure_dissect = 'Lock and add to structure dissect';
  rs_select_the_structure_dissect_window_you_wish_to_add_this_reg =
    'Select the structure' + ' dissect window you wish to add this region to';
  rs_sv_this_stack_view_window_has_allocated_stack_snapshots_etc =
    'This stackview window has allocated stack snapshots in the target process. Do you wish to free them?';

implementation

uses MemoryBrowserFormUnit, StructuresFrm2, frmstacktraceunit, processhandlerunit;

procedure tfrm_stack_view.mi_add_esp_click(Sender: TObject);
begin
  set_context_pointer(c, stack, size);
end;

procedure tfrm_stack_view.mi_copy_address_click(Sender: TObject);
var
  i: integer;
  s: TStringList;
  part: integer;
begin
  part := TMenuItem(Sender).Tag;
  s := TStringList.Create;
  try
    for i := 0 to lv_stack.items.Count - 1 do
    begin
      if lv_stack.items[i].Selected then
      begin
        case part of
          0: s.add(lv_stack.items[i].Caption);
          1, 2: s.add(lv_stack.items[i].SubItems[part - 1]);
          3: s.add(PadRight(lv_stack.items[i].Caption, 20) + ' - ' + PadRight(
              lv_stack.items[i].SubItems[0], 20) + ' - ' + lv_stack.items[i].SubItems[1]);
        end;
      end;
    end;

    Clipboard.AsText := s.Text;
  finally
    s.Free;
  end;
end;

procedure tfrm_stack_view.PopupMenu1Popup(Sender: TObject);
var
  x: ptruint;
  ch: t_context_info;
begin
  ch := get_best_context_handler;
  mi_add_esp.Caption := '(' + ch.stack_pointer_register^.Name + ')';
  mi_add_ebp.Caption := '(' + ch.frame_pointer_register^.Name + ')';

  if lv_stack.selected <> nil then
  begin
    x := ptruint(lv_stack.selected.Data);
    mi_add_ref.Caption := format('(ref+*) Ref will be %x', [x]);
  end;

  mi_add_ebp.Enabled := ch.frame_pointer_register^.getValue(c) <> 0;
  if not mi_add_ebp.Enabled and mi_add_ebp.Checked then mi_add_esp.Checked := True;
end;

procedure tfrm_stack_view.lv_stack_dbl_click(Sender: TObject);
var
  p: tpoint;
  a: ptruint;
begin
  if lv_stack.Selected <> nil then
  begin

    p := lv_stack.ScreenToClient(mouse.CursorPos);

    a := ptruint(lv_stack.selected.Data);

    if p.x > lv_stack.Column[0].Width then
      a := StrToQWord('$' + lv_stack.Selected.SubItems[0]);

    if not memory_browser.Visible then
      memory_browser.Visible := True;

    if p.x > lv_stack.column[1].Width then
      memory_browser.disassemblerview.selected_address := a
    else
      memory_browser.hexview.address := a;
  end;
end;

procedure tfrm_stack_view.menu_item3_click(Sender: TObject);
var
  i: integer;
  s: TStringList;
  f: tfrm_selection_list;

  structurefrm: tfrm_structures2;
  new: boolean;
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

    structurefrm.add_locked_address(contexthandler.stack_pointer_register^.getValue(c),
      stack, size);

    structurefrm.Show;

    if structurefrm.main_struct = nil then
      structurefrm.define_new_structure(size);

  end;

end;

procedure tfrm_stack_view.mi_add_ref_click(Sender: TObject);
begin
  if lv_stack.Selected <> nil then
  begin
    stack_reference := ptruint(lv_stack.selected.Data);
    set_context_pointer(c, stack, size);
  end
  else
    mi_add_esp.Checked := True;
end;

procedure tfrm_stack_view.mi_set_color_click(Sender: TObject);
var
  i: integer;
  a: ptruint;
  oldc, c: tcolor;
begin
  if lv_stack.selected <> nil then
  begin
    a := ptruint(lv_stack.Selected.Data);
    if colors.GetData(a, c) then
      colordialog1.Color := c;

    if ColorDialog1.Execute then
    begin
      c := colordialog1.Color;
      for i := 0 to lv_stack.items.Count - 1 do
      begin
        if lv_stack.items[i].Selected then
        begin
          a := ptruint(lv_stack.items[i].Data);
          if colors.HasId(a) then
            colors.SetData(a, c)
          else
            colors.Add(a, c);
        end;
      end;
    end;

    lv_stack.Refresh;
    lv_stack.Repaint;

  end;
end;

procedure tfrm_stack_view.mi_find_click(Sender: TObject);
begin

  find_dialog1.Execute;
end;

procedure tfrm_stack_view.mi_lock_and_trace_click(Sender: TObject);
var
  x: PtrUInt;
  alloc: pointer;

  f: tfrm_stacktrace;
begin
  if contexthandler = nil then
    contexthandler := get_best_context_handler;

  alloc := VirtualAllocEx(processhandle, nil, size + 1, MEM_COMMIT or MEM_RESERVE, PAGE_READWRITE);
  if alloc <> nil then
  begin
    if allocs = nil then
      allocs := TList.Create;

    WriteProcessMemory(processhandle, pointer(alloc), stack, size, x);

    allocs.Add(alloc);

    f := tfrm_stacktrace.Create(application);
    f.shadowstacktrace(c, alloc, size);
    f.Show;
  end;

end;

procedure tfrm_stack_view.FormDestroy(Sender: TObject);
begin
  colors.Free;
end;

procedure tfrm_stack_view.FormShow(Sender: TObject);
var
  x: array of integer;
  w: integer;
begin
  setlength(x, 3);
  if load_form_position(self, x) then
  begin
    if length(x) >= 3 then
    begin
      lv_stack.Column[0].Width := x[0];
      lv_stack.Column[1].Width := x[1];
      lv_stack.Column[2].Width := x[2];
    end;
  end
  else
  begin
    {$ifdef cpu32}
    lv_stack.Column[0].Width:=lv_stack.Canvas.TextWidth('DDDDDDDD');
    lv_stack.Column[1].Width:=lv_stack.Canvas.TextWidth('DDDDDDDD');
    {$else}
    lv_stack.Column[0].Width := lv_stack.Canvas.TextWidth('DDDDDDDDDDDDDD');
    lv_stack.Column[1].Width := lv_stack.Canvas.TextWidth('DDDDDDDDDDDDDD');

    w := lv_stack.Column[0].Width + lv_stack.Column[1].Width;
    if (lv_stack.ColumnCount > 2) and (lv_stack.Column[2].Visible) then
    begin
      lv_stack.Column[2].Width := lv_stack.Canvas.TextWidth('DDDDDDDDDDDDDD');
      w := w + lv_stack.Column[2].Width;
    end;

    clientwidth := w;
    {$endif}

  end;
end;

procedure tfrm_stack_view.lv_stack_custom_draw_item(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
var
  address: ptruint;
  c: tcolor;
begin
  address := ptruint(item.Data);
  if colors.GetData(address, c) then
    Sender.canvas.brush.color := c;

  DefaultDraw := True;
end;

procedure tfrm_stack_view.FormCreate(Sender: TObject);
begin
  ColorDialog1.color := clWhite;
  colors := TMap.Create(ituPtrSize, sizeof(TColor));
end;

procedure tfrm_stack_view.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var
  x: array of integer;
begin
  setlength(x, 3);
  x[0] := lv_stack.Column[0].Width;
  x[1] := lv_stack.Column[1].Width;
  x[2] := lv_stack.Column[2].Width;

  SaveFormPosition(self, x);
end;

procedure tfrm_stack_view.find_dialog1_find(Sender: TObject);
var
  i: integer;
  s: string;
begin
  mi_find_next.Enabled := True;

  s := lowercase(find_dialog1.FindText);

  lv_stack.MultiSelect := False;

  for i := lv_stack.ItemIndex + 1 to lv_stack.Items.Count - 1 do
  begin
    if (pos(s, lowercase(lv_stack.Items[i].Caption)) > 0) or
      (pos(s, lowercase(lv_stack.Items[i].SubItems[0])) > 0) or
      (pos(s, lowercase(lv_stack.Items[i].SubItems[1])) > 0) then
    begin

      lv_stack.ItemIndex := i;
      lv_stack.Items[lv_stack.ItemIndex].Selected := True;
      lv_stack.Items[lv_stack.ItemIndex].MakeVisible(False);
      lv_stack.Selected := lv_stack.Items[lv_stack.ItemIndex];

      lv_stack.MultiSelect := True;
      exit;
    end;
  end;

  lv_stack.MultiSelect := True;

  beep;
end;

procedure tfrm_stack_view.FormCloseQuery(Sender: TObject; var CanClose: boolean);
var
  r: TModalResult;
  i: integer;
begin
  canclose := True;

  if allocs <> nil then
  begin
    r := messagedlg(rs_sv_this_stack_view_window_has_allocated_stack_snapshots_etc,
      mtConfirmation, [mbYes, mbNo, mbCancel], 0);

    if not (r in [mrYes, mrNo]) then
    begin
      canclose := False;
      exit;
    end;

    if r = mrYes then
    begin

      for i := 0 to allocs.Count - 1 do
        VirtualFreeEx(processhandle, allocs[i], 0, MEM_RELEASE);
    end;

    allocs.Free;
    allocs := nil;

  end;
end;

procedure tfrm_stack_view.set_context_pointer(c: pointer; stack: pbyte; size: integer);
var
  tempstringlist: TStringList;
  p1, p2: integer;
  i: integer;
  s: string;

  address: string;
  Value: string;
  secondary: string;

  li: tlistitem;

  refname: string;
  refaddress: ptruint;
begin
  contexthandler := get_best_context_handler;
  self.c := c;
  self.stack := stack;
  self.size := size;

  tempstringlist := TStringList.Create;
  lv_stack.BeginUpdate;
  lv_stack.Items.BeginUpdate;
  try
    if mi_add_esp.Checked then
    begin
      refname := contexthandler.stack_pointer_register^.Name;
      refaddress := contexthandler.stack_pointer_register^.getValue(c);
    end
    else
    if mi_add_ebp.Checked then
    begin
      refname := contexthandler.frame_pointer_register^.Name;
      refaddress := contexthandler.frame_pointer_register^.getValue(c);
    end
    else
    if mi_add_ref.Checked then
    begin
      refname := ' ';
      refaddress := stack_reference;
    end;

    ce_stacktrace(contexthandler.stack_pointer_register^.getValue(c),
      contexthandler.frame_pointer_register^.getValue(c),
      contexthandler.instruction_pointer_register^.getValue(c), pbytearray(stack),
      size, tempstringlist, True, False, False, 0, refaddress, refname);

    lv_stack.Items.Clear;

    for i := 0 to tempstringlist.Count - 1 do
    begin
      s := tempstringlist[i];

      p1 := posex(' - ', s);
      p2 := posex(' - ', s, p1 + 1);

      address := copy(s, 1, p1);
      Value := copy(s, p1 + 3, p2 - p1 - 3);
      secondary := copy(s, p2 + 3, length(s));

      li := lv_stack.Items.Add;
      li.Caption := address;
      li.SubItems.Add(Value);
      li.subitems.add(secondary);
      li.Data := pointer(tempstringlist.objects[i]);

    end;

  finally
    tempstringlist.Free;
    lv_stack.items.EndUpdate;
    lv_stack.EndUpdate;
  end;
end;

initialization
  {$I frmStackViewUnit.lrs}

end.
