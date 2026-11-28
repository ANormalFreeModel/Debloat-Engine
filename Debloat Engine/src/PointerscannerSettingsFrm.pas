unit PointerscannerSettingsFrm;

{$MODE Delphi}
{$warn 3057 off}

interface

uses
  {$ifdef darwin}
  macport,
  {$else}
  Windows,
  {$endif}
  LCLIntf, LMessages, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ComCtrls, ExtCtrls, LResources, EditBtn, Buttons, Contnrs,
  CEFuncProc, NewKernelHandler, symbolhandler, multilineinputqueryunit,
  registry, resolve, Math, PointerscanSettingsIPConnectionList, types,
  commonTypeDefs, betterControls;

type
  t_pointer_file_entry = class(TCustomPanel)
  private
    addresslist: TStringList;

    fimagelist: Timagelist;
    ffilename: string;
    fOnDelete: TNotifyEvent;
    fOnSetfilename: TNotifyEvent;
    lblFilename: TLabel;
    btn_set_file: TSpeedButton;
    btnDelete: TSpeedButton;
    cb_address: TComboBox;
    procedure btn_set_file_click(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure setFileName(filename: string);
    procedure cb_address_draw_item(Control: TWinControl; Index: integer;
      ARect: TRect; State: TOwnerDrawState);
  public
    property filename: string read ffilename write setFileName;
    property OnDelete: TNotifyEvent read fOnDelete write fOnDelete;
    property OnSetFileName: TNotifyEvent read fOnSetFileName write fOnSetFileName;
    constructor Create(imagelist: TImageList; AOwner: TComponent);
    destructor Destroy; override;
  end;

type

  t_pointer_file_list = class(TPanel)
  private
    lbl_filenames: TLabel;
    lbl_address: TLabel;
    fimagelist: TImageList;
    f_on_empty_list: TNotifyEvent;
    Entries: TList;

    function getCount: integer;
    function getFilename(index: integer): string;
    function getAddress(index: integer): ptruint;
    procedure DeleteEntry(Sender: TObject);
    procedure filename_update(Sender: TObject);
    function AddEntry: t_pointer_file_entry;
  private
    procedure AdjustPos(Sender: TObject);
  public
    constructor Create(imagelist: TImageList; AOwner: TComponent; w: integer);
    destructor Destroy; override;

    property on_empty_list: TNotifyEvent read f_on_empty_list write f_on_empty_list;
    property Count: integer read getCount;
    property filenames[index: integer]: string read getFilename;
    property addresses[index: integer]: ptruint read getAddress;
  end;

type
  tmoduledata = class
  public
    moduleaddress: dword;
    modulesize: dword;
  end;

type
  t_offset_entry = class(TEdit)
  private
    function getOffset: dword;
    procedure setOffset(x: dword);
  protected
    procedure KeyPress(var Key: char); override;
    procedure SetParent(NewParent: TWinControl); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property offset: dword read getOffset write setOffset;
  end;

type

  tfrm_pointer_scanner_settings = class(TForm)
    btnCancel: TButton;
    btnOk: TButton;
    cb_accept_non_module_vtable: TCheckBox;
    cb_alligned: TCheckBox;
    cb_allow_runtime_workers: TCheckBox;
    cb_class_pointers_only: TCheckBox;
    cb_compressed_pointerscan_file: TCheckBox;
    cb_connect_to_node: TCheckBox;
    cb_heap_only: TCheckBox;
    cb_include_system_modules: TCheckBox;
    cb_limit_scan_to_region_file: TCheckBox;
    cb_max_offsets_per_node: TCheckBox;
    cb_must_end_with_specific_offset: TCheckBox;
    cb_must_start_with_base: TCheckBox;
    cb_no_loop: TCheckBox;
    cb_no_read_only: TCheckBox;
    cb_only_one_static: TCheckBox;
    cb_stack_only: TCheckBox;
    cb_static_only: TCheckBox;
    cb_static_stacks: TCheckBox;
    cb_use_heap_data: TCheckBox;
    cb_use_loaded_pointermap: TCheckBox;
    cb_compare_to_other_pointermaps: TCheckBox;
    cb_show_advanced_options: TCheckBox;
    cb_address: TComboBox;
    cb_negative_offsets: TCheckBox;
    cb_scan_resident_memory: TCheckBox;
    ComboBox1: TComboBox;
    edit_max_level: TEdit;
    edit_structsize: TEdit;
    edt_base_from: TEdit;
    edt_base_to: TEdit;
    edt_distributed_password: TEdit;
    edt_distributed_port: TEdit;
    edt_max_offsets_per_node: TEdit;
    edt_reverse_start: TEdit;
    edt_reverse_stop: TEdit;
    edt_stack_size: TEdit;
    edt_thread_count: TEdit;
    edt_thread_stacks: TEdit;
    il: TImageList;
    Label1: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label13: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label9: TLabel;
    lbl_number_of_stack_threads: TLabel;
    lblPort: TLabel;
    lbl_stack_size: TLabel;
    od_load_pointermap: TOpenDialog;
    od_load_region_file: TOpenDialog;
    Panel1: TPanel;
    Panel10: TPanel;
    Panel11: TPanel;
    Panel12: TPanel;
    Panel3: TPanel;
    cb_value_type: TComboBox;
    Panel2: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    Panel6: TPanel;
    Panel7: TPanel;
    Panel8: TPanel;
    Panel9: TPanel;
    rb_generate_pointermap: TRadioButton;
    rb_find_address: TRadioButton;
    rb_find_value: TRadioButton;
    procedure btnOkClick(Sender: TObject);

    procedure can_not_reuse(Sender: TObject);
    procedure cb_address_draw_item(Control: TWinControl; Index: integer;
      ARect: TRect; State: TOwnerDrawState);
    procedure cb_limit_scan_to_region_file_change(Sender: TObject);
    procedure cb_must_start_with_base_change(Sender: TObject);
    procedure cb_connect_to_node_change(Sender: TObject);
    procedure cb_allow_runtime_workers_change(Sender: TObject);
    procedure cb_max_offsets_per_node_change(Sender: TObject);
    procedure cb_must_end_with_specific_offset_change(Sender: TObject);
    procedure cb_negative_offsets_change(Sender: TObject);
    procedure cb_show_advanced_options_change(Sender: TObject);
    procedure cb_static_only_change(Sender: TObject);
    procedure cb_static_stacks_change(Sender: TObject);
    procedure cb_use_loaded_pointermap_change(Sender: TObject);
    procedure cb_compare_to_other_pointermaps_change(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure cb_must_end_with_specific_offset_click(Sender: TObject);
    procedure cb_use_heap_data_click(Sender: TObject);
    procedure panel1_click(Sender: TObject);
    procedure rb_find_value_click(Sender: TObject);
    procedure edt_address_change(Sender: TObject);
    procedure cb_heap_only_click(Sender: TObject);
  private

    firstshow: boolean;

    mainaddress_list: TStringList;

    warned_about_disabling_instant_rescan: boolean;

    procedure iplist_resize(Sender: TObject);
    procedure iplist_wanted_to_delete_last_item(Sender: TObject);
    procedure btnAddClick(Sender: TObject);
    procedure btn_remove_click(Sender: TObject);
    procedure updatepositions;
    procedure pointer_file_list_empty(Sender: TObject);
    procedure pointer_file_list_resize(Sender: TObject);
    procedure update_gui_based_on_saved_pointer_scan_usage;
  public
    reverse: boolean;
    start: ptrUint;
    stop: ptrUint;
    unalligned: boolean;
    automaticaddress: ptrUint;
    structsize: integer;
    max_offsets_per_node: integer;
    maxlevel: integer;
    codescan: boolean;
    threadcount: integer;

    max_offset_deviation: integer;

    base_address_range: TComponentList;

    lbl_offset_list_max_deviation: TLabel;
    edt_offset_list_max_deviation: TEdit;
    offsetlist: TComponentList;
    btn_add_offset: TButton;
    btn_remove_offset: TButton;
    lbl_info_last_offset: TLabel;

    thread_stacks: integer;
    stacksize: integer;
    scannerpriority: TThreadPriority;
    distributedport: word;

    baseStart: ptruint;
    base_stop: ptruint;

    iplist: tip_list;
    pdatafilelist: t_pointer_file_list;
  end;

var
  frmpointerscannersettings: tfrm_pointer_scanner_settings;

implementation

uses MainUnit, {$ifdef windows}frmMemoryAllocHandlerUnit,{$endif} MemoryBrowserFormUnit, ProcessHandlerUnit,
  Globals, parsers{$ifdef windows}, DPIHelper{$endif}, mainunit2;

resourcestring
  rsAdd = 'Add';
  rsRemove = 'Remove';
  rs_idle = 'Idle';
  rs_lowest = 'Lowest';
  rs_lower = 'Lower';
  rs_normal = 'Normal';
  rs_higher = 'Higher';
  rs_highest = 'Highest';
  rs_time_critical = 'TimeCritical';

  str_max_offsets_is_stupid =
    'Sorry, but the max offsets should be 1 or higher, or else disable the checkbox';
  rs_use_loaded_pointermap = 'Use saved pointermap';

  rs_no_compare_files =
    'If you do not use the compare results with other saved pointermap option you will get billions of useless results and giga/terrabytes of wasted diskspace and rescans will take hours if not days. Are you sure ?';
  rs_select_a_file = '<Select a file>';
  rs_scandata_filter = 'All files (*.*)|*.*|Scan Data (*.scandata)|*.scandata';
  rs_reused_the_same_file = 'This file is already in the list of scandata files to be used';
  rs_filename = 'Filename';
  rs_address = 'Address';
  rs_invalid_address = 'Invalid address';
  rs_please_fill_in_an_address_to_look_for = 'Please fill in an address to look for';
  rs_could_not_be_resolved_to_an_ip_address = 'could not be resolved to an IP address';
  rs_has_an_invalid_port = '%s has an invalid port (%s)';
  rs_from = 'From';
  rs_to = 'To';
  rs_last_offset = 'Last offset';
  rs_has_not_been_given_a_valid_address = '%s has not been given a valid address';
  rs_limit_scan_to_specified_region_file = 'Limit scan to specified region file';
  rs_max_deviation = 'Max deviation';
  rs_max_deviation_explentation =
    'The maximum offset size by which the ending ' + 'offset can differ';

procedure update_address_list(combobox: TComboBox);
var
  i: integer;
  maxwidth: integer;
  list: TStringList;
begin
  list := TStringList(combobox.tag);
  if list = nil then exit;

  combobox.Items.Clear;

  maxwidth := combobox.clientwidth - combobox.Left;

  for i := 0 to list.Count - 1 do
  begin
    combobox.items.Add(list.Names[i]);
    maxwidth := max(maxwidth, combobox.Canvas.TextWidth(list[i]));
  end;

  combobox.DropDownCount := max(16, combobox.Items.Count);

  {$ifdef windows}
  SendMessage(combobox.Handle, CB_SETDROPPEDWIDTH, maxwidth+10, 0);
  {$endif}
end;

procedure t_pointer_file_entry.cb_address_draw_item(Control: TWinControl;
  Index: integer; ARect: TRect; State: TOwnerDrawState);
var
  s: string;
  c: TComboBox;
  l: TStrings;
begin
  c := TComboBox(control);
  l := TStrings(c.tag);

  c.Canvas.FillRect(ARect);
  s := l.Strings[Index];
  c.Canvas.TextOut(ARect.Left, ARect.Top, s);
end;

constructor t_pointer_file_entry.Create(imagelist: TImageList; AOwner: TComponent);
var
  bm: tbitmap;
begin
  inherited Create(Aowner);

  AutoSize := True;

  fimagelist := imagelist;

  bevelouter := bvNone;

  lblFileName := TLabel.Create(self);
  lblFileName.OnClick := btn_set_file_click;
  lblFilename.Cursor := crHandPoint;

  btn_set_file := TSpeedButton.Create(self);
  btn_set_file.OnClick := btn_set_file_click;

  btnDelete := TSpeedButton.Create(self);
  btnDelete.OnClick := btnDeleteClick;

  cb_address := TComboBox.Create(self);
  cb_address.Enabled := False;

  btnDelete.Parent := self;
  btnDelete.AnchorSideRight.Side := asrRight;
  btnDelete.AnchorSideRight.Control := self;
  btnDelete.Anchors := [aktop, akRight];
  btnDelete.BorderSpacing.Right := 4;

  bm := tbitmap.Create;
  imagelist.GetBitmap(0, bm);
  btnDelete.Glyph := bm;
  bm.Free;

  cb_address.parent := self;
  cb_address.AnchorSideRight.Control := btnDelete;
  cb_address.AnchorSideRight.side := asrLeft;
  cb_address.Constraints.MinWidth :=
    t_pointer_file_list(aowner).canvas.TextWidth(' DDDDDDDDDDDDDDDD ');

  cb_address.anchors := [aktop, akright];
  cb_address.BorderSpacing.Right := 8;
  cb_address.style := csOwnerDrawEditableFixed;
  cb_address.OnDrawItem := cb_address_draw_item;
  cb_address.ItemHeight := tfrm_pointer_scanner_settings(t_pointer_file_list(
    aowner).Owner).cb_address.ItemHeight;

  Addresslist := TStringList.Create;
  Addresslist.NameValueSeparator := '=';

  cb_address.Tag := ptrint(Addresslist);

  btn_set_file.parent := self;
  btn_set_file.AnchorSideRight.control := cb_address;
  btn_set_file.AnchorSideRight.side := asrLeft;
  btn_set_file.Anchors := [aktop, akright];
  btn_set_file.BorderSpacing.Right := 8;

  bm := tbitmap.Create;
  imagelist.GetBitmap(1, bm);
  btn_set_file.Glyph := bm;

  bm.Free;

  lblFilename.parent := self;

  lblFilename.AnchorSideRight.control := btn_set_file;
  lblFilename.AnchorSideRight.side := asrleft;
  lblFilename.AnchorSideLeft.control := self;
  lblFilename.AnchorSideLeft.side := asrleft;
  lblFilename.AnchorSideTop.Control := btn_set_file;
  lblfilename.AnchorSideTop.Side := asrCenter;

  lblFilename.BorderSpacing.Right := 8;
  lblFilename.BorderSpacing.Left := 4;

  lblfilename.anchors := [aktop, akleft, akright];
  lblFilename.Caption := rs_select_a_file;

  Height := cb_address.Height + 2;

  {$ifdef windows}
  DPIHelper.adjust_speed_button_size(btn_set_file);
  DPIHelper.adjust_speed_button_size(btnDelete);
  {$endif}

end;

destructor t_pointer_file_entry.Destroy;
begin
  if addresslist <> nil then
    addresslist.Free;

  inherited Destroy;
end;

procedure t_pointer_file_entry.btn_set_file_click(Sender: TObject);
var
  od: TOpenDialog;
  l: t_pointer_file_list;
  e: t_pointer_file_entry;
  s: tfrm_pointer_scanner_settings;
  i: integer;
begin
  od := TOpenDialog.Create(self);
  try
    od.DefaultExt := '.scandata';
    od.Filter := rs_scandata_filter;
    od.FilterIndex := 2;
    od.filename := filename;
    if od.Execute then
    begin

      l := t_pointer_file_list(parent);

      for i := 0 to l.Entries.Count - 1 do
      begin
        e := t_pointer_file_entry(l.Entries[i]);
        if (e <> self) and (e.filename = od.FileName) then
          raise Exception.Create(rs_reused_the_same_file);
      end;

      if l.Owner is tfrm_pointer_scanner_settings then
      begin
        s := tfrm_pointer_scanner_settings(l.owner);
        if s.cb_use_loaded_pointermap.Checked and (s.od_load_pointermap.FileName = od.FileName) then
          raise Exception.Create(rs_reused_the_same_file);
      end;

      filename := od.filename;
      cb_address.Enabled := True;
    end;
  finally
    od.Free;
  end;
end;

procedure t_pointer_file_entry.btnDeleteClick(Sender: TObject);
begin
  if assigned(OnDelete) then
    OnDelete(self);
end;

procedure t_pointer_file_entry.setFileName(filename: string);
begin
  ffilename := filename;
  lblfilename.Caption := extractfilename(filename);
  lblfilename.Hint := filename;
  lblfilename.ShowHint := True;

  if fileexists(filename + '.addresslist') then
    TStrings(cb_address.tag).LoadFromFile(filename + '.addresslist');

  update_address_list(cb_address);

  if assigned(fonsetfilename) then
    fonSetFileName(self);

  if (cb_address.Text = '') and (cb_address.items.Count = 1) then
    cb_address.ItemIndex := 0;
end;

procedure t_pointer_file_list.DeleteEntry(Sender: TObject);
var
  e: t_pointer_file_entry;
  i: integer;

  before, after: TControl;
begin

  e := t_pointer_file_entry(Sender);
  i := entries.IndexOf(e);

  if (i <> 0) and (i = entries.Count - 1) and (t_pointer_file_entry(entries[i]).filename = '') then exit;

  if entries.Count > i + 1 then
  begin
    before := e.AnchorSideTop.Control;
    after := t_pointer_file_entry(entries[i + 1]);

    after.AnchorSideTop.Control := before;
  end;

  entries.Delete(i);
  e.Free;

  if entries.Count = 0 then
  begin
    if assigned(f_on_empty_list) then
      f_on_empty_list(self);
  end;
end;

procedure t_pointer_file_list.filename_update(Sender: TObject);
var
  i: integer;
begin

  for i := 0 to entries.Count - 1 do
    if t_pointer_file_entry(entries[i]).filename = '' then exit;

  AddEntry;
end;

function t_pointer_file_list.addentry: t_pointer_file_entry;
var
  e: t_pointer_file_entry;
begin
  e := t_pointer_file_entry.Create(fimagelist, self);
  e.Anchors := [akTop, akLeft, akRight];
  e.parent := self;

  if entries.Count = 0 then
    e.AnchorSideTop.Control := lbl_filenames
  else
    e.AnchorSideTop.Control := t_pointer_file_entry(entries[entries.Count - 1]);

  e.AnchorSideTop.side := asrBottom;
  e.AnchorSideRight.control := self;
  e.AnchorSideRight.Side := asrRight;

  e.AnchorSideLeft.Control := self;
  e.AnchorSideLeft.Side := asrLeft;

  e.BorderSpacing.Top := 2;

  e.OnDelete := DeleteEntry;
  e.OnSetFileName := filename_update;

  entries.Add(e);
  Result := e;

end;

function t_pointer_file_list.getFilename(index: integer): string;
begin
  if (index >= 0) and (index < Count) then
    Result := t_pointer_file_entry(entries[index]).filename
  else
    Result := '';
end;

function t_pointer_file_list.getAddress(index: integer): ptruint;
begin
  if filenames[index] <> '' then
  begin
    try
      Result := StrToQWord('$' + t_pointer_file_entry(entries[index]).cb_address.Text);
    except
      raise Exception.Create(Format(rs_has_not_been_given_a_valid_address, [filenames[index]]));
    end;
  end;
end;

function t_pointer_file_list.getCount: integer;
begin
  Result := entries.Count;
end;

procedure t_pointer_file_list.AdjustPos(Sender: TObject);
var
  e: t_pointer_file_entry;
begin
  if entries.Count > 0 then
  begin
    e := t_pointer_file_entry(Entries[0]);
    lbl_filenames.left := e.lblFilename.Left;
    lbl_address.left := e.cb_address.Left + (e.cb_address.Width div 2) - (lbl_address.Width div 2);
  end;
end;

constructor t_pointer_file_list.Create(imagelist: TImageList; AOwner: TComponent; w: integer);
var
  e: t_pointer_file_entry;
begin
  fimagelist := imagelist;
  inherited Create(AOwner);

  autosize := True;

  if aowner is twincontrol then
  begin
    Width := w;
    parent := twincontrol(aowner);
  end;

  bevelouter := bvNone;

  entries := TList.Create;
  lbl_filenames := TLabel.Create(self);
  lbl_filenames.Caption := rs_filename;
  lbl_filenames.parent := self;

  lbl_address := TLabel.Create(self);
  lbl_address.Caption := rs_address;
  lbl_address.parent := self;

  lbl_address.AnchorSideTop.Control := self;
  lbl_address.AnchorSideTop.Side := asrTop;
  lbl_filenames.AnchorSideTop.Control := self;
  lbl_filenames.AnchorSideTop.Side := asrTop;

  e := AddEntry;

  e.OnResize := AdjustPos;
end;

destructor t_pointer_file_list.Destroy;
var
  i: integer;
begin
  for i := 0 to entries.Count - 1 do
    t_pointer_file_entry(entries[i]).Free;

  entries.Free;

  inherited Destroy;
end;

constructor t_offset_entry.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Text := '0';

  Width := 50;
end;

procedure t_offset_entry.KeyPress(var Key: char);
begin
  if key in ['A'..'F', 'a'..'f', '0'..'9', '+', '-', #0..#31] then
    inherited KeyPress(key)
  else
    key := #0;
end;

procedure t_offset_entry.SetParent(NewParent: TWinControl);
begin
  inherited SetParent(newparent);

  if (newparent <> nil) and (newparent is TCustomControl) then
    Constraints.MinWidth := TCustomControl(newparent).canvas.TextWidth(' XXX ');
end;

function t_offset_entry.getOffset: dword;
var
  o: integer;
begin
  if TryStrToInt('$' + Text, o) then Result := o
  else
    Result := 0;
end;

procedure t_offset_entry.setOffset(x: dword);
begin
  Text := inttohex(x, 1);
end;

procedure tfrm_pointer_scanner_settings.btnOkClick(Sender: TObject);
var
  i, j: integer;
  r: THostResolver = nil;
  p: ptruint = 0;
  comparecount: integer = 0;
  reg: TRegistry = nil;
begin
  if edt_offset_list_max_deviation <> nil then
    max_offset_deviation := StrToInt('$' + edt_offset_list_max_deviation.Text);

  if cb_max_offsets_per_node.Checked then
  begin
    max_offsets_per_node := StrToInt(edt_max_offsets_per_node.Text);
    if max_offsets_per_node <= 0 then
    begin
      MessageDlg(str_max_offsets_is_stupid, mtError, [mbOK], 0);
      exit;
    end;
  end;

  if cb_compare_to_other_pointermaps.Checked then
  begin

    try
      for i := 0 to pdatafilelist.Count - 1 do
      begin
        if pdatafilelist.filenames[i] <> '' then
        begin
          p := pdatafilelist.addresses[i];
          Inc(comparecount);
        end;
      end;
    except
      on e: Exception do
      begin
        MessageDlg(e.Message, mtError, [mbOK], 0);
        exit;
      end;
    end;

    if (not rb_generate_pointermap.Checked) and (comparecount = 0) then
    begin

      if (not warned_about_disabling_instant_rescan) and
        (MessageDlg(rs_no_compare_files, mtWarning, [mbYes, mbNo], 0) <> mrYes) then
        exit;

      warned_about_disabling_instant_rescan := True;
    end;
  end
  else
  begin
    if (not rb_generate_pointermap.Checked) and (not cb_must_start_with_base.Checked) then
    begin
      if (not warned_about_disabling_instant_rescan) and
        (MessageDlg(rs_no_compare_files, mtWarning, [mbYes, mbNo], 0) <> mrYes) then
        exit;

      warned_about_disabling_instant_rescan := True;
    end;
  end;

  start := str_to_q_word_ex('$' + edt_reverse_start.Text);
  stop := str_to_q_word_ex('$' + edt_reverse_stop.Text);

  if cb_must_start_with_base.Checked then
  begin
    baseStart := symhandler.get_address_from_name(edt_base_from.Text);
    base_stop := symhandler.get_address_from_name(edt_base_to.Text);
  end;

  if rb_find_address.Checked then
  begin
    try
      automaticaddress := symhandler.get_address_from_name(cb_address.Text);
    except
      on e: Exception do
      begin
        if cb_address.Text = '' then
          MessageDlg(rs_please_fill_in_an_address_to_look_for, mtError, [mbOK], 0)
        else
          MessageDlg(rs_invalid_address + ' (' + cb_address.Text + ')', mtError, [mbOK], 0);
        exit;
      end;
    end;
  end;

  unalligned := not cb_alligned.Checked;

  structsize := StrToInt(edit_structsize.Text);
  maxlevel := StrToInt(edit_max_level.Text) + 1;

  codescan := False;

  threadcount := StrToInt(edt_thread_count.Text);
  case combobox1.ItemIndex of
    0: scannerpriority := tpIdle;
    1: scannerpriority := tpLowest;
    2: scannerpriority := tpLower;
    3: scannerpriority := tpNormal;
    4: scannerpriority := tpHigher;
    5: scannerpriority := tpHighest;
    6: scannerpriority := tpTimeCritical;
  end;

  if cb_static_stacks.Checked then
  begin
    thread_stacks := StrToInt(edt_thread_stacks.Text);
    stacksize := StrToInt(edt_stack_size.Text);
  end;

  distributedport := StrToInt(edt_distributed_port.Text);

  if cb_connect_to_node.Checked then
  begin
    r := THostResolver.Create(nil);
    r.RaiseOnError := False;

    for i := 0 to iplist.Count - 1 do
      if (iplist[i].host <> '') then
      begin
        r.NameLookup(iplist[i].host);
        if r.HostAddress.s_addr = 0 then
        begin
          MessageDlg(iplist[i].host + ' ' + rs_could_not_be_resolved_to_an_ip_address,
            mtError, [mbOK], 0);
          exit;
        end;

        if not TryStrToInt(iplist[i].port, j) then
        begin
          MessageDlg(Format(rs_has_an_invalid_port, [iplist[i].host, iplist[i].port]),
            mtError, [mbOK], 0);
          exit;
        end;
      end;

    r.Free;
  end;

  modalresult := mrOk;
end;

procedure tfrm_pointer_scanner_settings.can_not_reuse(Sender: TObject);
begin
  cb_accept_non_module_vtable.Enabled := cb_class_pointers_only.Checked;
end;

procedure tfrm_pointer_scanner_settings.cb_address_draw_item(Control: TWinControl;
  Index: integer; ARect: TRect; State: TOwnerDrawState);
var
  s: string;
begin
  cb_address.Canvas.FillRect(ARect);
  s := mainaddress_list.Strings[Index];
  cb_address.Canvas.TextOut(ARect.Left, ARect.Top, s);
end;

procedure tfrm_pointer_scanner_settings.cb_must_start_with_base_change(Sender: TObject);
begin
  panel12.Visible := cb_must_start_with_base.Checked;
  updatepositions;

  if cb_must_start_with_base.Checked then
    cb_static_only.Checked := True;
end;

procedure tfrm_pointer_scanner_settings.iplist_resize(Sender: TObject);
begin
  updatepositions;
end;

procedure tfrm_pointer_scanner_settings.iplist_wanted_to_delete_last_item(Sender: TObject);
begin
  cb_connect_to_node.Checked := False;
end;

procedure tfrm_pointer_scanner_settings.cb_connect_to_node_change(Sender: TObject);
begin
  if cb_connect_to_node.Checked then
    iplist.Visible := True
  else
    iplist.Visible := False;

  updatepositions;
end;

procedure tfrm_pointer_scanner_settings.cb_allow_runtime_workers_change(Sender: TObject);
begin
  edt_distributed_port.Enabled := cb_allow_runtime_workers.Checked;
  edt_distributed_password.Enabled := cb_allow_runtime_workers.Checked;
end;

procedure tfrm_pointer_scanner_settings.cb_max_offsets_per_node_change(Sender: TObject);
begin
  edt_max_offsets_per_node.Enabled := cb_max_offsets_per_node.Checked;
end;

procedure tfrm_pointer_scanner_settings.cb_must_end_with_specific_offset_change(Sender: TObject);
var
  offsetentry: t_offset_entry;
  i: integer;
begin

  if (Sender as TCheckBox).Checked then
  begin
    offsetentry := t_offset_entry.Create(self);

    offsetlist := TComponentList.Create;
    offsetlist.Add(offsetentry);

    with offsetentry do
    begin
      offsetentry.Name := 'edtOffset' + IntToStr(offsetlist.Count);
      AnchorSideTop.Control := cb_must_end_with_specific_offset;
      AnchorSideTop.Side := asrBottom;
      AnchorSideLeft.Control := cb_must_end_with_specific_offset;
      AnchorSideLeft.Side := asrLeft;
      BorderSpacing.Left := 15;

      parent := panel10;
    end;

    if lbl_info_last_offset = nil then
      lbl_info_last_offset := TLabel.Create(self);

    with lbl_info_last_offset do
    begin
      Caption := rs_last_offset;
      AnchorSideLeft.Control := offsetentry;
      AnchorSideLeft.Side := asrRight;
      BorderSpacing.Left := 5;

      parent := panel10;
      Visible := False;
    end;

    if btn_add_offset = nil then
      btn_add_offset := TButton.Create(self);

    with btn_add_offset do
    begin
      Name := 'btnAddOffset';
      Caption := rsAdd;
      AnchorSideLeft.Control := offsetentry;
      AnchorSideLeft.Side := asrRight;
      AnchorSideTop.Control := offsetentry;
      AnchorSideTop.Side := asrTop;

      BorderSpacing.Left := 3;
      constraints.MinWidth := 60;
      autosize := True;

      parent := panel10;
      onclick := btnAddClick;
      Visible := True;
    end;

    if btn_remove_offset = nil then
      btn_remove_offset := TButton.Create(self);

    with btn_remove_offset do
    begin
      Name := 'btnRemoveOffset';
      Caption := rsRemove;
      AnchorSideLeft.Control := btn_add_offset;
      AnchorSideLeft.Side := asrRight;
      AnchorSideTop.Control := btn_add_offset;
      AnchorSideTop.Side := asrTop;
      BorderSpacing.Left := 3;

      constraints.MinWidth := 60;
      autosize := True;

      parent := panel10;
      onclick := btn_remove_click;
      Visible := True;
    end;

    btn_add_offset.AutoSize := False;
    btn_remove_offset.autosize := False;
    i := max(btn_add_offset.Width, btn_remove_offset.Width);
    btn_add_offset.Width := i;
    btn_remove_offset.Width := i;

    lbl_offset_list_max_deviation := TLabel.Create(Self);
    lbl_offset_list_max_deviation.parent := panel10;
    lbl_offset_list_max_deviation.Caption := rs_max_deviation;
    lbl_offset_list_max_deviation.AutoSize := True;
    lbl_offset_list_max_deviation.AnchorSideLeft.Control := cb_must_end_with_specific_offset;
    lbl_offset_list_max_deviation.AnchorSideLeft.Side := asrRight;
    lbl_offset_list_max_deviation.BorderSpacing.Left := 8;

    edt_offset_list_max_deviation := TEdit.Create(self);
    edt_offset_list_max_deviation.parent := panel10;
    edt_offset_list_max_deviation.AnchorSideLeft.Control := lbl_offset_list_max_deviation;
    edt_offset_list_max_deviation.AnchorSideLeft.Side := asrLeft;
    edt_offset_list_max_deviation.AnchorSideTop.Control := offsetentry;
    edt_offset_list_max_deviation.AnchorSideTop.Side := asrtop;
    edt_offset_list_max_deviation.Text := '0';
    edt_offset_list_max_deviation.Hint := rs_max_deviation_explentation;
    edt_offset_list_max_deviation.ShowHint := True;

    edt_offset_list_max_deviation.Constraints.MinWidth := canvas.TextWidth(' xxx ');

    lbl_offset_list_max_deviation.AnchorSideBottom.Control := edt_offset_list_max_deviation;
    lbl_offset_list_max_deviation.AnchorSideBottom.Side := asrTop;

    lbl_offset_list_max_deviation.Anchors := [akLeft, akBottom];
    edt_offset_list_max_deviation.Anchors := [akTop, akLeft];

  end
  else
  begin

    FreeAndNil(offsetlist);
    btn_add_offset.Visible := False;
    btn_remove_offset.Visible := False;
    lbl_info_last_offset.Visible := False;

    if edt_offset_list_max_deviation <> nil then
      edt_offset_list_max_deviation.Free;

    if lbl_offset_list_max_deviation <> nil then
      lbl_offset_list_max_deviation.Free;

    edt_offset_list_max_deviation := nil;
    lbl_offset_list_max_deviation := nil;

  end;

  updatepositions;

end;

procedure tfrm_pointer_scanner_settings.cb_negative_offsets_change(Sender: TObject);
begin
  cb_compressed_pointerscan_file.Enabled := not cb_negative_offsets.Checked;
  if cb_negative_offsets.Checked then
    cb_compressed_pointerscan_file.Checked := False;
end;

procedure tfrm_pointer_scanner_settings.cb_show_advanced_options_change(Sender: TObject);
begin
  panel3.Visible := cb_show_advanced_options.Checked;
  updatepositions;
end;

procedure tfrm_pointer_scanner_settings.cb_static_only_change(Sender: TObject);
begin
  if not cb_static_only.Checked then
    cb_must_start_with_base.Checked := False;
end;

procedure tfrm_pointer_scanner_settings.cb_limit_scan_to_region_file_change(Sender: TObject);
begin
  if cb_limit_scan_to_region_file.Checked then
  begin
    cb_limit_scan_to_region_file.OnChange := nil;
    if od_load_region_file.Execute then
    begin
      cb_limit_scan_to_region_file.Caption :=
        rs_limit_scan_to_specified_region_file + ' ' + extractfilename(od_load_region_file.FileName);
    end
    else
    begin
      cb_limit_scan_to_region_file.Checked := False;
      cb_limit_scan_to_region_file.Caption := rs_limit_scan_to_specified_region_file;
    end;
    cb_limit_scan_to_region_file.OnChange := cb_limit_scan_to_region_file_change;
  end;
end;

procedure tfrm_pointer_scanner_settings.cb_use_loaded_pointermap_change(Sender: TObject);
begin
  if cb_use_loaded_pointermap.Checked then
  begin
    cb_use_loaded_pointermap.OnChange := nil;
    try
      if od_load_pointermap.Execute then
      begin
        cb_use_loaded_pointermap.Caption :=
          rs_use_loaded_pointermap + ':' + ExtractFileName(od_load_pointermap.FileName);

        if fileexists(od_load_pointermap.FileName + '.addresslist') then
        begin
          TStrings(cb_address.tag).LoadFromFile(od_load_pointermap.FileName + '.addresslist');
          update_address_list(cb_address);

          if (cb_address.Text = '') and (cb_address.Items.Count = 1) then
            cb_address.ItemIndex := 0;
        end;

      end
      else
        cb_use_loaded_pointermap.Checked := False;

    finally
      cb_use_loaded_pointermap.OnChange := cb_use_loaded_pointermap_change;
    end;

  end
  else
    cb_use_loaded_pointermap.Caption := rs_use_loaded_pointermap;

  update_gui_based_on_saved_pointer_scan_usage;

end;

procedure tfrm_pointer_scanner_settings.pointer_file_list_empty(Sender: TObject);
begin
  cb_compare_to_other_pointermaps.Checked := False;
end;

procedure tfrm_pointer_scanner_settings.pointer_file_list_resize(Sender: TObject);
begin
  updatepositions;
end;

procedure tfrm_pointer_scanner_settings.cb_compare_to_other_pointermaps_change(Sender: TObject);
begin
  if cb_compare_to_other_pointermaps.Checked then
  begin
    pdatafilelist := t_pointer_file_list.Create(il, self,
      cb_show_advanced_options.left - cb_compare_to_other_pointermaps.left - 8);
    pdatafilelist.Color := clWindow;
    pdatafilelist.BevelOuter := bvNone;
    pdatafilelist.BorderStyle := bsSingle;
    pdatafilelist.AnchorSideTop.Control := cb_compare_to_other_pointermaps;
    pdatafilelist.AnchorSideTop.Side := asrBottom;
    pdatafilelist.AnchorSideLeft.Control := cb_compare_to_other_pointermaps;
    pdatafilelist.AnchorSideLeft.Side := asrLeft;

    pdatafilelist.on_empty_list := pointer_file_list_empty;
    pdatafilelist.OnResize := pointer_file_list_resize;

    pdatafilelist.Anchors := [akTop, akLeft];

    pdatafilelist.AutoSize := True;
    pdatafilelist.DoAutoSize;
    pdatafilelist.AdjustPos(pdatafilelist);

    cb_show_advanced_options.AnchorSideTop.Control := pdatafilelist;
  end
  else
  begin
    warned_about_disabling_instant_rescan := True;
    pdatafilelist.OnResize := nil;
    pdatafilelist.on_empty_list := nil;
    pdatafilelist.Visible := False;
    pdatafilelist.Free;
    pdatafilelist := nil;

    cb_show_advanced_options.AnchorSideTop.Control := cb_compare_to_other_pointermaps;
  end;

  updatepositions;
end;

procedure tfrm_pointer_scanner_settings.FormDestroy(Sender: TObject);
var
  reg: TRegistry;
  i: integer;
  oldlist: TStringList;
begin
  if iplist <> nil then
  begin
    reg := TRegistry.Create;
    reg.RootKey := HKEY_CURRENT_USER;

    if Reg.OpenKey('\Software\' + strDebloatEngine + '\' + ClassName, True) then
    begin
      reg.WriteBool('Advanced', cb_show_advanced_options.Checked);
      reg.WriteBool('warnedAboutDisablingInstantRescan', warned_about_disabling_instant_rescan);

      if TryStrToInt(edt_max_offsets_per_node.Text, i) then
      begin
        reg.WriteBool('MaxOffsetsPerNode Checked', cb_max_offsets_per_node.Checked);
        reg.WriteInteger('MaxOffsetsPerNode Value', i);
      end;

    end;

    if Reg.OpenKey('\Software\' + strDebloatEngine + '\PSNNodeList', False) then
    begin
      oldlist := TStringList.Create;
      try
        reg.GetKeyNames(oldlist);
      except
      end;

      for i := 0 to oldlist.Count - 1 do
        reg.DeleteKey(oldlist[i]);

      oldlist.Free;
    end;

    for i := 0 to iplist.Count - 1 do
    begin
      if iplist[i].host <> '' then
      begin
        if Reg.OpenKey('\Software\' + strDebloatEngine + '\PSNNodeList\' +
          iplist[i].host + ':' + iplist[i].port, True) then
        begin
          reg.WriteString('Password', iplist[i].password);
          reg.WriteBool('StableConnection', iplist[i].stable);
        end;
      end;
    end;

    reg.Free;
    FreeAndNil(iplist);
  end;

  if mainaddress_list <> nil then
    FreeAndNil(mainaddress_list);
end;

procedure tfrm_pointer_scanner_settings.cb_static_stacks_change(Sender: TObject);
begin
  lbl_number_of_stack_threads.Enabled := cb_static_stacks.Checked;
  edt_thread_stacks.Enabled := cb_static_stacks.Checked;

  lbl_stack_size.Enabled := cb_static_stacks.Checked;
  edt_stack_size.Enabled := cb_static_stacks.Checked;
  cb_stack_only.Enabled := cb_static_stacks.Checked;

end;

procedure tfrm_pointer_scanner_settings.FormShow(Sender: TObject);
var
  cpucount: integer;
  i: integer;
begin
  cpucount := GetCPUCount;

  i := max(label4.Width, label2.Width);
  edt_base_from.Width := cb_must_start_with_base.Width - i;
  edt_base_to.Width := cb_must_start_with_base.Width - i;

  if has_hyperthreading then
    cpucount := ceil((cpucount / 2) + (cpucount / 4));

  rb_find_value_click(rb_find_address);

  edt_thread_count.Text := IntToStr(cpucount);

  if processhandler.is64Bit then
  begin
    edt_reverse_start.maxlength := 16;
    edt_reverse_stop.MaxLength := edt_reverse_start.MaxLength;

    if edt_reverse_start.Text = '00000000' then
      edt_reverse_start.Text := '0000000000000000';

    if (edt_reverse_stop.Text = '7FFFFFFF') or (edt_reverse_stop.Text = 'FFFFFFFF') then
    begin
      edt_reverse_stop.Text := '7FFFFFFFFFFFFFFF';
    end;
  end
  else
  begin

    if edt_reverse_start.Text = '0000000000000000' then
      edt_reverse_start.Text := '00000000';

    if (edt_reverse_stop.Text = '7FFFFFFFFFFFFFFF') or (edt_reverse_stop.Text = '7FFFFFFF') then
    begin
      if Is64bitOS then
        edt_reverse_stop.Text := 'FFFFFFFF'
      else
        edt_reverse_stop.Text := '7FFFFFFF';
    end;

    edt_reverse_start.maxlength := 8;
    edt_reverse_stop.MaxLength := edt_reverse_start.MaxLength;
  end;

  i := edit_max_level.left + edit_max_level.Width;
  combobox1.Width := combobox1.Width + (i - (combobox1.left + combobox1.Width));

  i := max(edt_reverse_start.clientwidth, max(canvas.TextWidth(edt_reverse_start.Text),
    canvas.TextWidth(edt_reverse_stop.Text))) + 8;
  edt_reverse_start.clientwidth := i;
  edt_reverse_stop.clientwidth := i;

  {$ifdef windows}
  i:=max(canvas.TextWidth('XXXX')+DPIHelper.get_edit_box_margins(edit_structsize), edit_structsize.clientwidth);
  edit_structsize.clientwidth:=i;
  {$endif}

  i := max(btnOk.Width, btnCancel.Width);
  btnok.autosize := False;
  btnCancel.autosize := False;
  btnok.Width := i;
  btnCancel.Width := i;

  firstshow := False;

  if cb_use_loaded_pointermap.Checked then
  begin

    if fileexists(od_load_pointermap.filename + '.addresslist') then
      TStrings(cb_address.tag).LoadFromFile(od_load_pointermap.filename + '.addresslist');
  end
  else
    MainForm.addresslist.get_address_list(TStrings(cb_address.tag));

  update_address_list(cb_address);
  {$ifdef windows}
  adjust_combobox_size(cb_value_type, self.canvas);
  {$endif}
  cb_address.ItemHeight := cb_value_type.ItemHeight;
  cb_address.Height := cb_value_type.Height;

end;

procedure tfrm_pointer_scanner_settings.FormCreate(Sender: TObject);
var
  reg: tregistry;
  list: TStringList;
  i: integer;
  host, port: string;
begin
  panel3.color := clWindow;
  ComboBox1.Items.Clear;
  with ComboBox1.items do
  begin
    add(rs_idle);
    add(rs_lowest);
    add(rs_lower);
    add(rs_normal);
    add(rs_higher);
    add(rs_highest);
    add(rs_time_critical);
  end;

  ComboBox1.ItemIndex := 3;

  iplist := tip_list.Create(panel11);

  iplist.AnchorSideLeft.Control := cb_connect_to_node;
  iplist.AnchorSideLeft.side := asrLeft;
  iplist.AnchorSideTop.Control := cb_connect_to_node;
  iplist.AnchorSideTop.Side := asrBottom;
  iplist.AnchorSideRight.Control := panel11;
  iplist.AnchorSideRight.Side := asrRight;
  iplist.Anchors := [akTop, akLeft, akRight];

  iplist.OnResize := iplist_resize;
  iplist.on_wanted_to_delete_last_item := iplist_wanted_to_delete_last_item;

  reg := tregistry.Create;
  Reg.RootKey := HKEY_CURRENT_USER;

  if Reg.OpenKey('\Software\' + strDebloatEngine + '\' + ClassName, False) then
  begin
    if reg.ValueExists('Advanced') then
      cb_show_advanced_options.Checked := reg.ReadBool('Advanced');

    if reg.ValueExists('warnedAboutDisablingInstantRescan') then
      warned_about_disabling_instant_rescan := reg.ReadBool('warnedAboutDisablingInstantRescan');

    if reg.ValueExists('MaxOffsetsPerNode Checked') then
      cb_max_offsets_per_node.Checked := reg.ReadBool('MaxOffsetsPerNode Checked');

    if reg.ValueExists('MaxOffsetsPerNode Value') then
      edt_max_offsets_per_node.Text := IntToStr(reg.ReadInteger('MaxOffsetsPerNode Value'));

  end;

  if Reg.OpenKey('\Software\' + strDebloatEngine + '\PSNNodeList', False) then
  begin
    list := TStringList.Create;
    try
      Reg.GetKeyNames(list);
    except
    end;

    for i := 0 to list.Count - 1 do
    begin
      if reg.OpenKey('\Software\' + strDebloatEngine + '\PSNNodeList\' + list[i], False) then
      begin
        while iplist.Count <= i do
          iplist.add;

        iplist[i].host := copy(list[i], 1, pos(':', list[i]) - 1);
        iplist[i].port := copy(list[i], pos(':', list[i]) + 1, length(list[i]));

        if reg.ValueExists('Password') then
          iplist[i].password := reg.ReadString('Password');

        if reg.ValueExists('StableConnection') then
          iplist[i].stable := reg.ReadBool('StableConnection');
      end;
    end;

    list.Free;

  end;

  reg.Free;
  firstshow := True;

  mainaddress_list := TStringList.Create;
  mainaddress_list.NameValueSeparator := '=';

  cb_address.tag := ptruint(mainaddress_list);
end;

procedure tfrm_pointer_scanner_settings.btnAddClick(Sender: TObject);
var
  offsetentry: t_offset_entry;
  before: t_offset_entry;
begin
  before := t_offset_entry(offsetlist[offsetlist.Count - 1]);
  offsetentry := t_offset_entry.Create(self);
  offsetlist.Add(offsetentry);

  with offsetentry do
  begin
    offsetentry.Name := 'edtOffset' + IntToStr(offsetlist.Count);
    AnchorSideLeft.Control := cb_must_end_with_specific_offset;
    AnchorSideLeft.Side := asrLeft;
    AnchorSideTop.Control := before;
    AnchorSideTop.Side := asrBottom;

    BorderSpacing.Left := 15;
    parent := panel10;
  end;

  updatepositions;

  if offsetlist.Count = 2 then
  begin
    lbl_info_last_offset.Visible := True;
    lbl_info_last_offset.AnchorSideTop.Control := t_offset_entry(offsetlist[0]);
    lbl_info_last_offset.AnchorSideTop.Side := asrCenter;
  end;

  btn_add_offset.AnchorSideTop.Control := offsetentry;
end;

procedure tfrm_pointer_scanner_settings.btn_remove_click(Sender: TObject);
var
  before: t_offset_entry;
begin

  offsetlist.Delete(offsetlist.Count - 1);
  if offsetlist.Count > 0 then
  begin
    before := t_offset_entry(offsetlist[offsetlist.Count - 1]);
    btn_add_offset.AnchorSideTop.Control := before;

    if offsetlist.Count = 1 then lbl_info_last_offset.Visible := False;
  end
  else
    cb_must_end_with_specific_offset.Checked := False;

  updatepositions;

end;

procedure tfrm_pointer_scanner_settings.cb_must_end_with_specific_offset_click(Sender: TObject);
begin

end;

procedure tfrm_pointer_scanner_settings.cb_use_heap_data_click(Sender: TObject);
begin
  {$ifdef windows}
  cb_heap_only.Enabled:=cb_use_heap_data.Checked;
  if (frm_memory_alloc_handler<>nil) and (frm_memory_alloc_handler.hookedprocessid<>processid) then
    freeandnil(frm_memory_alloc_handler);

  frm_memory_alloc_handler:=tfrm_memory_alloc_handler.Create(memory_browser);
  frm_memory_alloc_handler.wait_for_initialization_to_finish;

  edt_address_change(cb_address);
  {$endif}
end;

procedure tfrm_pointer_scanner_settings.panel1_click(Sender: TObject);
begin

end;

procedure tfrm_pointer_scanner_settings.rb_find_value_click(Sender: TObject);
var
  gpm: boolean;
  fv: boolean;
begin
  gpm := rb_generate_pointermap.Checked;
  fv := rb_find_value.Checked;

  cb_compare_to_other_pointermaps.Enabled := not gpm;
  cb_address.Enabled := not gpm;
  cb_value_type.Enabled := not gpm;
  cb_static_only.Enabled := not gpm;
  cb_only_one_static.Enabled := not gpm;
  cb_use_heap_data.Enabled := not gpm;
  cb_heap_only.Enabled := not gpm;
  cb_no_loop.Enabled := not gpm;
  cb_max_offsets_per_node.Enabled := not gpm;
  cb_use_loaded_pointermap.Enabled := not gpm;
  cb_must_start_with_base.Enabled := not gpm;
  cb_must_end_with_specific_offset.Enabled := not gpm;

  cb_allow_runtime_workers.Enabled := not gpm;
  cb_connect_to_node.Enabled := not gpm;
  edt_thread_count.Enabled := not gpm;
  edit_structsize.Enabled := not gpm;
  combobox1.Enabled := not gpm;
  edit_max_level.Enabled := not gpm;

  cb_compressed_pointerscan_file.Enabled := not gpm;

  label9.Enabled := not gpm;
  label3.Enabled := not gpm;
  label12.Enabled := not gpm;

  if rb_find_address.Checked then
  begin
    cb_address.Visible := True;
    cb_address.Width := clientwidth - cb_address.left * 2;
    cb_value_type.Visible := False;
  end
  else
  if rb_find_value.Checked then
  begin
    cb_address.Visible := True;
    cb_address.Width := cb_value_type.left - cb_address.Left - 3;
    cb_value_type.Visible := True;
  end;

  if gpm then
    cb_use_loaded_pointermap.Checked := False
  else
  begin
    if fsVisible in FormState then
      cb_address.SetFocus;
  end;

end;

procedure tfrm_pointer_scanner_settings.edt_address_change(Sender: TObject);
var
  haserror: boolean;
begin
  automaticaddress := symhandler.get_address_from_name(cb_address.Text, False, haserror);

  {$ifdef windows}

  if cb_heap_only.Checked then
  begin
   if (frm_memory_alloc_handler.FindAddress(@frm_memory_alloc_handler.heap_baselevel, automaticaddress)<>nil) then
     cb_address.Font.Color:=clGreen
   else
     cb_address.Font.Color:=clRed;
  end else cb_address.Font.Color:=clWindowText;

  {$endif}

end;

procedure tfrm_pointer_scanner_settings.cb_heap_only_click(Sender: TObject);
begin
  edt_address_change(cb_address);
end;

procedure tfrm_pointer_scanner_settings.update_gui_based_on_saved_pointer_scan_usage;
begin

  rb_find_value.Enabled := not (cb_use_loaded_pointermap.Checked);

  if not rb_find_value.Enabled then
    rb_find_address.Checked := True;

  if cb_use_loaded_pointermap.Checked then
  begin
    cb_alligned.Enabled := False;

    cb_heap_only.Checked := False;
    cb_heap_only.Enabled := False;

    cb_use_heap_data.Checked := False;
    cb_use_heap_data.Enabled := False;

    edt_reverse_start.Enabled := False;
    edt_reverse_stop.Enabled := False;

    cb_must_start_with_base.Checked := False;
    cb_must_start_with_base.Enabled := False;

    cb_class_pointers_only.Checked := False;
    cb_class_pointers_only.Enabled := False;

    cb_accept_non_module_vtable.Checked := False;
    cb_accept_non_module_vtable.Enabled := False;

    cb_static_stacks.Enabled := False;
  end
  else
  begin
    cb_alligned.Enabled := True;
    cb_use_heap_data.Enabled := True;
    cb_heap_only.Enabled := cb_use_heap_data.Checked;

    edt_reverse_start.Enabled := True;
    edt_reverse_stop.Enabled := True;
    cb_must_start_with_base.Enabled := True;
    cb_class_pointers_only.Enabled := True;
    cb_accept_non_module_vtable.Enabled := cb_class_pointers_only.Checked;
    cb_static_stacks.Enabled := True;
    ;
  end;

  cb_static_stacks_change(cb_static_stacks);

end;

procedure tfrm_pointer_scanner_settings.updatepositions;
begin

  DoAutoSize;
end;

initialization
  {$i PointerscannerSettingsFrm.lrs}

end.
