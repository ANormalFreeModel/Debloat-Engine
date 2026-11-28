unit addresslist;

{$warn 3057 off}

{$mode DELPHI}

interface

uses
  LCLIntf, LCLType, Classes, SysUtils, Controls, StdCtrls, ComCtrls, ExtCtrls, Graphics,
  Math, MemoryRecordUnit, FPCanvas, CEFuncProc, NewKernelHandler, Menus, dom,
  XMLRead, XMLWrite, symbolhandler, AddresslistEditor, inputboxtopunit,
  frmMemrecComboboxUnit, commonTypeDefs, multilineinputqueryunit, LazUTF8,
  StringHashList, betterControls;

type
  t_treeview_with_scroll = class(TTreeview)
  protected
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure ChildHandlesCreated; override;
  published
    property ScrolledTop;
  end;

  t_themed_header_control = class(THeaderControl)
  public
    theme_enabled: boolean;
    theme_background: TColor;
    theme_text: TColor;
    procedure Paint; override;
    procedure PaintSection(Index: integer); override;
  end;

type
  t_drop_by_listview_event = procedure(Sender: TObject; node: TTreenode;
    attachmode: TNodeAttachMode) of object;
  t_compare_routine = function(a: t_memory_record; b: t_memory_record): integer of object;
  t_mem_rec_change_event = function(Sender: TObject; memrec: t_memory_record): boolean of object;

  TAddresslist = class(TPanel)
  private
    lastSelected: integer;

    header: t_themed_header_control;
    headerpopup: TPopupMenu;

    f_theme_enabled: boolean;
    f_theme_background: TColor;
    f_theme_text: TColor;
    mi_sort_on_click: TMenuItem;
    Treeview: t_treeview_with_scroll;
    currently_dragged_over_node: TTreenode;
    currently_dragged_over_before: boolean;
    currently_dragged_over_after: boolean;
    f_on_drop_by_listview: t_drop_by_listview_event;
    f_on_auto_assembler_edit: t_mem_rec_change_event;

    activesortdirection: boolean;
    descriptionsortdirection: boolean;
    addresssortdirection: boolean;
    valuetypesortdirection: boolean;
    valuesortdirection: boolean;

    AddressListEditor: t_address_list_editor;

    f_checkbox_active_selected_color: TColor;
    f_checkbox_active_color: TColor;

    f_checkbox_selected_color: TColor;
    f_checkbox_color: TColor;
    f_selected_background_color: TColor;
    f_selected_secondary_background_color: TColor;
    fExpandSignColor: TColor;
    f_decrease_arrow_color: TColor;
    f_increase_arrow_color: TColor;

    f_on_description_change: t_mem_rec_change_event;
    f_on_address_change: t_mem_rec_change_event;
    fOnTypeChange: t_mem_rec_change_event;
    f_on_value_change: t_mem_rec_change_event;

    animationtimer: TTimer;
    expandsignsize: integer;

    sortlevel0only: boolean;

    descriptionhashlist: TStringhashList;

    procedure do_animation(Sender: TObject);

    function getTreeNodes: TTreenodes;
    procedure setTreeNodes(t: TTreenodes);

    procedure apply_color_theme;
    procedure advanced_custom_draw_item(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; Stage: TCustomDrawStage; var PaintImages, DefaultDraw: boolean);

    procedure selection_update(Sender: TObject);
    procedure sectiontrack(HeaderControl: TCustomHeaderControl; Section: THeaderSection;
      Width: integer; State: TSectionTrackState);
    procedure sectionClick(HeaderControl: TCustomHeaderControl; Section: THeaderSection);
    procedure FocusChange(Sender: TObject);
    procedure tv_drag_over(Sender, Source: TObject; X, Y: integer; State: TDragState;
      var Accept: boolean);
    procedure tv_drag_drop(Sender, Source: TObject; X, Y: integer);
    procedure tv_drag_end(Sender, Target: TObject; X, Y: integer);
    procedure treeview_on_collapse(Sender: TObject; Node: TTreeNode; var AllowCollapse: boolean);
    procedure treeview_on_expand(Sender: TObject; Node: TTreeNode; var AllowExpansion: boolean);
    procedure treeview_dbl_click(Sender: TObject);
    procedure treeview_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);

    procedure editor_doubleclick(Sender: TObject);
    procedure multi_edit(memrec: t_memory_record);

    procedure descriptiondblclick(node: TTreenode);
    procedure addressdblclick(node: TTreenode);
    procedure typedblclick(node: TTreenode);
    procedure valuedblclick(node: TTreenode);
    procedure value_click(node: TTreenode);
    function GetCount: integer;
    function GetSelcount: integer;
    function get_mem_rec_item_by_index(i: integer): t_memory_record;
    procedure setPopupMenu(menu: TPopupMenu);
    {$warn 3057 off}
    function getPopupMenu: TPopupMenu;
    function get_selected_record: t_memory_record;
    procedure set_selected_record(memrec: t_memory_record);

    function has_selected_parent(memrec: t_memory_record): boolean;

    function cheat_table_node_has_only_auto_assembler_scripts(cheat_table: TDOMNode): boolean;
    procedure cheat_table_node_check_for_relative_address(cheat_table: TDOMNode;
      var has_relative, all_relative: boolean);

    procedure sort(firstnode: ttreenode; compare_routine: TTreeNodeCompare; direction: boolean);
    procedure symbols_loaded(Sender: TObject);
    procedure mi_sort_on_click_click(Sender: TObject);
  public

    procedure rebuild_description_cache;
    procedure memrec_description_change(memrec: t_memory_record;
      olddescription, new_description: string);
    procedure get_address_list(list: TStrings);

    function focused: boolean; override;

    function activecompare(_a: TTreenode; _b: TTreenode): integer;
    procedure sort_by_active;
    function descriptioncompare(_a: TTreenode; _b: TTreenode): integer;
    function descriptioncomparecasesensitive(_a: TTreenode; _b: TTreenode): integer;
    procedure sort_by_description;
    function addresscompare(_a: TTreenode; _b: TTreenode): integer;
    procedure sortByAddress;
    function valuetypecompare(_a: TTreenode; _b: TTreenode): integer;
    procedure sort_by_value_type;
    function valuecompare(_a: TTreenode; _b: TTreenode): integer;
    procedure sort_by_value;

    procedure refresh_custom_types;
    procedure reinterpret_addresses;
    procedure apply_freeze;
    procedure refresh;
    procedure SelectAll;
    procedure save_table_xml_to_node(cheat_entries: TDOMNode; selected_only: boolean = False);
    procedure load_table_xml_from_node(cheat_entries: TDOMNode);
    function get_table_xml_as_text(selected_only: boolean): string;
    procedure add_table_xml_as_text(xml: string; simple_copy_paste: boolean = True);
    procedure DeleteSelected(ask: boolean = True);
    procedure activate_selected(freeze_type: t_freeze_type = ft_frozen);
    procedure deactivate_selected;
    procedure CreateGroup(groupname: string; with_address: boolean = False);
    procedure add_auto_assemble_script(script: string);
    function add_address_manually(initialaddress: string = ''; vartype: t_variable_type = vt_dword;
      custom_type_name: string = ''; focus_on_description: boolean = False): t_memory_record;
    function addaddress(description: string; address: string; const offsets: array of integer;
      offset_count: integer; vartype: t_variable_type; custom_type_name: string = '';
      length: integer = 0; startbit: integer = 0; unicode: boolean = False; node: TTreenode = nil;
      attachmode: TNodeAttachMode = naAdd): t_memory_record;
    function get_record_with_description(description: string): t_memory_record;
    function get_record_with_id(id: integer): t_memory_record;

    function get_unique_memrec_id: integer;

    procedure do_description_change;
    procedure do_address_change;
    procedure doTypeChange;
    procedure do_value_change;

    procedure disable_all_without_execute;
    function get_mouse_highlighted_record: t_memory_record;

    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Items: TTreeNodes read getTreeNodes write SetTreeNodes;

    procedure Clear;

    function get_loaded_table_version: integer;

    property mem_rec_items[Index: integer]: t_memory_record read get_mem_rec_item_by_index;
      default;

    property on_drop_by_listview: t_drop_by_listview_event
      read f_on_drop_by_listview write f_on_drop_by_listview;

    procedure DoAutoSize; override;

    property headers: t_themed_header_control read header;

    procedure set_color_theme(background, Text: TColor);
  published
    property loaded_table_version: integer read get_loaded_table_version;

    property Count: integer read GetCount;
    property SelCount: integer read GetSelCount;
    property selected_record: t_memory_record read get_selected_record write set_selected_record;
    property PopupMenu: TpopupMenu read getPopupMenu write setPopupMenu;

    property checkbox_active_selected_color: TColor
      read f_checkbox_active_selected_color write f_checkbox_active_selected_color;
    property checkbox_active_color: TColor read f_checkbox_active_color
      write f_checkbox_active_color;

    property checkbox_selected_color: TColor read f_checkbox_selected_color
      write f_checkbox_selected_color;
    property checkbox_color: TColor read f_checkbox_color write f_checkbox_color;
    property selected_background_color: TColor read f_selected_background_color
      write f_selected_background_color;
    property selected_secondary_background_color: TColor
      read f_selected_secondary_background_color write f_selected_secondary_background_color;
    property ExpandSignColor: TColor read fExpandSignColor write fExpandSignColor;
    property increase_arrow_color: TColor read f_increase_arrow_color write f_increase_arrow_color;
    property decrease_arrow_color: TColor read f_decrease_arrow_color write f_decrease_arrow_color;
    property mouse_highlighted_record: t_memory_record read get_mouse_highlighted_record;
    property on_description_change: t_mem_rec_change_event
      read f_on_description_change write f_on_description_change;
    property on_address_change: t_mem_rec_change_event
      read f_on_address_change write f_on_address_change;
    property OnTypeChange: t_mem_rec_change_event read fOnTypeChange write fOnTypeChange;
    property OnValueChange: t_mem_rec_change_event read f_on_value_change write f_on_value_change;
    property on_auto_assembler_edit: t_mem_rec_change_event
      read f_on_auto_assembler_edit write f_on_auto_assembler_edit;
  end;

implementation

uses Dialogs, formAddressChangeUnit, TypePopup, PasteTableentryFRM, MainUnit,
  ProcessHandlerUnit, frmEditHistoryUnit, globals, Filehandler, ceregistry,
  memrecDataStructures, opensave;

resourcestring
  rs_do_you_want_to_delete_the_selected_address = 'Do you want to delete the selected address?';
  rs_do_you_want_to_delete_the_selected_addresses =
    'Do you want to delete the selected addresses?';
  rs_change_description = 'Change Description';
  rs_what_will_be_the_new_description = 'What will be the new description?';
  rs_change_value = 'Change Value';
  rs_what_value_to_change_this_to = 'what value to change this to?';
  rs_the_value_could_not_be_parsed = 'The value %s could not be parsed';
  rs_not_all_value_types_could_handle_the_value =
    'Not all value types could handle ' + 'the value %s';
  rs_active = 'Active';
  rs_description = 'Description';
  rs_address = 'Address';
  rs_type = 'Type';
  rsValue = 'Value';
  rs_script = '<script>';
  rs_al_add_address = 'Add address';
  rs_al_no_description = 'No description';
  rs_al_auto_assemble_scritp = 'Auto Assemble script';
  rs_sort_on_click = 'Sort on click';

var
  forbidden_search_descriptions: TStringHashList;

procedure t_treeview_with_scroll.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: integer);
var
  n: TTreenode;
begin

  n := GetNodeAt(X, Y);
  if n <> nil then
  begin
    if (x < n.DisplayTextLeft) then
      x := x + n.DisplayTextLeft + 4;

  end;

  inherited MouseDown(button, shift, x, y);
end;

procedure t_treeview_with_scroll.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;

  if (owner is TAddresslist) and TAddresslist(owner).f_theme_enabled then
    TAddresslist(owner).apply_color_theme;
end;

procedure t_themed_header_control.Paint;
var
  r: trect;
begin
  inherited Paint;

  if theme_enabled then
  begin

    r := GetClientRect;
    if sections.Count > 0 then
      r.left := sections[sections.Count - 1].Right;

    if r.left > clientwidth - 1 then r.left := clientwidth - 1;

    canvas.brush.color := incColor(theme_background, 16);
    canvas.pen.color := incColor(theme_background, 48);
    canvas.FillRect(r);
    canvas.Rectangle(r);
  end;
end;

procedure t_themed_header_control.PaintSection(Index: integer);
var
  r: TRect;
  section: THeaderSection;
  ts: TTextStyle;
begin
  if not theme_enabled then
  begin
    inherited PaintSection(index);
    exit;
  end;

  section := Sections[Index];
  if not section.Visible then exit;
  if section.Right <= section.Left then exit;

  r := rect(section.Left, 0, section.Right, Height);

  case section.State of
    hsHot: canvas.brush.color := incColor(theme_background, 32);
    hsPressed: canvas.brush.color := incColor(theme_background, 48);
    else
      canvas.brush.color := incColor(theme_background, 16);
  end;

  canvas.pen.color := incColor(theme_background, 48);
  canvas.FillRect(r);
  canvas.Rectangle(r);

  canvas.font.Assign(font);
  canvas.font.color := theme_text;

  ts := canvas.TextStyle;
  ts.Alignment := section.Alignment;
  ts.Layout := tlCenter;
  canvas.TextRect(r, r.left + 2, 0, section.Text, ts);
end;

procedure TAddresslist.set_color_theme(background, Text: TColor);
begin
  f_theme_enabled := True;
  f_theme_background := background;
  f_theme_text := Text;
  apply_color_theme;
end;

procedure TAddresslist.apply_color_theme;
begin
  if not f_theme_enabled then exit;

  Color := f_theme_background;
  Font.Color := f_theme_text;

  if treeview <> nil then
  begin
    treeview.Color := f_theme_background;
    treeview.Font.Color := f_theme_text;
    treeview.TreeLineColor := incColor(f_theme_background, 64);
    treeview.Invalidate;
  end;

  checkbox_color := f_theme_text;
  checkbox_selected_color := f_theme_text;
  ExpandSignColor := f_theme_text;

  if header <> nil then
  begin
    header.theme_enabled := True;
    header.theme_background := f_theme_background;
    header.theme_text := f_theme_text;
    header.Invalidate;
  end;
end;

procedure TAddresslist.refresh;
begin
  if treeview <> nil then
    treeview.Refresh;
end;

procedure TAddresslist.Clear;
var
  i: integer;
  item: t_memory_record;
begin

  if self = nil then exit;

  for i := 0 to Count - 1 do
    if (mem_rec_items[i].is_being_edited) or (mem_rec_items[i].async_processing) then exit;

  descriptionhashlist.Clear;

  while Count > 0 do
  begin
    item := mem_rec_items[0];
    if item <> nil then
      item.Free;
  end;

  last_loaded_table_version := current_table_version;
end;

procedure TAddresslist.refresh_custom_types;
var
  i: integer;
begin
  for i := 0 to Count - 1 do
    mem_rec_items[i].refresh_custom_type;
end;

procedure TAddresslist.reinterpret_addresses;
var
  i: integer;
  tn: TTreeNode;
begin

  begin
    refresh_custom_types;

    tn := treeview.Items.GetFirstNode;
    while tn <> nil do
    begin
      t_memory_record(tn.Data).reinterpret_address;
      tn := tn.GetNextSibling;
    end;

  end;

end;

procedure TAddresslist.setPopupMenu(menu: TPopupMenu);
begin
  treeview.popupmenu := menu;
end;

function TAddresslist.getPopupMenu: TPopupMenu;
begin
  Result := treeview.popupmenu;
end;

function TAddresslist.has_selected_parent(memrec: t_memory_record): boolean;
begin
  if memrec.parent = nil then
    Result := False
  else
  begin
    if memrec.parent.isSelected then
      Result := True
    else
      Result := has_selected_parent(memrec.parent);
  end;
end;

procedure TAddresslist.set_selected_record(memrec: t_memory_record);
var
  i: integer;
begin
  for i := 0 to Count - 1 do
    if mem_rec_items[i] = memrec then
    begin
      treeview.Items.SelectOnlyThis(mem_rec_items[i].treenode);
      mem_rec_items[i].isSelected := True;
    end
    else
      mem_rec_items[i].isSelected := False;
end;

function TAddresslist.get_selected_record: t_memory_record;
var
  i: integer;
begin
  Result := nil;
  if treeview.selected <> nil then
    Result := t_memory_record(treeview.selected.Data)
  else
  begin
    for i := 0 to Count - 1 do
      if mem_rec_items[i].isSelected then
        Result := mem_rec_items[i];
  end;
end;

function TAddresslist.GetSelcount: integer;
var
  i: integer;
begin
  Result := 0;
  for i := 0 to Count - 1 do
    if mem_rec_items[i].isSelected then
      Inc(Result);
end;

function TAddresslist.GetCount: integer;
begin
  if treeview <> nil then
    Result := treeview.items.Count
  else
    Result := 0;
end;

function TAddresslist.get_mem_rec_item_by_index(i: integer): t_memory_record;
begin
  if i < treeview.Items.Count then
    Result := t_memory_record(treeview.items[i].Data)
  else
    Result := nil;
end;

procedure TAddresslist.activate_selected(freeze_type: t_freeze_type = ft_frozen);
var
  i: integer;
  allowinc: boolean;
  allowdec: boolean;
begin

  for i := 0 to Count - 1 do
    if mem_rec_items[i].isSelected then
    begin
      mem_rec_items[i].allow_increase := freeze_type = ft_allow_increase;
      mem_rec_items[i].allow_decrease := freeze_type = ft_allow_decrease;
      mem_rec_items[i].active := True;
    end;
end;

procedure TAddresslist.deactivate_selected;
var
  i: integer;
begin
  i := 0;
  while i < Count do
  begin
    if mem_rec_items[i].isSelected then
      mem_rec_items[i].active := False;
    i := i + 1;
  end;
end;

procedure TAddresslist.SelectAll;
var
  i: integer;
begin
  for i := 0 to Count - 1 do
    mem_rec_items[i].isSelected := True;

  refresh;
end;

procedure TAddresslist.DeleteSelected(ask: boolean = True);
var
  i: integer;
  question: string;
  oldindex: integer;
begin

  if Count = 0 then exit;

  if selcount = 0 then exit;
  if selcount = 1 then question := rs_do_you_want_to_delete_the_selected_address
  else
    question := rs_do_you_want_to_delete_the_selected_addresses;

  oldindex := selected_record.treenode.AbsoluteIndex;

  if (not ask) or (messagedlg(question, mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
  begin
    i := 0;
    while i < Count do
    begin
      if mem_rec_items[i].isSelected and (not mem_rec_items[i].is_being_edited) and
        (not mem_rec_items[i].async_processing) then
        mem_rec_items[i].Free
      else
        Inc(i);
    end;
  end;

  if oldindex >= treeview.items.Count then
    oldindex := treeview.items.Count - 1;

  if oldindex > -1 then
    treeview.items[oldindex].Selected := True;

end;

procedure TAddresslist.apply_freeze;
var
  i: integer;
  old_log_writes: boolean;
begin
  if GetCurrentThreadId = MainThreadID then
  begin
    old_log_writes := log_writes;
    log_writes := False;

    blockfilehandlerpopup := True;
  end;

  try
    for i := 0 to Count - 1 do
      mem_rec_items[i].apply_freeze;
  finally
    if GetCurrentThreadId = MainThreadID then
    begin
      log_writes := old_log_writes;
      blockfilehandlerpopup := False;
    end;
  end;
end;

procedure TAddresslist.save_table_xml_to_node(cheat_entries: TDOMNode;
  selected_only: boolean = False);
var
  tn: TTreenode;
  p: TTreenode;
  m: t_memory_record;
begin
  tn := treeview.Items.GetFirstNode;
  while tn <> nil do
  begin
    t_memory_record(tn.Data).getXMLNode(cheat_entries, selected_only);

    if selected_only then
      tn := tn.GetNext
    else
      tn := tn.GetNextSibling;
  end;
end;

procedure TAddresslist.load_table_xml_from_node(cheat_entries: TDOMNode);
var
  current_entry: TDOMNode;
  memrec: t_memory_record;
  i: integer;
begin

  current_entry := cheat_entries.FirstChild;
  while current_entry <> nil do
  begin
    if tdomelement(current_entry).TagName = 'CheatEntry' then
    begin

      memrec := t_memory_record.Create(self);
      memrec.treenode := Treeview.Items.AddObject(nil, '', memrec);

      memrec.set_xm_lnode(current_entry);
    end;
    current_entry := current_entry.NextSibling;
  end;

  for i := 0 to Count - 1 do
    if mem_rec_items[i].ID = -1 then
      mem_rec_items[i].ID := get_unique_memrec_id;
end;

function TAddresslist.get_table_xml_as_text(selected_only: boolean): string;
var
  doc: TXMLDocument;
  cheat_table, cheat_entries: TDOMNode;
  i: integer;
  ms: TMemoryStream;
begin
  Result := '';
  doc := TXMLDocument.Create;

  ms := TMemorystream.Create;

  cheat_table := doc.CreateElement('CheatTable');
  doc.AppendChild(cheat_table);

  cheat_entries := doc.CreateElement('CheatEntries');
  cheat_table.AppendChild(cheat_entries);

  try
    save_table_xml_to_node(cheat_entries, selected_only);
    WriteXMLFile(doc, ms);
    ms.WriteByte(0);

    ms.Position := 0;

    Result := PChar(ms.Memory);
  finally
    doc.Free;
    ms.Free;
  end;
end;

function TAddresslist.cheat_table_node_has_only_auto_assembler_scripts(
  cheat_table: TDOMNode): boolean;
var
  cheat_entries, current_entry: TDOMNode;
  vtnode: TDOMNode;
begin
  Result := True;

  cheat_entries := cheat_table.FindNode('CheatEntries');
  if cheat_entries <> nil then
  begin
    current_entry := cheat_entries.FirstChild;
    while current_entry <> nil do
    begin
      vtnode := current_entry.findnode('VariableType');
      if (vtnode = nil) or (string_to_variable_type(vtnode.TextContent) <> vt_auto_assembler) then
      begin
        Result := False;
        exit;
      end;
      current_entry := current_entry.NextSibling;
    end;
  end;
end;

procedure _cheat_table_node_check_for_relative_address(cheat_table: TDOMNode;
  var has_relative, all_relative: boolean);
var
  cheat_entries, current_entry: TDOMNode;
  addrnode: TDOMNode;
  s: string;
begin

  cheat_entries := cheat_table.FindNode('CheatEntries');
  if cheat_entries <> nil then
  begin
    current_entry := cheat_entries.FirstChild;
    while current_entry <> nil do
    begin
      addrnode := current_entry.findnode('Address');
      if (addrnode <> nil) and (addrnode.TextContent <> '') then
      begin
        s := trim(addrnode.TextContent);
        if (s <> '') and (s[1] in ['-', '+']) then
          has_relative := True
        else
          all_relative := False;
      end;

      if has_relative and (not all_relative) then exit;

      if current_entry.findnode('CheatEntries') <> nil then
        _cheat_table_node_check_for_relative_address(current_entry, has_relative, all_relative);

      current_entry := current_entry.NextSibling;
    end;
  end;
end;

procedure TAddresslist.cheat_table_node_check_for_relative_address(cheat_table: TDOMNode;
  var has_relative, all_relative: boolean);
begin
  has_relative := False;
  all_relative := True;
  _cheat_table_node_check_for_relative_address(cheat_table, has_relative, all_relative);
end;

procedure TAddresslist.add_table_xml_as_text(xml: string; simple_copy_paste: boolean = True);
var
  doc: TXMLDocument;
  insertafter: TTreenode;
  memrec: t_memory_record;

  cheat_table: TDOMNode;
  cheat_entries: TDOMNode;

  current_entry: TDOMNode;

  s: TMemoryStream;

  replace_find: string;
  replace_with: string;
  changeoffsetstring: string;
  changepointerlastoffsetstring: string;
  change_offset: int64;
  changepointerlastoffset: int64;
  i: integer;
  childrenaswell: boolean;
  relativeaswell: boolean;
  has_relative, all_relative: boolean;
begin
  doc := nil;
  s := nil;
  relativeaswell := False;

  s := TMemoryStream.Create;
  s.WriteBuffer(xml[1], length(xml));
  s.position := 0;

  try
    try
      ReadXMLFile(doc, s);

      insertafter := treeview.Selected;

      cheat_table := doc.FindNode('CheatTable');
      if cheat_table <> nil then
      begin
        cheat_entries := cheat_table.FindNode('CheatEntries');
        if cheat_entries <> nil then
        begin
          current_entry := cheat_entries.FirstChild;
          if current_entry <> nil then
          begin
            frm_paste_tableentry := tfrm_paste_tableentry.Create(self);
            try
              if not simple_copy_paste then
              begin

                if not cheat_table_node_has_only_auto_assembler_scripts(cheat_table) then
                  if frm_paste_tableentry.showmodal = mrCancel then exit;
              end;

              replace_find := frm_paste_tableentry.edt_find.Text;
              replace_with := frm_paste_tableentry.edt_replace.Text;
              changeoffsetstring :=
                '$' + stringreplace(frm_paste_tableentry.edt_offset.Text, '-', '-$', [rfReplaceAll]);
              changeoffsetstring := stringreplace(changeoffsetstring, '$-', '-', [rfReplaceAll]);
              changepointerlastoffsetstring :=
                '$' + stringreplace(frm_paste_tableentry.edt_pointer_last_offset.Text, '-', '-$', [rfReplaceAll]);
              changepointerlastoffsetstring :=
                stringreplace(changepointerlastoffsetstring, '$-', '-', [rfReplaceAll]);

              if not TryStrToInt64(changeoffsetstring, change_offset) then change_offset := 0;
              if not TryStrToInt64(changepointerlastoffsetstring, changepointerlastoffset) then
                changepointerlastoffset := 0;

              childrenaswell := frm_paste_tableentry.cb_children_as_well.Checked;
            finally
              FreeAndNil(frm_paste_tableentry);
            end;

            cheat_table_node_check_for_relative_address(cheat_table, has_relative, all_relative);

            if (change_offset <> 0) and has_relative then
              if all_relative then
                relativeaswell := True
              else
                relativeaswell := messagedlg(rs_adjust_m_rwith_relative_address,
                  mtConfirmation, [mbYes, mbNo], 0) = mrYes;
          end;

          while current_entry <> nil do
          begin
            if tdomelement(current_entry).TagName = 'CheatEntry' then
            begin

              memrec := t_memory_record.Create(self);
              memrec.treenode := Treeview.Items.AddObject(nil, '', memrec);
              if insertAfter <> nil then
                memrec.treenode.MoveTo(insertafter, naInsertBehind);

              insertAfter := memrec.treenode;

              memrec.set_xm_lnode(current_entry);

              memrec.adjust_addressby(change_offset, changepointerlastoffset,
                childrenaswell, relativeaswell);
              memrec.replace_description(replace_find, replace_with, childrenaswell);
            end;
            current_entry := current_entry.NextSibling;
          end;

          rebuild_description_cache;
        end;
      end;
    finally
      if doc <> nil then
        doc.Free;

      if s <> nil then
        s.Free;
    end;
  except

  end;

  for i := 0 to Count - 1 do
    if mem_rec_items[i].ID = -1 then
      mem_rec_items[i].ID := get_unique_memrec_id;

end;

procedure TAddresslist.CreateGroup(groupname: string; with_address: boolean = False);
var
  memrec: t_memory_record;
  n: TTreenode;
begin

  memrec := t_memory_record.Create(self);
  memrec.id := get_unique_memrec_id;
  memrec.is_group_header := True;
  memrec.is_address_group_header := with_address;
  memrec.Description := groupname;

  if selected_record <> nil then
    memrec.treenode := Treeview.Items.InsertObjectBehind(selected_record.treenode, '', memrec)
  else
    memrec.treenode := Treeview.Items.AddObject(nil, '', memrec);

  memrec.treenode.DropTarget := True;
  MainForm.editedsincelastsave := True;
end;

procedure TAddresslist.add_auto_assemble_script(script: string);
var
  memrec: t_memory_record;
begin
  memrec := t_memory_record.Create(self);
  memrec.id := get_unique_memrec_id;
  memrec.is_group_header := False;
  memrec.Description := rs_al_auto_assemble_scritp;
  memrec.auto_assembler_data.script := TStringList.Create;
  memrec.auto_assembler_data.script.Text := script;

  memrec.VarType := vt_auto_assembler;

  memrec.treenode := Treeview.Items.AddObject(nil, '', memrec);
  memrec.treenode.DropTarget := True;
  MainForm.editedsincelastsave := True;
end;

function TAddresslist.get_unique_memrec_id: integer;
var
  i: integer;
begin
  Result := -1;
  for i := 0 to Count - 1 do
    Result := max(Result, mem_rec_items[i].id);

  Inc(Result);
end;

function TAddresslist.get_record_with_id(id: integer): t_memory_record;
var
  i: integer;
begin
  Result := nil;
  for i := 0 to Count - 1 do
    if mem_rec_items[i].id = id then
    begin
      Result := mem_rec_items[i];
      exit;
    end;

end;

procedure TAddresslist.rebuild_description_cache;
var
  i: integer;
begin
  descriptionhashlist.Clear;

  for i := 0 to Count - 1 do
    if forbidden_search_descriptions.Data[mem_rec_items[i].description] = nil then
      descriptionhashlist[mem_rec_items[i].description] := mem_rec_items[i];
end;

procedure TAddresslist.memrec_description_change(memrec: t_memory_record;
  olddescription, new_description: string);
begin
  if olddescription <> '' then
    descriptionhashlist.Remove(olddescription);

  if new_description <> '' then
  begin
    if forbidden_search_descriptions.Data[new_description] = nil then
      descriptionhashlist[new_description] := memrec;
  end;
end;

function TAddresslist.get_record_with_description(description: string): t_memory_record;
begin
  Result := descriptionhashlist.Data[description];
end;

function TAddresslist.add_address_manually(initialaddress: string = '';
  vartype: t_variable_type = vt_dword; custom_type_name: string = '';
  focus_on_description: boolean = False): t_memory_record;
var
  mr: t_memory_record;
  edited: boolean;
begin
  Result := nil;
  edited := mainform.editedsincelastsave;

  Treeview.BeginUpdate;
  mr := addaddress(rs_al_no_description, initialaddress, [], 0, vartype, custom_type_name);
  mr.Visible := False;
  Treeview.EndUpdate;

  with tform_address_change.Create(self) do
  begin
    Caption := rs_al_add_address;
    memory_record := mr;

    focus_description := focus_on_description;

    if showmodal <> mrOk then
    begin
      mr.Free;
      mr := nil;
      mainform.editedsincelastsave := edited;
    end
    else
    begin
      mr.reinterpret_address(True);
      mr.Visible := True;
      mainform.editedsincelastsave := True;
    end;

    Free;
  end;

  Result := mr;
end;

function TAddresslist.addaddress(description: string; address: string;
  const offsets: array of integer; offset_count: integer; vartype: t_variable_type;
  custom_type_name: string = ''; length: integer = 0; startbit: integer = 0;
  unicode: boolean = False; node: TTreenode = nil; attachmode: TNodeAttachMode = naAdd): t_memory_record;
var
  memrec: t_memory_record;
  i: integer;
  t: TTreenode;
begin
  memrec := t_memory_record.Create(self);

  memrec.id := get_unique_memrec_id;

  memrec.Description := description;
  memrec.interpretableaddress := address;

  memrec.VarType := vartype;
  memrec.custom_type_name := custom_type_name;

  memrec.offset_count := offset_count;
  for i := 0 to offset_count - 1 do
    memrec.offsets[i].offset := offsets[i];

  case vartype of
    vtString:
    begin
      memrec.extra.stringData.unicode := unicode;
      memrec.Extra.stringData.length := length;
    end;

    vtUnicodeString:
    begin
      memrec.vartype := vtString;
      memrec.extra.stringData.unicode := True;
      memrec.Extra.stringData.length := length;
    end;

    vt_code_page_string:
    begin
      memrec.vartype := vtString;
      memrec.extra.stringData.codepage := True;
      memrec.Extra.stringData.length := length;
    end;

    vt_binary:
    begin
      memrec.Extra.bit_data.Bit := startbit;
      memrec.Extra.bit_data.bitlength := length;
    end;

    vt_byte_array:
    begin
      memrec.show_as_hex := True;
      memrec.Extra.byteData.bytelength := length;
    end;

    vtPointer:
    begin
      if processhandler.is64Bit then
        memrec.vartype := vtQword
      else
        memrec.vartype := vt_dword;

      memrec.show_as_hex := True;
    end;
  end;

  memrec.reinterpret_address;

  memrec.treenode := Treeview.Items.AddObject(nil, '', memrec);
  if node <> nil then
    memrec.treenode.MoveTo(node, attachmode);

  Result := memrec;

  MainForm.editedsincelastsave := True;

end;

procedure TAddresslist.setTreeNodes(t: TTreenodes);
begin
  TreeView.Items := t;
end;

function TAddresslist.getTreeNodes: TTreenodes;
begin
  Result := TreeView.Items;
end;

procedure TAddresslist.do_description_change;
begin
  if treeview.selected <> nil then
    descriptiondblclick(treeview.selected);
end;

procedure TAddresslist.do_address_change;
begin
  if treeview.selected <> nil then
    addressdblclick(treeview.selected);
end;

procedure TAddresslist.doTypeChange;
begin
  if treeview.selected <> nil then
    typedblclick(treeview.selected);
end;

procedure TAddresslist.do_value_change;
begin
  if treeview.selected <> nil then
  begin
    if SelCount = 1 then
      value_click(treeview.selected)
    else
      valuedblclick(treeview.selected);
  end;
end;

function TAddresslist.get_mouse_highlighted_record: t_memory_record;
var
  p: tpoint;
  node: TTreenode;
begin
  p := treeview.ScreenToClient(mouse.CursorPos);
  node := treeview.GetNodeAt(p.x, p.y);
  if node <> nil then
    Result := t_memory_record(node.Data)
  else
    Result := nil;
end;

procedure TAddresslist.disable_all_without_execute;
var
  i: integer;
begin
  for i := 0 to Count - 1 do
    if (mem_rec_items[i].VarType = vt_auto_assembler) and (mem_rec_items[i].active) then
      mem_rec_items[i].disablewithoutexecute;
end;

procedure TAddresslist.descriptiondblclick(node: TTreenode);
var
  i: integer;
  description: string;
begin
  if assigned(f_on_description_change) and f_on_description_change(self, t_memory_record(node.Data))
  then exit;

  description := t_memory_record(node.Data).description;

  if InputQuery(rs_change_description, rs_what_will_be_the_new_description, description) then
  begin
    if t_memory_record(node.Data).description <> description then
      MainForm.editedsincelastsave := True;

    for i := 0 to items.Count - 1 do
      if (mem_rec_items[i].isSelected) then
        mem_rec_items[i].description := description;

  end;

  treeview.Update;

end;

procedure TAddresslist.addressdblclick(node: TTreenode);
begin
  if assigned(f_on_address_change) and f_on_address_change(
    self, t_memory_record(treeview.selected.Data)) then exit;

  if t_memory_record(node.Data).is_group_header and not
    t_memory_record(node.Data).is_address_group_header then exit;

  with tform_address_change.Create(self) do
  begin
    memory_record := t_memory_record(node.Data);
    if showmodal = mrOk then
      MainForm.editedsincelastsave := True;

    Free;

    memory_record.reinterpret_address(True);
    node.update;
  end;
end;

procedure TAddresslist.typedblclick(node: TTreenode);
var
  i, j: integer;
  newtype, oldType: t_variable_type;
  memrec: t_memory_record;
  extra: t_mem_rec_extra_data;
  custom_type_name: string;
begin
  type_form.refresh_custom_types;
  memrec := t_memory_record(node.Data);

  if assigned(fOnTypeChange) and fOnTypeChange(self, memrec) then exit;

  if memrec.is_group_header then exit;

  OldType := memrec.Vartype;

  type_form.refresh_fields_by_memory_record(memrec);

  type_form.memory_record := memrec;
  if type_form.Showmodal = mrNo then exit;

  newtype := memrec.VarType;
  extra := memrec.Extra;
  custom_type_name := memrec.custom_type_name;

  for i := 0 to Count - 1 do
  begin
    if (mem_rec_items[i].isSelected) then
    begin
      mem_rec_items[i].active := False;

      if mem_rec_items[i].vartype <> newtype then
        MainForm.editedsincelastsave := True;

      mem_rec_items[i].VarType := newtype;
      mem_rec_items[i].Extra := extra;
      mem_rec_items[i].custom_type_name := custom_type_name;
      mem_rec_items[i].show_as_signed := memrec.show_as_signed;
      mem_rec_items[i].show_as_hex := memrec.show_as_hex;

      mem_rec_items[i].treenode.update;
    end;
  end;

end;

procedure Taddresslist.multi_edit(memrec: t_memory_record);
var
  someerror: boolean;
  all_error: boolean;
  i: integer;
  oldvalue, Value: string;

  canceled: boolean;

  list: TStringList;

  frm_memrec_combobox: tfrm_memrec_combobox;
begin
  try
    if memrec.DropDownCount = 0 then
    begin
      Value := AnsiToUtf8(memrec.Value);

      if memrec.VarType = vtString then
        canceled := not multiline_input_query(rs_change_value,
          rs_what_value_to_change_this_to, Value)
      else
        canceled := not InputQuery(rs_change_value, rs_what_value_to_change_this_to, Value);

      Value := TrimRight(Utf8ToAnsi(Value));
    end
    else
    begin
      frm_memrec_combobox := tfrm_memrec_combobox.Create(memrec);
      canceled := frm_memrec_combobox.showmodal <> mrOk;

      if memrec.drop_down_read_only and memrec.drop_down_description_only and
        memrec.display_as_drop_down_list_item and (frm_memrec_combobox.Value = '*') then
        canceled := True;

      if not canceled then
        Value := utf8toansi(frm_memrec_combobox.Value);

      frm_memrec_combobox.Free;
    end;

    if not canceled then
    begin

      all_error := True;
      someError := False;
      for i := 0 to Count - 1 do
        if mem_rec_items[i].isSelected then
        begin
          try
            mem_rec_items[i].SetValue(Value);
            mem_rec_items[i].treenode.update;
            all_error := False;
          except
            someError := True;
          end;
        end;

      if all_error then raise Exception.Create(Format(rs_the_value_could_not_be_parsed, [Value]));
      if SomeError then raise Exception.Create(
          Format(rs_not_all_value_types_could_handle_the_value, [Value]));
    end;

  except
    on e: Exception do
      MessageDlg(e.message, mtError, [mbOK], 0);
  end;
end;

procedure TAddresslist.editor_doubleclick(Sender: TObject);
begin
  multi_edit(t_address_list_editor(Sender).memrec);
end;

procedure TAddresslist.valuedblclick(node: TTreenode);
var
  Value: string;
  memrec: t_memory_record;
  i: integer;
begin
  memrec := t_memory_record(node.Data);

  if assigned(f_on_value_change) and f_on_value_change(self, memrec) then exit;

  Value := memrec.GetValue;

  if (selcount = 1) and (selected_record.VarType = vt_auto_assembler) then
  begin

    if assigned(f_on_auto_assembler_edit) then
      f_on_auto_assembler_edit(self, self.selected_record);

    exit;
  end;

  if (not memrec.is_group_header) and (not memrec.is_readable_address) then
  begin
    beep;
    exit;
  end;

  multi_edit(memrec);

end;

procedure TAddresslist.value_click(node: TTreenode);
var
  memrec: t_memory_record;
begin
  memrec := t_memory_record(node.Data);
  if assigned(f_on_value_change) and f_on_value_change(self, memrec) then exit;

  if (memrec.VarType <> vt_auto_assembler) and (selcount <= 1) and (memrec.DropDownCount = 0) then
  begin

    if AddressListEditor <> nil then
      FreeAndNil(AddressListEditor);

    AddressListEditor := t_address_list_editor.Create(treeview, memrec, header.Sections[4].Left);
    AddressListEditor.OnDblClick := editor_doubleclick;
  end
  else
    valuedblclick(node);
end;

procedure TAddresslist.treeview_on_expand(Sender: TObject; Node: TTreeNode;
  var AllowExpansion: boolean);
var
  r: t_memory_record;
begin
  AllowExpansion := True;

  r := t_memory_record(node.Data);
  if ((mo_hide_children in r.options) and (not r.active)) and
    (not (mo_allow_manual_collapse_and_expand in r.options)) then
    AllowExpansion := False;
end;

procedure TAddresslist.treeview_on_collapse(Sender: TObject; Node: TTreeNode;
  var AllowCollapse: boolean);
var
  r: t_memory_record;
begin
  AllowCollapse := False;
  r := t_memory_record(node.Data);
  if ((mo_hide_children in r.options) and (not r.active)) or
    (mo_manual_expand_collapse in r.options) or (mo_allow_manual_collapse_and_expand in r.options) or
    (mo_always_hide_children in r.options) then
    AllowCollapse := True;
end;

procedure TAddresslist.treeview_dbl_click(Sender: TObject);
var
  textrect, linerect: TRect;
  node, n: TTreenode;
  i: integer;
  p: tpoint;
begin
  p := treeview.ScreenToClient(mouse.cursorpos);

  node := treeview.GetNodeAt(p.x, p.y);
  if node <> nil then
  begin

    textrect := node.DisplayRect(True);
    linerect := node.DisplayRect(False);

    n := node;
    while n <> nil do
    begin
      if mo_manual_expand_collapse in t_memory_record(n.Data).Options then
        Inc(textrect.left, expandsignsize + 1);
      n := n.parent;
    end;

    if p.x <= textrect.left + (linerect.bottom - linerect.top) + 8 then exit;

    for i := 0 to header.Sections.Count - 1 do
      if inrange(p.x, header.Sections[i].Left, header.Sections[i].right) then
      begin

        if t_memory_record(node.Data).is_address_group_header then
        begin
          case i of
            0: ;
            1: descriptiondblclick(node);
            2: addressdblclick(node);
            3: ;
            4: valuedblclick(node);
          end;
        end
        else

        if (t_memory_record(node.Data).VarType = vt_auto_assembler) or
          (t_memory_record(node.Data).is_group_header) then
        begin
          case i of
            0: ;
            1: descriptiondblclick(node);
            2: ;
            3: ;
            4: valuedblclick(node);
          end;
        end
        else
        begin
          case i of
            0: ;
            1: descriptiondblclick(node);
            2: addressdblclick(node);
            3: typedblclick(node);
            4: valuedblclick(node);
          end;
        end;

        break;
      end;
  end;
end;

procedure TAddresslist.treeview_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  linerect, textrect: TRect;
  node: TTreenode;

  checkboxstart, checkboxend: integer;

  oldstate: boolean;

  mr: t_memory_record;

  n: ttreenode;

  i: integer;
  p: tpoint;
begin

  p := treeview.ScreenToClient(mouse.cursorpos);
  x := p.x;
  y := p.y;

  node := treeview.GetNodeAt(x, y);
  if node <> nil then
  begin
    if button <> mbleft then exit;

    mr := t_memory_record(node.Data);

    textrect := node.DisplayRect(True);
    linerect := node.DisplayRect(False);

    n := node.parent;
    while n <> nil do
    begin
      if mo_manual_expand_collapse in t_memory_record(n.Data).Options then
      begin
        Inc(textrect.left, expandsignsize + 1);
      end;

      n := n.parent;
    end;

    if mo_manual_expand_collapse in mr.options then
    begin

      if inrange(x, textrect.left, textrect.left + expandsignsize) then
      begin
        treeview.OnCollapsing := nil;
        if node.Expanded then
          node.Collapse(False)
        else
          node.Expand(False);

        treeview.OnCollapsing := treeview_on_collapse;
      end;
      Inc(textrect.left, expandsignsize + 1);
    end;

    checkboxstart := textrect.left + 1;

    checkboxend := checkboxstart + (linerect.bottom - linerect.top) - 2;
    if inrange(x, checkboxstart, checkboxend) then
    begin

      t_memory_record(node.Data).Active := not t_memory_record(node.Data).Active;

    end;

    if t_memory_record(node.Data).Active then
    begin

      if inrange(x, checkboxend + 1, checkboxend + 9) then
      begin
        if t_memory_record(node.Data).allow_increase then
          t_memory_record(node.Data).allow_decrease := True
        else
        if t_memory_record(node.Data).allow_decrease then
          t_memory_record(node.Data).allow_decrease := False
        else
          t_memory_record(node.Data).allow_increase := True;

      end;
    end;

  end
  else
  begin

    if not ((ssShift in shift) or (ssctrl in shift)) then
    begin
      treeview.Selected := nil;
      for i := 0 to Count - 1 do
        mem_rec_items[i].isSelected := False;
    end;

  end;
end;

procedure TAddresslist.sort(firstnode: ttreenode; compare_routine: TTreeNodeCompare;
  direction: boolean);
var
  currentnode: ttreenode;
  i: integer;
  list: TList;

  basenode: t_memory_record;
begin

  treeview.BeginUpdate;
  try
    if firstnode.level > 0 then
    begin
      sortlevel0only := False;
      firstnode.Parent.CustomSort(compare_routine);
    end
    else
    begin
      sortlevel0only := True;
      treeview.CustomSort(compare_routine);

    end;

  finally
    treeview.EndUpdate;
  end;
end;

function TAddresslist.activecompare(_a: TTreenode; _b: TTreenode): integer;
var
  ra, rb: integer;
  a, b: t_memory_record;
begin
  if sortlevel0only and (_a.level <> 0) and (_b.level <> 0) then exit(0);

  a := t_memory_record(_a.Data);
  b := t_memory_record(_b.Data);
  if not a.active then ra := 0
  else
  if a.allow_decrease then ra := 1
  else
  if a.allow_increase then ra := 2
  else
    ra := 3;

  if not b.active then rb := 0
  else
  if b.allow_decrease then rb := 1
  else
  if b.allow_increase then rb := 2
  else
    rb := 3;

  Result := rb - ra;

  if not activesortdirection then
    Result := -Result;
end;

procedure TAddresslist.sort_by_active;
type
  t_compare_state = (inactive, allow_increase, allow_decrease, active);
var
  n: TTreenode;
begin

  if Count = 0 then exit;

  if treeview.Selected <> nil then n := treeview.Selected
  else
    n := treeview.Items[0];
  sort(n, activecompare, activesortdirection);
  activesortdirection := not activesortdirection;
end;

function TAddresslist.descriptioncomparecasesensitive(_a: TTreenode; _b: TTreenode): integer;
var
  a, b: t_memory_record;
begin
  if sortlevel0only and (_a.level <> 0) and (_b.level <> 0) then exit(0);

  a := t_memory_record(_a.Data);
  b := t_memory_record(_b.Data);
  Result := 0;
  if b.description > a.description then
    Result := 1;
  if b.description < a.description then
    Result := -1;

  if not descriptionsortdirection then
    Result := -Result;
end;

function TAddresslist.descriptioncompare(_a: TTreenode; _b: TTreenode): integer;
var
  a, b: t_memory_record;
begin
  if sortlevel0only and (_a.level <> 0) and (_b.level <> 0) then exit(0);

  a := t_memory_record(_a.Data);
  b := t_memory_record(_b.Data);
  Result := 0;
  if uppercase(b.description) > uppercase(a.description) then
    Result := 1;
  if uppercase(b.description) < uppercase(a.description) then
    Result := -1;

  if not descriptionsortdirection then
    Result := -Result;
end;

procedure TAddresslist.sort_by_description;
var
  n: TTreenode;
begin
  if Count = 0 then exit;

  if treeview.Selected <> nil then n := treeview.Selected
  else
    n := treeview.Items[0];

  if ssCtrl in GetKeyShiftState then
    sort(n, descriptioncomparecasesensitive, descriptionsortdirection)
  else
    sort(n, descriptioncompare, descriptionsortdirection);

  descriptionsortdirection := not descriptionsortdirection;
end;

function TAddresslist.addresscompare(_a: TTreenode; _b: TTreenode): integer;
var
  a, b: t_memory_record;
begin
  if sortlevel0only and (_a.level <> 0) and (_b.level <> 0) then exit(0);

  a := t_memory_record(_a.Data);
  b := t_memory_record(_b.Data);
  Result := b.get_real_address - a.get_real_address;

  if not addresssortdirection then
    Result := -Result;
end;

procedure TAddresslist.sortByAddress;
var
  n: TTreenode;
begin
  if Count = 0 then exit;

  if treeview.Selected <> nil then n := treeview.Selected
  else
    n := treeview.Items[0];
  sort(n, addresscompare, addresssortdirection);
  addresssortdirection := not addresssortdirection;
end;

function TAddresslist.valuetypecompare(_a: TTreenode; _b: TTreenode): integer;
var
  a, b: t_memory_record;
begin
  if sortlevel0only and (_a.level <> 0) and (_b.level <> 0) then exit(0);

  a := t_memory_record(_a.Data);
  b := t_memory_record(_b.Data);
  Result := integer(b.VarType) - integer(a.VarType);

  if not valuetypesortdirection then
    Result := -Result;
end;

procedure TAddresslist.sort_by_value_type;
var
  n: TTreenode;
begin
  if Count = 0 then exit;

  if treeview.Selected <> nil then n := treeview.Selected
  else
    n := treeview.Items[0];
  sort(n, valuetypecompare, valuetypesortdirection);
  valuetypesortdirection := not valuetypesortdirection;
end;

function TAddresslist.valuecompare(_a: TTreenode; _b: TTreenode): integer;
var
  va, vb: double;
  a, b: t_memory_record;

  s1, s2: widestring;
begin
  if sortlevel0only and (_a.level <> 0) and (_b.level <> 0) then exit(0);

  a := t_memory_record(_a.Data);
  b := t_memory_record(_b.Data);
  if not TryStrToFloat(a.Value, va) then va := 0;
  if not TryStrToFloat(b.Value, vb) then vb := 0;

  if (a.VarType in [vtString, vtUnicodeString]) and (b.VarType in
    [vtString, vtUnicodeString]) then
  begin
    s1 := a.Value;
    s2 := b.Value;
    Result := strcomp(pwidechar(s1), pwidechar(s2));
  end
  else
  begin
    Result := 0;
    if vb > va then
      Result := 1;

    if vb < va then
      Result := -1;
  end;

  if not valuesortdirection then
    Result := -Result;

end;

procedure TAddresslist.sort_by_value;
var
  n: TTreenode;
begin
  if Count = 0 then exit;

  if treeview.Selected <> nil then n := treeview.Selected
  else
    n := treeview.Items[0];
  sort(n, valuecompare, valuesortdirection);
  valuesortdirection := not valuesortdirection;
end;

procedure TAddresslist.sectionClick(HeaderControl: TCustomHeaderControl; Section: THeaderSection);
begin
  if mi_sort_on_click.Checked then
  begin

    case section.Index of
      0: sort_by_active;
      1: sort_by_description;
      2: sortByAddress;
      3: sort_by_value_type;
      4: sort_by_value;
    end;
  end;
end;

procedure TAddresslist.sectiontrack(HeaderControl: TCustomHeaderControl;
  Section: THeaderSection; Width: integer; State: TSectionTrackState);
begin
  treeview.Refresh;
end;

procedure TAddresslist.FocusChange(Sender: TObject);
begin
  treeview.refresh;
end;

procedure TAddresslist.tv_drag_end(Sender, Target: TObject; X, Y: integer);
begin
  currently_dragged_over_node := nil;
end;

procedure TAddresslist.tv_drag_over(Sender, Source: TObject; X, Y: integer;
  State: TDragState; var Accept: boolean);
var
  t: integer;
begin
  currently_dragged_over_node := TreeView.GetNodeAt(x, y);
  currently_dragged_over_before := False;
  currently_dragged_over_after := False;

  if (currently_dragged_over_node <> nil) then
  begin

    t := treeview.ScrolledTop + y;

    currently_dragged_over_before :=
      (t - currently_dragged_over_node.top) < (currently_dragged_over_node.Height div 3);
    currently_dragged_over_after :=
      (t - currently_dragged_over_node.top) > (currently_dragged_over_node.Height div 3) * 2;
  end;

  accept := True;
  treeview.refresh;
end;

procedure TAddresslist.tv_drag_drop(Sender, Source: TObject; X, Y: integer);
var
  node: TTreenode;
  i: integer;

  selectednodelist: array of TTreenode;
begin
  setlength(selectednodelist, 0);
  for i := 0 to treeview.items.Count - 1 do
    if t_memory_record(treeview.items[i].Data).isSelected then
    begin

      if not has_selected_parent(t_memory_record(treeview.items[i].Data)) then
      begin
        setlength(selectednodelist, length(selectednodelist) + 1);
        selectednodelist[length(selectednodelist) - 1] := treeview.items[i];
      end;
    end;

  node := TreeView.GetNodeAt(x, y);

  if node <> nil then
  begin
    if not (currently_dragged_over_before or currently_dragged_over_after) then
    begin

      if Source = treeview then
        for i := 0 to length(selectednodelist) - 1 do
          selectednodelist[i].MoveTo(node, naAddChild);

      if Source is TListView then
        if assigned(f_on_drop_by_listview) then
          f_on_drop_by_listview(self, node, naAddChild);

    end
    else
    begin

      if currently_dragged_over_before then
      begin
        if Source = treeview then
          for i := 0 to length(selectednodelist) - 1 do
            selectednodelist[i].MoveTo(node, naInsert);

        if Source is TListView then
          if assigned(f_on_drop_by_listview) then
            f_on_drop_by_listview(self, node, naInsert);
      end
      else
      begin
        if Source = treeview then
          for i := length(selectednodelist) - 1 downto 0 do
            selectednodelist[i].MoveTo(node, naInsertBehind);

        if Source is Tlistview then
        begin

          if node.GetNextSibling <> nil then
          begin
            node := node.GetNextSibling;

            if assigned(f_on_drop_by_listview) then
              f_on_drop_by_listview(self, node, naInsert);
          end
          else
            f_on_drop_by_listview(self, node, naAdd);
        end;
      end;
    end;
  end else
  begin

    if Source = treeview then
      for i := length(selectednodelist) - 1 downto 0 do
        selectednodelist[i].MoveTo(nil, naAdd);

    if Source is Tlistview then
      if assigned(f_on_drop_by_listview) then
        f_on_drop_by_listview(self, node, naInsertBehind);

  end;

  treeview.DropTarget := nil;
  treeview.refresh;
end;

function has_non_expanded_parent(parent: ttreenode): boolean;
begin
  if parent = nil then
    Result := False
  else
  begin
    Result := parent.Expanded = False;
    if not Result then
      Result := has_non_expanded_parent(parent.parent);
  end;
end;

procedure TAddresslist.selection_update(Sender: TObject);
var
  shift: TShiftState;
  i: integer;
begin

  shift := GetKeyShiftState;

  if (GetKeyState(VK_RBUTTON) and $8000) <> 0 then
    Include(shift, ssRight);

  if Treeview.Selected <> nil then
  begin
    if ssShift in shift then
    begin

      for i := 0 to Count - 1 do
        mem_rec_items[i].isSelected := False;

      for i := min(lastselected, treeview.selected.absoluteIndex)
        to max(lastselected, treeview.selected.absoluteIndex) do
      begin

        mem_rec_items[i].isSelected := not has_non_expanded_parent(mem_rec_items[i].treenode.parent);
      end;
    end
    else
    if (ssCtrl in shift) then
    begin

      t_memory_record(Treeview.Selected.Data).isSelected := not
        t_memory_record(Treeview.Selected.Data).isSelected;

      lastSelected := Treeview.Selected.AbsoluteIndex;

      if not t_memory_record(Treeview.Selected.Data).isSelected then
        Treeview.Selected := nil;

    end
    else
    begin

      if not ((ssRight in shift) and (t_memory_record(Treeview.Selected.Data).isSelected)) then
      begin
        for i := 0 to Count - 1 do
          mem_rec_items[i].isSelected := False;

        t_memory_record(Treeview.Selected.Data).isSelected := True;
        lastSelected := Treeview.Selected.AbsoluteIndex;
      end;
    end;
  end;
end;

procedure TAddresslist.do_animation(Sender: TObject);
var
  i: integer;
  updated: boolean;
  start, stop: integer;
begin
  updated := False;

  start := 0;
  stop := treeview.Items.Count - 1;

  for i := start to stop do
  begin
    if t_memory_record(Treeview.items[i].Data).is_processing then
    begin
      mem_rec_items[i].treenode.Update;
      updated := True;
    end;
  end;

  if not updated then
    animationtimer.Enabled := False;
end;

procedure TAddresslist.advanced_custom_draw_item(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
  var PaintImages, DefaultDraw: boolean);
var
  textrect: trect;
  linerect: trect;
  fulltextline: trect;
  memrec: t_memory_record;

  checkbox: trect;
  oldbrushcolor: TColor;
  pointertag: string;
  oldpenmode: TFPPenMode;
  oldpencolor: tcolor;

  descriptionstart: integer;

  linetop: integer;

  expandsign: Trect;

  expandsignlineborderspace: integer;

  n: Ttreenode;
  t: integer;
  cx, cy: integer;
  x, y: single;
  r: single;

  bordersize: integer;

  tempstring: string;

  c: Tcolor;
begin

  DefaultDraw := True;
  PaintImages := True;

  if stage = cdPostPaint then
  begin
    oldbrushcolor := Sender.Canvas.Brush.Color;
    textrect := node.DisplayRect(True);
    linerect := node.DisplayRect(False);
    fulltextline := linerect;
    fulltextline.Left := textrect.Left;

    memrec := t_memory_record(Node.Data);

    Sender.Canvas.Brush.color := Sender.Color;
    fulltextline.left := 0;
    Sender.Canvas.FillRect(fulltextline);

    if not memrec.Visible then
      exit;

    bordersize := 1 * trunc(fontmultiplication);

    if expandsignsize = 0 then
    begin
      expandsignsize := treeview.indent div 2;
      if expandsignsize mod 2 = 0 then
        Dec(expandsignsize);

      if expandsignsize < 9 then
        expandsignsize := 9;
    end;

    if memrec.isSelected then
    begin
      if node.Selected then
        Sender.Canvas.Brush.Color := ColorToRGB(selected_background_color)
      else
        Sender.Canvas.Brush.Color := ColorToRGB(selected_secondary_background_color);

      oldpenmode := Sender.Canvas.Pen.Mode;
      Sender.Canvas.Pen.Mode := pmMask;
      Sender.canvas.pen.color := Sender.Canvas.Brush.Color;

      Sender.Canvas.Rectangle(linerect);
      Sender.Canvas.Pen.Mode := oldpenmode;
    end;

    if memrec.isSelected then
    begin
      Sender.canvas.pen.color := clWindowtext;
      Sender.Canvas.Font.Color := INVERTCOLOR(ColorToRGB(selected_background_color));
    end
    else
    begin
      Sender.canvas.pen.color := clWindowtext;

      if f_theme_enabled and ((memrec.Color = clWindowtext) or
        (memrec.Color = Graphics.clWindowText) or (memrec.Color = clDefault)) then
        Sender.Canvas.Font.Color := f_theme_text
      else
        Sender.Canvas.Font.Color := memrec.Color;
    end;

    if f_theme_enabled then
      Sender.canvas.pen.color := f_theme_text;

    n := node.parent;
    while n <> nil do
    begin
      if mo_manual_expand_collapse in t_memory_record(n.Data).Options then
        Inc(textrect.left, expandsignsize + 1);

      n := n.Parent;
    end;

    Sender.canvas.Pen.JoinStyle := pjsMiter;
    Sender.canvas.Pen.EndCap := pecFlat;
    Sender.canvas.pen.Width := 1;

    if mo_manual_expand_collapse in memrec.Options then
    begin

      oldpencolor := Sender.canvas.pen.color;
      Sender.canvas.pen.color := expandSignColor;

      expandsignlineborderspace := expandsignsize div 4;

      if expandsignsize mod 4 > 2 then
        Inc(expandsignlineborderspace);

      expandsign := Rect(textrect.left, textrect.top + ((textrect.bottom - textrect.top) div
        2 - (expandsignsize div 2)), textrect.left + expandsignsize, textrect.top +
        ((textrect.bottom - textrect.top) div 2 + (expandsignsize div 2)) + 1);
      Sender.canvas.Rectangle(expandsign);

      Sender.canvas.MoveTo(expandsign.Left + expandsignlineborderspace,
        textrect.top + (textrect.bottom - textrect.top) div 2);
      Sender.canvas.LineTo(expandsign.Right - expandsignlineborderspace,
        textrect.top + (textrect.bottom - textrect.top) div 2);

      if memrec.treenode.Expanded then
      begin

        Sender.canvas.MoveTo(expandsign.left + expandsignsize div 2, expandsign.Top +
          expandsignlineborderspace);
        Sender.canvas.LineTo(expandsign.left + expandsignsize div 2, expandsign.Bottom -
          expandsignlineborderspace);
      end;
      Inc(textrect.left, expandsignsize + 1);

      Sender.canvas.pen.color := oldpencolor;
    end;

    Sender.canvas.pen.Width := bordersize;
    Sender.canvas.pen.EndCap := pecFlat;

    oldpencolor := Sender.canvas.pen.color;
    checkbox.Left := textrect.left + 1;
    checkbox.Right := checkbox.left + (linerect.bottom - linerect.top) - 2;
    checkbox.Top := linerect.top + 1;
    checkbox.Bottom := linerect.bottom - 1;

    if not memrec.async_processing then
    begin

      Sender.canvas.pen.color := oldpencolor;

      if memrec.Active then
      begin
        oldpencolor := Sender.canvas.pen.color;

        if memrec.isSelected then
          Sender.canvas.pen.color := checkbox_active_selected_color
        else
          Sender.canvas.pen.color := checkbox_active_color;

        Sender.canvas.Line(checkbox.left, checkbox.Top, checkbox.Right - 1, checkbox.bottom - 1);
        Sender.canvas.line(checkbox.left, checkbox.bottom - 1, checkbox.right - 1, checkbox.top);

        Sender.canvas.pen.color := oldpencolor;

        if (not memrec.is_group_header) and (memrec.VarType <> vt_auto_assembler) then
        begin

          if memrec.allow_increase then
          begin
            Sender.Canvas.Pen.Color := increase_arrow_color;
            Sender.canvas.line(checkbox.right + 5, checkbox.bottom - 1,
              checkbox.right + 5, checkbox.top + 1);
            Sender.canvas.line(checkbox.right + 5, checkbox.top + 1, checkbox.Right +
              5 - 4, checkbox.top + 1 + 4);
            Sender.canvas.line(checkbox.right + 5, checkbox.top + 1, checkbox.Right +
              5 + 4, checkbox.top + 1 + 4);
            Sender.canvas.pen.color := oldpencolor;
          end;

          if memrec.allow_decrease then
          begin
            Sender.Canvas.Pen.Color := decrease_arrow_color;
            Sender.canvas.line(checkbox.right + 5, checkbox.bottom - 1,
              checkbox.right + 5, checkbox.top + 1);
            Sender.canvas.line(checkbox.right + 5, checkbox.bottom - 1, checkbox.Right +
              5 - 4, checkbox.bottom - 1 - 4);
            Sender.canvas.line(checkbox.right + 5, checkbox.bottom - 1, checkbox.Right +
              5 + 4, checkbox.bottom - 1 - 4);
            Sender.canvas.pen.color := oldpencolor;
          end;
        end;

      end;

      if memrec.isSelected then
        Sender.canvas.pen.color := checkbox_selected_color
      else
        Sender.canvas.pen.color := checkbox_color;

      Sender.Canvas.Brush.Style := bsClear;
      Sender.Canvas.Rectangle(checkbox);
      Sender.Canvas.Brush.Style := bsSolid;

    end
    else
    begin

      if memrec.isSelected then
        Sender.canvas.pen.color := checkbox_selected_color
      else
        Sender.canvas.pen.color := checkbox_color;

      Sender.Canvas.Ellipse(checkbox);

      r := (checkbox.right - checkbox.left) div 2;
      cx := trunc(checkbox.left + r);
      cy := trunc(checkbox.top + r);

      t := memrec.async_processing_time mod 1000;
      t := trunc(t * 0.36);

      x := cx + cos(pi * (270 + t mod 360) / 180) * r * ifthen(memrec.Active, -1, 1);
      y := cy + sin(pi * (270 + t mod 360) / 180) * r;

      Sender.Canvas.Line(cx, cy, trunc(x), trunc(y));

      if memrec.isSelected then
        Sender.canvas.pen.color := increase_arrow_color
      else
        Sender.canvas.pen.color := decrease_arrow_color;

      t := (memrec.async_processing_time div 1000) mod 60;
      t := t * 6;

      x := cx + cos(pi * (270 + t mod 360) / 180) * r * ifthen(memrec.Active, -1, 1);
      y := cy + sin(pi * (270 + t mod 360) / 180) * r;

      Sender.Canvas.Line(cx, cy, trunc(x), trunc(y));

      Sender.canvas.pen.color := oldpencolor;

      if animationtimer = nil then
      begin
        animationtimer := TTimer.Create(self);
        animationtimer.interval := 16;
        animationtimer.OnTimer := do_animation;
      end;

      animationtimer.Enabled := True;
    end;
    descriptionstart := max(checkbox.right + 10, header.Sections[1].Left);

    linetop := textrect.Top + 1;
    ;

    if (not memrec.is_group_header or memrec.is_address_group_header) and
      (memrec.VarType <> vt_auto_assembler) then
    begin

      Sender.Canvas.TextRect(rect(descriptionstart, textrect.Top, header.Sections[1].right,
        textrect.bottom), descriptionstart, linetop, memrec.description);

      if not ((node = currently_dragged_over_node) and
        (not (currently_dragged_over_before or currently_dragged_over_after))) then
      begin

        Sender.Canvas.TextRect(rect(header.Sections[2].left, textrect.Top,
          header.Sections[2].right, textrect.bottom), header.Sections[2].Left, linetop,
          ansitoutf8(memrec.addressString));

        if not memrec.is_group_header then
        begin

          case memrec.vartype of
            vt_custom: Sender.Canvas.TextRect(rect(header.Sections[3].left,
                textrect.Top, header.Sections[3].right, textrect.bottom), header.sections[3].left,
                linetop, memrec.custom_type_name);
            vtString:
            begin
              if not (memrec.Extra.stringData.unicode or memrec.Extra.stringData.codepage) then
                Sender.Canvas.TextRect(rect(header.Sections[3].left, textrect.Top,
                  header.Sections[3].right, textrect.bottom), header.sections[3].left, linetop,
                  variable_type_to_translated_string(memrec.VarType) + '[' + IntToStr(
                  memrec.Extra.stringData.length) + ']')
              else if memrec.Extra.stringData.unicode then
                Sender.Canvas.TextRect(rect(header.Sections[3].left, textrect.Top,
                  header.Sections[3].right, textrect.bottom), header.sections[3].left, linetop,
                  variable_type_to_translated_string(vtUnicodeString) + '[' + IntToStr(
                  memrec.Extra.stringData.length) + ']')
              else
                Sender.Canvas.TextRect(rect(header.Sections[3].left, textrect.Top,
                  header.Sections[3].right, textrect.bottom), header.sections[3].left, linetop,
                  variable_type_to_translated_string(vt_code_page_string) + '[' + IntToStr(
                  memrec.Extra.stringData.length) + ']');
            end;
            vt_binary:
            begin
              if memrec.Extra.bit_data.bitlength = 0 then
                Sender.Canvas.TextRect(rect(header.Sections[3].left, textrect.Top,
                  header.Sections[3].right, textrect.bottom), header.sections[3].left, linetop,
                  variable_type_to_translated_string(memrec.VarType) + ':' + IntToStr(
                  memrec.Extra.bit_data.Bit) + '->idiot')
              else
                Sender.Canvas.TextRect(rect(header.Sections[3].left, textrect.Top,
                  header.Sections[3].right, textrect.bottom), header.sections[3].left, linetop,
                  variable_type_to_translated_string(memrec.VarType) + ':' + IntToStr(
                  memrec.Extra.bit_data.Bit) + '->' + IntToStr(memrec.Extra.bit_data.Bit +
                  memrec.Extra.bit_data.bitlength - 1));
            end
            else
            begin

              Sender.Canvas.TextRect(rect(header.Sections[3].left, textrect.Top,
                header.Sections[3].right, textrect.bottom), header.sections[3].left, linetop,
                variable_type_to_translated_string(memrec.VarType));
            end
          end;

          Sender.Canvas.TextRect(rect(header.Sections[4].left, textrect.top,
            header.Sections[4].right, textrect.bottom), header.sections[4].left, linetop, memrec.DisplayValue);
        end;
      end;
    end
    else
    begin
      Sender.Canvas.TextOut(descriptionstart, linetop, memrec.description);

      if (memrec.VarType = vt_auto_assembler) then
      begin
        tempstring := rs_script;
        if assigned(memrec.on_get_display_value) then
        begin
          if not memrec.on_get_display_value(memrec, tempstring) then
            tempstring := rs_script;
        end;

        Sender.Canvas.TextRect(rect(header.Sections[4].left, textrect.Top,
          header.Sections[4].right, textrect.bottom), header.sections[4].left, linetop, tempstring);
      end;

    end;

    if node = currently_dragged_over_node then
    begin
      if currently_dragged_over_before then
        Sender.Canvas.Line(0, max(0, linerect.top - 1), linerect.right, max(0, linerect.top - 1))
      else
      if currently_dragged_over_after then
        Sender.Canvas.Line(0, linerect.bottom - 1, linerect.right, linerect.bottom - 1)
      else
        Sender.Canvas.Line(descriptionstart + Sender.canvas.textwidth(memrec.description) + 1,
          (linerect.top + linerect.Bottom) div 2, linerect.right, (linerect.top + linerect.Bottom) div 2);
    end;

    if Sender.Focused and node.Selected then
      Sender.Canvas.DrawFocusRect(linerect);

    Sender.Canvas.Brush.Color := oldbrushcolor;
  end;

end;

procedure TAddresslist.symbols_loaded(Sender: TObject);
begin
  reinterpret_addresses;
end;

function TAddresslist.focused: boolean;
begin
  Result := inherited focused;
  if not Result then Result := treeview.Focused;
end;

function TAddresslist.get_loaded_table_version: integer;
begin
  Result := last_loaded_table_version;
end;

procedure TAddresslist.get_address_list(list: TStrings);
var
  i: integer;
begin
  for i := 0 to Count - 1 do
  begin
    if mem_rec_items[i].AddressString <> '' then
      list.add(mem_rec_items[i].AddressString + '=' + mem_rec_items[i].Description);
  end;
end;

procedure TAddressList.DoAutoSize;
begin
  DisableAutoSizing;
  header.Height := header.canvas.GetTextHeight('D') + 4;

  treeview.Indent := Treeview.DefaultItemHeight;

  EnableAutoSizing;

  inherited DoAutoSize;
end;

procedure TAddresslist.mi_sort_on_click_click(Sender: TObject);
begin
  cereg.writeBool('Addresslist: sort on click', mi_sort_on_click.Checked);
end;

constructor TAddresslist.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  descriptionhashlist := TStringHashList.Create(False);

  treeview := t_treeview_with_scroll.Create(self);
  treeview.Name := 'List';

  treeview.BorderStyle := bsNone;
  treeview.BorderWidth := 0;
  ;

  treeview.RowSelect := True;
  treeview.ReadOnly := True;
  treeview.ShowRoot := False;

  Treeview.RightClickSelect := True;

  treeview.DragMode := dmAutomatic;
  treeview.HideSelection := False;

  treeview.ShowButtons := True;

  treeview.AutoExpand := True;
  treeview.Options := treeview.options + [tvoAutoExpand, tvoNoDoubleClickExpand];

  treeview.OnAdvancedCustomDrawItem := advanced_custom_draw_item;
  treeview.OnSelectionChanged := selection_update;
  treeview.OnExit := Focuschange;
  treeview.OnEnter := Focuschange;

  treeview.OnDragOver := tv_drag_over;
  treeview.OnDragDrop := tv_drag_drop;
  treeview.OnEndDrag := tv_drag_end;

  treeview.OnCollapsing := treeview_on_collapse;
  treeview.OnExpanding := treeview_on_expand;

  treeview.OnMouseDown := treeview_mouse_down;
  treeview.OnDblClick := treeview_dbl_click;

  treeview.parent := self;

  treeview.Options := treeview.options - [tvoAutoItemHeight];
  treeview.Options := treeview.options + [tvoAutoItemHeight];

  header := t_themed_header_control.Create(self);
  header.Name := 'Header';
  header.parent := self;
  header.Align := alTop;
  header.Height := header.font.GetTextHeight('D') + 4;

  with header.Sections.Add do
  begin
    Text := rs_active;
    Width := 40;
    MinWidth := 5;
  end;

  with header.Sections.Add do
  begin
    Text := rs_description;
    Width := 160;
    MinWidth := 5;
  end;

  with header.Sections.Add do
  begin
    Text := rs_address;
    Width := 85;
    MinWidth := 5;
  end;

  with header.Sections.Add do
  begin
    Text := rs_type;
    Width := 60;
    MinWidth := 5;
  end;

  with header.Sections.Add do
  begin
    Text := rsValue;
    Width := 9000000;
    MinWidth := 5;
  end;

  header.OnSectionTrack := SectionTrack;

  header.OnSectionClick := SectionClick;
  header.AutoSize := True;

  headerpopup := TPopupmenu.Create(header);
  mi_sort_on_click := TMenuItem.Create(headerpopup);
  mi_sort_on_click.Caption := rs_sort_on_click;
  mi_sort_on_click.ShowAlwaysCheckable := True;
  mi_sort_on_click.Checked := cereg.readBool('Addresslist: sort on click', True);
  mi_sort_on_click.AutoCheck := True;
  mi_sort_on_click.OnClick := mi_sort_on_click_click;
  headerpopup.Items.Add(mi_sort_on_click);

  header.PopupMenu := headerpopup;

  treeview.ScrollBars := ssVertical;
  treeview.Align := alClient;

  symhandler.add_finished_loading_symbols_notification(symbols_loaded);

  checkbox_active_selected_color := clRed;
  checkbox_active_color := clRed;
  checkbox_selected_color := clWindowtext;
  checkbox_color := clWindowtext;
  selected_background_color := clHighlight;
  selected_secondary_background_color := clActiveCaption;
  expandSignColor := clWindowText;
  increase_arrow_color := clGreen;
  decrease_arrow_color := clRed;

end;

destructor TAddresslist.Destroy;
begin
  Clear;

  symhandler.remove_finished_loading_symbols_notification(symbols_loaded);
  inherited Destroy;
end;

initialization
  registerclass(TAddresslist);

  forbidden_search_descriptions := TStringHashList.Create(False);
  forbidden_search_descriptions.Add('BYTE', pointer(-1));
  forbidden_search_descriptions.Add('WORD', pointer(-1));
  forbidden_search_descriptions.Add('DWORD', pointer(-1));
  forbidden_search_descriptions.Add('QWORD', pointer(-1));
  forbidden_search_descriptions.Add('UINT64', pointer(-1));
  forbidden_search_descriptions.Add('CHAR', pointer(-1));
  forbidden_search_descriptions.Add('SHORT', pointer(-1));
  forbidden_search_descriptions.Add('LONG', pointer(-1));
  forbidden_search_descriptions.Add('LONGLONG', pointer(-1));
  forbidden_search_descriptions.Add('INT64', pointer(-1));

  forbidden_search_descriptions.Add('INT', pointer(-1));
  forbidden_search_descriptions.Add('FLOAT', pointer(-1));

  forbidden_search_descriptions.Add('DOUBLE', pointer(-1));
  forbidden_search_descriptions.Add('DOUBLE32L', pointer(-1));
  forbidden_search_descriptions.Add('DOUBLE32H', pointer(-1));

end.
