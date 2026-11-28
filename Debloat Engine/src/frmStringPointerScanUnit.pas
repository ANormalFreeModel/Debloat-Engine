unit frmStringPointerScanUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, ComCtrls, CEFuncProc, NewKernelHandler, frmStringMapUnit,
  MemFuncs, AvgLvlTree, Menus, bigmemallochandler, Math, maps, oldRegExpr,
  symbolhandler, commonTypeDefs, lmessages, LCLIntf, betterControls, DPIHelper;

const
  wm_sps_done = wm_user + 1;

type

  t_pointerpath = array of dword;
  TDiffkind = (dk_dont_care, dk_must_be_different, dk_must_be_same);

type
  p_mapped_region = ^t_mapped_region;

  t_mapped_region = record
    baseaddress: ptruint;
    size: ptruint;
    previous: p_mapped_region;
    Next: p_mapped_region;
  end;

  p_pointer_list_entry = ^t_pointer_list_entry;

  t_pointer_list_entry = record
    address: ptruint;
    pointsto: ptruint;
    previous: p_pointer_list_entry;
    Next: p_pointer_list_entry;
  end;

type
  t_pointer_record = packed record
    level: integer;
    stringsize: integer;
    unicode: longbool;
    offset: TDwordArray;
  end;
  p_pointer_record = ^t_pointer_record;

  t_pointerfile_reader = class
  private
    pointerfile: TFilestream;
    entrysize: integer;
    fcount: qword;
    pointerfile_levelwidth: integer;

    bufferindex: integer;
    buffersize: integer;
    pointerrecords: p_pointer_record;

    stringbuf: pchar;
    widestringbuf: pwidechar;

    pointermap: TMap;
    ffilename: string;

    function get_byte_from_address(address: ptruint; var error: boolean): byte;
    function get_word_from_address(address: ptruint; var error: boolean): word;
    function get_d_word_from_address(address: ptruint; var error: boolean): dword;
    function get_q_word_from_address(address: ptruint; var error: boolean): qword;
    function get_single_from_address(address: ptruint; var error: boolean): single;
    function get_double_from_address(address: ptruint; var error: boolean): double;
    function get_pointer_from_address(address: ptruint; var error: boolean): ptruint;
  public
    vartype: t_variable_type;
    procedure clear_pointer_cache;
    function get_pointer_rec(index: qword): p_pointer_record;
    function get_address_from_pointer_record(p: p_pointer_record; baseaddress: ptruint;
      shadow: ptruint; shadowsize: integer): ptruint;
    function get_string_from_pointer_record(p: p_pointer_record; address: ptruint;
      shadow: ptruint; shadowsize: integer): string;
    function get_string_and_address(index: qword; var address: ptruint;
      out p: p_pointer_record; shadow: ptruint; shadowsize: integer): string;

    constructor Create(filename: string);
    destructor Destroy; override;

    property level_width: integer read pointerfile_levelwidth;
    property Count: qword read fcount;
    property filename: string read ffilename;
  end;

  Trescan = class(tthread)
  private
    outputfile: tfilestream;
    isstringscan: boolean;
    mustbestart: boolean;
    regEx: TRegExprEngine;
    diffkind: TDiffkind;
    pointerfilereader: t_pointerfile_reader;

    address, address2: ptruint;
    shadow, shadow2: ptruint;
    shadowsize, shadowsize2: integer;

    mustbeinregion: boolean;
    pointerstart, pointerend: ptruint;
    outputfilename: string;
    oldpointerfilename: string;

    results: TMemorystream;
    fcount: qword;
    fCurrentPosition: qword;

    vartype: t_variable_type;
    lastwrite: dword;

    owner_frm_string_pointer_scan: TCustomForm;

    procedure addPointer(p: p_pointer_record);
    procedure flush_results;

    function check_byte(p: p_pointer_record): boolean;
    function check_word(p: p_pointer_record): boolean;
    function check_d_word(p: p_pointer_record): boolean;
    function check_q_word(p: p_pointer_record): boolean;
    function check_single(p: p_pointer_record): boolean;
    function check_double(p: p_pointer_record): boolean;
    function checkPointer(p: p_pointer_record): boolean;
  public
    procedure Execute; override;
    constructor Create(suspended: boolean; address, address2: ptruint;
      mustbeinregion: boolean; pointerstart, pointerend: ptruint;
      isstringscan, caseSensitive, mustbestart: boolean; reg_exstr: string;
      diffkind: TDiffkind; vartype: t_variable_type; oldpointerfilename: string;
      outputfilename: string; owner_frm_string_pointer_scan: TCustomForm);
    destructor Destroy; override;
    property Count: qword read fcount;
    property currentPosition: qword read fCurrentPosition;
  end;

  t_scanner = class(tthread)
  private
    baseaddress: ptruint;
    shadow: ptruint;
    shadowsize: ptruint;
    baseaddress2: ptruint;
    shadow2: ptruint;
    shadowsize2: ptruint;

    diffkind: Tdiffkind;
    vartype: t_variable_type;
    structsize: ptruint;
    maxlevel: ptruint;
    mapped_regions: TAvgLvlTree;
    pointerlist: TAvgLvlTree;

    tempvariablebuffer, tempvariablebuffer2: pbytearray;
    variablesize: integer;
    valuemap: tmap;

    bma: t_big_memory_alloc_handler;

    Count: integer;

    fillpointerblock: pointer;

    results: TMemorystream;
    resultfile: tfilestream;
    lastwrite: dword;

    is_data_scan: boolean;
    alignment: integer;

    mustbeinregion: boolean;
    pointerstart: ptruint;
    pointerstop: ptruint;
    owner_frm_string_pointer_scan: TCustomForm;

    is64bittarget: boolean;

    procedure handle_block(blockaddress: ptruint; level: integer; path: t_pointerpath);
    function add_string_path(level: integer; path: t_pointerpath; stringsize: integer;
      unicode: longbool): boolean;
    function compare_path(level: integer; path: t_pointerpath; stringsize: integer): boolean;

    function get_address_from_path(base: ptruint; column: integer; level: integer;
      const path: t_pointerpath): ptruint;

    procedure map_region_if_needed(blockaddress: ptruint; size: integer);
    procedure fill_pointers(base: ptruint; size: integer);
    function get_first_pointer_entry(base: ptruint): p_pointer_list_entry;

    function getPointerValue(address: ptruint; column: integer): ptruint;

    procedure flush_results;
  public
    progress: t_pointerpath;

    procedure Execute; override;
    constructor Create(is_data_scan, mustbeinregion: boolean; alignment: integer;
      pointerstart, pointerstop: ptruint; baseaddress: ptruint; shadow: ptruint;
      shadowsize: ptruint; baseaddress2: ptruint; shadow2: ptruint; shadowsize2: integer;
      diffkind: TDiffkind; vartype: t_variable_type; mapvalues: boolean;
      structsize: integer; maxlevel: integer; mapped_regions, pointerlist: TAvgLvlTree;
      bma: t_big_memory_alloc_handler; filename: string; owner_frm_string_pointer_scan: TCustomForm);
    destructor Destroy; override;
  end;

  tfrm_string_pointer_scan = class(TForm)
    btn_new_scan: TButton;
    btn_scan: TButton;
    cb_case_sensitive: TCheckBox;
    cb_has_shadow: TCheckBox;
    cb_has_shadow2: TCheckBox;
    cb_must_be_start: TCheckBox;
    cb_reg_exp: TCheckBox;
    cb_pointer_in_range: TCheckBox;
    cb_map_pointer_values: TCheckBox;
    cb_reuse_stringmap: TCheckBox;
    combo_compare_type: TComboBox;
    combo_type: TComboBox;
    edt_base: TEdit;
    edt_max_level: TEdit;
    edt_shadow_address: TEdit;
    edt_shadow_address2: TEdit;
    edt_pointer_start: TEdit;
    edt_pointer_stop: TEdit;
    edt_alignsize: TEdit;
    edt_extra: TEdit;
    edt_reg_exp: TEdit;
    edt_shadow_size: TEdit;
    edt_shadow_size2: TEdit;
    edt_structsize: TEdit;
    find_dialog1: TFindDialog;
    sp_image_list: TImageList;
    lbl_base_region: TLabel;
    lbl_info: TLabel;
    lbl_max_level: TLabel;
    lblSize: TLabel;
    lblsize2: TLabel;
    lbl_structsize: TLabel;
    lbl_compare: TLabel;
    lbl_align: TLabel;
    lbl_and: TLabel;
    lbl_string: TLabel;
    lbl_extra: TLabel;
    lblvds: TLabel;
    ListView1: TListView;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    mi_find: TMenuItem;
    mi_find_next: TMenuItem;
    mi_new_scan: TMenuItem;
    mi_open: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem7: TMenuItem;
    mi_clear_cache: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    OpenDialog1: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    Panel6: TPanel;
    Panel7: TPanel;
    Panel8: TPanel;
    Panel9: TPanel;
    pm_pointerfile: TPopupMenu;
    ProgressBar1: TProgressBar;
    rb_diff_dont_care: TRadioButton;
    rb_must_be_different: TRadioButton;
    rb_must_be_same: TRadioButton;
    rb_stringscan: TRadioButton;
    rb_datascan: TRadioButton;
    SaveDialog1: TSaveDialog;
    statusupdater: TTimer;
    procedure btn_scan_click(Sender: TObject);
    procedure cb_has_shadow_change(Sender: TObject);
    procedure cb_reg_exp_change(Sender: TObject);
    procedure cb_pointer_in_range_change(Sender: TObject);
    procedure cb_reuse_stringmap_change(Sender: TObject);
    procedure combo_type_change(Sender: TObject);
    procedure edt_base_change(Sender: TObject);
    procedure edt_extra_change(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure list_view1_custom_draw_item(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: boolean);

    procedure list_view1_data(Sender: TObject; Item: TListItem);
    procedure ListView1DblClick(Sender: TObject);
    procedure mi_find_click(Sender: TObject);
    procedure mi_new_scan_click(Sender: TObject);
    procedure mi_open_click(Sender: TObject);
    procedure menu_item7_click(Sender: TObject);
    procedure mi_clear_cache_click(Sender: TObject);
    procedure menu_item6_click(Sender: TObject);
    procedure panel3_click(Sender: TObject);
    procedure rb_datascan_change(Sender: TObject);
    procedure rb_diff_dont_care_change(Sender: TObject);
    procedure statusupdater_timer(Sender: TObject);
  private
    loaded_form_position: boolean;
    mapped_regions: TAvgLvlTree;

    pointerlist: TAvgLvlTree;

    bma: t_big_memory_alloc_handler;

    scanner: t_scanner;
    rescanner: TRescan;
    pointerfilereader: t_pointerfile_reader;

    address, address2: ptruint;
    shadow, shadow2: ptruint;
    shadowsize, shadowsize2: integer;
    has_address2: boolean;

    scanning: boolean;

    function map_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
    function pointer_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
    procedure cleanup;
    procedure open_pointerfile(filename: string);
    procedure scan_done;

    function get_string_from_pointer(address: ptruint; offsets: TDwordArray;
      level, bytesize: integer; unicode: boolean; var a: ptruint): string;
    procedure set_gui_state_enabled(state: boolean);
  public
    procedure disable_gui;
    procedure enable_gui;
  end;

var
  frm_string_pointer_scan: tfrm_string_pointer_scan;

implementation

uses frmStructPointerRescanUnit, MemoryBrowserFormUnit, ProcessHandlerUnit, Parsers;

resourcestring
  rs_generating_stringmap = 'Generating stringmap';
  rs_generated_scanning = 'Generated. Scanning...';
  rs_this_address_is_not_accessible = 'This address is not accessible';
  rs_stop = 'Stop';
  rs_terminating = 'Terminating...';
  rs_are_you_sure_yo = 'Are you sure you wish to start a new scan?';
  rs_scan = 'Scan';
  rs_scanning_foun = 'Scanning... Found %s';
  rs_spsu_not_yet_implemented = 'Not yet implemented';
  rs_spsufuuuu = 'FUUUU';
  rs_spsufuuuuu = 'FUUUUU';
  rs_spsu_exception = 'Exception:';
  rs_spsu_offset = 'Offset ';
  rs_spsu_address = 'Address';
  rs_spsu_address2 = 'Address 2';
  rs_spsu_rescan = 'Rescan';
  rs_spsu_found = 'Found:';
  rs_spsu_scan_done_found = 'Scan done! Found ';
  rs_spsu_errorduring_scan_no_scanresults = 'Error during scan. No scanresults available';

function t_pointerfile_reader.get_byte_from_address(address: ptruint; var error: boolean): byte;
var
  x: ptruint;
begin
  error := not readprocessmemory(processhandle, pointer(address), @Result, 1, x);
  error := error or (x <> 1);
end;

function t_pointerfile_reader.get_word_from_address(address: ptruint; var error: boolean): word;
var
  x: ptruint;
begin
  error := not readprocessmemory(processhandle, pointer(address), @Result, 2, x);
  error := error or (x <> 2);
end;

function t_pointerfile_reader.get_d_word_from_address(address: ptruint; var error: boolean): dword;
var
  x: ptruint;
begin
  error := not readprocessmemory(processhandle, pointer(address), @Result, 4, x);
  error := error or (x <> 4);
end;

function t_pointerfile_reader.get_q_word_from_address(address: ptruint; var error: boolean): qword;
var
  x: ptruint;
begin
  error := not readprocessmemory(processhandle, pointer(address), @Result, 8, x);
  error := error or (x <> 8);
end;

function t_pointerfile_reader.get_single_from_address(address: ptruint;
  var error: boolean): single;
var
  x: ptruint;
begin
  error := not readprocessmemory(processhandle, pointer(address), @Result, 4, x);
  error := error or (x <> 4);
end;

function t_pointerfile_reader.get_double_from_address(address: ptruint;
  var error: boolean): double;
var
  x: ptruint;
begin
  error := not readprocessmemory(processhandle, pointer(address), @Result, 8, x);
  error := error or (x <> 8);
end;

function t_pointerfile_reader.get_pointer_from_address(address: ptruint;
  var error: boolean): ptruint;
var
  x: ptruint;
begin
  Result := 0;
  error := not readprocessmemory(processhandle, pointer(address), @Result,
    processhandler.pointersize, x);
  error := error or (x <> processhandler.pointersize);
end;

procedure t_pointerfile_reader.clear_pointer_cache;
begin
  pointermap.Clear;
end;

function t_pointerfile_reader.get_pointer_rec(index: qword): p_pointer_record;
var
  blocksize: integer;
  newpos: int64;
begin

  Result := nil;

  if (buffersize = 0) or (not in_range_q(index, bufferindex, bufferindex + buffersize - 1)) then
  begin

    blocksize := Count - index;
    blocksize := min(blocksize, 4096);

    newpos := sizeof(pointerfile_levelwidth) + index * entrysize;

    pointerfile.Position := newpos;

    if pointerfile.Read(pointerrecords^, entrysize * blocksize) = entrysize * blocksize then
    begin
      bufferindex := index;
      buffersize := blocksize;
    end
    else
      exit(nil);
  end;

  Result := p_pointer_record(ptruint(pointerrecords) + (index - bufferindex) * entrysize);
end;

function t_pointerfile_reader.get_address_from_pointer_record(p: p_pointer_record;
  baseaddress: ptruint; shadow: ptruint; shadowsize: integer): ptruint;
var
  address: ptruint;
  a: ptruint;
  i: integer;
  x: ptruint;
  dp: pptruint;
begin
  Result := 0;

  address := baseaddress + p.offset[0];

  if shadow <> 0 then
  begin
    if in_range_q(address, baseaddress, baseaddress + shadowsize) then
      address := address + (shadow - baseaddress);
  end;

  for i := 1 to p.level do
  begin
    dp := pointermap.GetDataPtr(address);
    if dp <> nil then
    begin
      address := dp^;
      if address = 0 then
        exit;
    end
    else
    begin
      a := 0;
      if not readprocessmemory(processhandle, pointer(address), @a,
        processhandler.pointersize, x) then
        a := 0;

      if (shadow <> 0) and (in_range_q(a, baseaddress, baseaddress + shadowsize)) then
        a := a + (shadow - baseaddress);

      pointermap.Add(address, a);
      address := a;

      if a = 0 then
        exit;
    end;

    address := address + p.offset[i];
  end;

  Result := address;
end;

function t_pointerfile_reader.get_string_from_pointer_record(p: p_pointer_record;
  address: ptruint; shadow: ptruint; shadowsize: integer): string;
var
  i, j: integer;
  x: ptruint;
  e: boolean;
begin
  Result := '';
  address := get_address_from_pointer_record(p, address, shadow, shadowsize);
  if address > 0 then
  begin
    case vartype of
      vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double, vtPointer:
      begin
        e := False;
        case vartype of
          vt_byte: Result := IntToStr(get_byte_from_address(address, e));
          vt_word: Result := IntToStr(get_word_from_address(address, e));
          vt_dword: Result := IntToStr(get_d_word_from_address(address, e));
          vtQword: Result := IntToStr(get_q_word_from_address(address, e));
          vt_single: Result := format('%.3f', [get_single_from_address(address, e)]);
          vt_double: Result := format('%.3f', [get_double_from_address(address, e)]);
          vtPointer: Result := IntToHex(get_pointer_from_address(address, e),
              processhandler.pointersize * 2);
        end;
      end;

      vtString:
      begin

        if p.stringsize > 0 then
          i := min(p.stringsize, 510)
        else
          i := 16;

        if readprocessmemory(processhandle, pointer(address), stringbuf, i, x) then
        begin
          stringbuf[i] := #0;
          stringbuf[i + 1] := #0;

          if p.stringsize <= 0 then
          begin

            if stringbuf[1] = #0 then
              p.unicode := True;

          end;

          if p.unicode then
            Result := widestringbuf
          else
            Result := stringbuf;

        end;

      end
      else
        Result := rs_spsu_not_yet_implemented;

    end;
  end;

end;

function t_pointerfile_reader.get_string_and_address(index: qword; var address: ptruint;
  out p: p_pointer_record; shadow: ptruint; shadowsize: integer): string;
begin
  Result := '';
  p := get_pointer_rec(index);
  if p <> nil then
  begin
    Result := get_string_from_pointer_record(p, address, shadow, shadowsize);
    address := get_address_from_pointer_record(p, address, shadow, shadowsize);
  end;
end;

constructor t_pointerfile_reader.Create(filename: string);
begin
  ffilename := filename;
  pointerfile := TFileStream.Create(filename, fmOpenRead or fmShareDenyNone);
  pointerfile.ReadBuffer(pointerfile_levelwidth, sizeof(pointerfile_levelwidth));

  entrysize := (pointerfile_levelwidth + 4) * sizeof(dword);
  fcount := (pointerfile.size - sizeof(pointerfile_levelwidth)) div (entrysize);

  getmem(pointerrecords, entrysize * 4096);

  getmem(stringbuf, 512);
  widestringbuf := pwidechar(stringbuf);

  pointermap := TMap.Create(ituPtrSize, sizeof(pointer));

end;

destructor t_pointerfile_reader.Destroy;
begin
  if pointerfile <> nil then
    FreeAndNil(pointerfile);

  if pointerrecords <> nil then
    FreeMemAndNil(pointerrecords);

  if stringbuf <> nil then
    FreeMemAndNil(stringbuf);

  if pointermap <> nil then
    FreeAndNil(pointermap);

  inherited Destroy;
end;

procedure TRescan.flush_results;
begin
  lastwrite := GetTickCount;
  outputfile.WriteBuffer(results.Memory^, results.position);
  results.position := 0;
end;

procedure TRescan.addPointer(p: p_pointer_record);
begin
  Inc(fcount);
  results.WriteBuffer(p^, pointerfilereader.entrysize);

  if ((gettickcount - lastwrite) > 5 * 60 * 1000) or (results.Position >= (15 * 1024 * 1024)) then
    flush_results;
end;

function TRescan.check_byte(p: p_pointer_record): boolean;
var
  error: boolean;
  a: ptruint;
  v, v2: byte;
begin
  Result := False;
  a := pointerfilereader.get_address_from_pointer_record(p, address, shadow, shadowsize);
  if (a <> 0) and ((not mustbeinregion) or (InRangeX(a, pointerstart, pointerend))) then
  begin
    v := pointerfilereader.get_byte_from_address(a, error);
    Result := not error;

    if Result and (address2 <> 0) then
    begin
      a := pointerfilereader.get_address_from_pointer_record(p, address2, shadow2, shadowsize2);
      if a <> 0 then
      begin
        v2 := pointerfilereader.get_byte_from_address(a, error);
        Result := not error;

        if Result and (diffkind <> dk_dont_care) then
        begin
          if diffkind = dk_must_be_different then
            Result := v <> v2
          else
            Result := v = v2;
        end;

      end
      else
        Result := False;
    end;
  end;
end;

function TRescan.check_word(p: p_pointer_record): boolean;
var
  error: boolean;
  a: ptruint;
  v, v2: word;
begin
  Result := False;
  a := pointerfilereader.get_address_from_pointer_record(p, address, shadow, shadowsize);
  if (a <> 0) and ((not mustbeinregion) or (InRangeX(a, pointerstart, pointerend))) then
  begin
    v := pointerfilereader.get_word_from_address(a, error);
    Result := not error;

    if Result and (address2 <> 0) then
    begin
      a := pointerfilereader.get_address_from_pointer_record(p, address2, shadow2, shadowsize2);
      if a <> 0 then
      begin
        v2 := pointerfilereader.get_word_from_address(a, error);
        Result := not error;

        if Result and (diffkind <> dk_dont_care) then
        begin
          if diffkind = dk_must_be_different then
            Result := v <> v2
          else
            Result := v = v2;
        end;

      end
      else
        Result := False;
    end;
  end;
end;

function TRescan.check_d_word(p: p_pointer_record): boolean;
var
  error: boolean;
  a: ptruint;
  v, v2: Dword;
begin
  Result := False;
  a := pointerfilereader.get_address_from_pointer_record(p, address, shadow, shadowsize);
  if (a <> 0) and ((not mustbeinregion) or (InRangeX(a, pointerstart, pointerend))) then
  begin
    v := pointerfilereader.get_d_word_from_address(a, error);
    Result := not error;

    if Result and (address2 <> 0) then
    begin
      a := pointerfilereader.get_address_from_pointer_record(p, address2, shadow2, shadowsize2);
      if a <> 0 then
      begin
        v2 := pointerfilereader.get_d_word_from_address(a, error);
        Result := not error;

        if Result and (diffkind <> dk_dont_care) then
        begin
          if diffkind = dk_must_be_different then
            Result := v <> v2
          else
            Result := v = v2;
        end;

      end
      else
        Result := False;
    end;
  end;
end;

function TRescan.check_q_word(p: p_pointer_record): boolean;
var
  error: boolean;
  a: ptruint;
  v, v2: Qword;
begin
  Result := False;
  a := pointerfilereader.get_address_from_pointer_record(p, address, shadow, shadowsize);
  if (a <> 0) and ((not mustbeinregion) or (InRangeX(a, pointerstart, pointerend))) then
  begin
    v := pointerfilereader.get_q_word_from_address(a, error);
    Result := not error;

    if Result and (address2 <> 0) then
    begin
      a := pointerfilereader.get_address_from_pointer_record(p, address2, shadow2, shadowsize2);
      if a <> 0 then
      begin
        v2 := pointerfilereader.get_q_word_from_address(a, error);
        Result := not error;

        if Result and (diffkind <> dk_dont_care) then
        begin
          if diffkind = dk_must_be_different then
            Result := v <> v2
          else
            Result := v = v2;
        end;

      end
      else
        Result := False;
    end;
  end;
end;

function TRescan.check_single(p: p_pointer_record): boolean;
var
  error: boolean;
  a: ptruint;
  v, v2: single;
begin
  Result := False;
  a := pointerfilereader.get_address_from_pointer_record(p, address, shadow, shadowsize);
  if (a <> 0) and ((not mustbeinregion) or (InRangeX(a, pointerstart, pointerend))) then
  begin
    v := pointerfilereader.get_single_from_address(a, error);
    Result := not error;

    if Result and (address2 <> 0) then
    begin
      a := pointerfilereader.get_address_from_pointer_record(p, address2, shadow2, shadowsize2);
      if a <> 0 then
      begin
        v2 := pointerfilereader.get_single_from_address(a, error);
        Result := not error;

        if Result and (diffkind <> dk_dont_care) then
        begin
          if diffkind = dk_must_be_different then
            Result := v <> v2
          else
            Result := v = v2;
        end;

      end
      else
        Result := False;
    end;
  end;
end;

function TRescan.check_double(p: p_pointer_record): boolean;
var
  error: boolean;
  a: ptruint;
  v, v2: double;
begin
  Result := False;
  a := pointerfilereader.get_address_from_pointer_record(p, address, shadow, shadowsize);
  if (a <> 0) and ((not mustbeinregion) or (InRangeX(a, pointerstart, pointerend))) then
  begin
    v := pointerfilereader.get_double_from_address(a, error);
    Result := not error;

    if Result and (address2 <> 0) then
    begin
      a := pointerfilereader.get_address_from_pointer_record(p, address2, shadow2, shadowsize2);
      if a <> 0 then
      begin
        v2 := pointerfilereader.get_double_from_address(a, error);
        Result := not error;

        if Result and (diffkind <> dk_dont_care) then
        begin
          if diffkind = dk_must_be_different then
            Result := v <> v2
          else
            Result := v = v2;
        end;

      end
      else
        Result := False;
    end;
  end;
end;

function TRescan.checkPointer(p: p_pointer_record): boolean;
var
  error: boolean;
  a: ptruint;
  v, v2: PtrUint;
begin
  Result := False;
  a := pointerfilereader.get_address_from_pointer_record(p, address, shadow, shadowsize);
  if (a <> 0) and ((not mustbeinregion) or (InRangeX(a, pointerstart, pointerend))) then
  begin
    v := pointerfilereader.get_pointer_from_address(a, error);
    Result := not error;

    if Result and (address2 <> 0) then
    begin
      a := pointerfilereader.get_address_from_pointer_record(p, address2, shadow2, shadowsize2);
      if a <> 0 then
      begin
        v2 := pointerfilereader.get_pointer_from_address(a, error);
        Result := not error;

        if Result and (diffkind <> dk_dont_care) then
        begin
          if diffkind = dk_must_be_different then
            Result := v <> v2
          else
            Result := v = v2;
        end;

      end
      else
        Result := False;
    end;
  end;
end;

procedure TRescan.Execute;
var
  i, j: integer;
  p: p_pointer_record;

  s, s2: string;
  passed: boolean;
  index, len: integer;
begin

  try
    for i := 0 to pointerfilereader.Count - 1 do
    begin
      p := pointerfilereader.get_pointer_rec(i);

      case vartype of
        vt_byte: passed := check_byte(p);
        vt_word: passed := check_word(p);
        vt_dword: passed := check_d_word(p);
        vtQword: passed := check_q_word(p);
        vt_single: passed := check_single(p);
        vt_double: passed := check_double(p);
        vtPointer: passed := checkPointer(p);

        vtString:
        begin
          s := pointerfilereader.get_string_from_pointer_record(p, address, shadow, shadowsize);

          if (address <> 0) and ((not mustbeinregion) or
            (InRangeX(address, pointerstart, pointerend))) then
          begin

            if s <> '' then
            begin
              if regex <> nil then
              begin

                index := 0;
                len := 0;
                passed := RegExprPos(regex, PChar(s), index, len);

                if passed and mustbestart then
                  passed := index = 0;
              end
              else
              begin
                passed := True;
                if isstringscan then
                begin

                  for j := 1 to min(length(s), 4) do
                    if not (s[j] in [#$20..#$7f]) then
                    begin
                      passed := False;
                      break;
                    end;

                end;
              end;
            end
            else
              passed := False;

            if passed and (address2 <> 0) then
            begin
              s2 := pointerfilereader.get_string_from_pointer_record(p, address2,
                shadow2, shadowsize2);

              if (s2 <> '') then
              begin
                if (diffkind <> dk_dont_care) then
                begin
                  if diffkind = dk_must_be_different then
                    passed := s <> s2
                  else
                    passed := s = s2;
                end;
              end
              else
                passed := False;

              if (passed) and (regex <> nil) then
              begin
                index := 0;
                len := 0;
                passed := RegExprPos(regex, PChar(s2), index, len);

                if passed and mustbestart then
                  passed := index = 0;
              end;
            end;

          end;
        end;
      end;

      if passed then
        addPointer(p);

      if terminated then exit;

      fCurrentPosition := i;
    end;

    flush_results;

  finally
    if outputfile <> nil then
      FreeAndNil(outputfile);

    if results <> nil then
      FreeAndNil(results);

    if pointerfilereader <> nil then
      FreeAndNil(pointerfilereader);

    if not deletefile(outputfilename) then
      OutputDebugString('Failure deleting ' + outputfilename);

    RenameFile(outputfilename + '.temp', outputfilename);

    Queue(tfrm_string_pointer_scan(owner_frm_string_pointer_scan).scan_done);
  end;

end;

constructor TRescan.Create(suspended: boolean; address, address2: ptruint;
  mustbeinregion: boolean; pointerstart, pointerend: ptruint;
  isstringscan, caseSensitive, mustbestart: boolean; reg_exstr: string;
  diffkind: TDiffkind; vartype: t_variable_type; oldpointerfilename: string;
  outputfilename: string; owner_frm_string_pointer_scan: TCustomForm);
var
  regflags: tregexprflags;
  lw: integer;
begin
  self.vartype := vartype;

  self.isstringscan := isstringscan;
  self.mustbestart := mustbestart;
  self.diffkind := diffkind;

  self.oldpointerfilename := oldpointerfilename;
  pointerfilereader := t_pointerfile_reader.Create(oldpointerfilename);
  pointerfilereader.vartype := vartype;

  self.address := address;
  self.address2 := address2;
  self.mustbeinregion := mustbeinregion;
  self.pointerstart := pointerstart;
  self.pointerend := pointerend;
  self.outputfilename := outputfilename;

  self.owner_frm_string_pointer_scan := owner_frm_string_pointer_scan;

  pointerfilereader.clear_pointer_cache;

  if isstringscan then
  begin
    if reg_exstr <> '' then
    begin
      if CaseSensitive then
        regflags := []
      else
        regflags := [ref_caseinsensitive];

      self.regex := GenerateRegExprEngine(PChar(reg_exstr), regflags);
    end;
  end;

  outputfile := TFileStream.Create(outputfilename + '.temp', fmCreate or fmShareDenyNone);
  outputfile.Free;
  outputfile := TFileStream.Create(Outputfilename + '.temp', fmOpenWrite or fmShareDenyNone);

  lastwrite := GetTickCount;

  lw := pointerfilereader.level_width;
  outputfile.WriteBuffer(lw, sizeof(lw));

  results := TMemoryStream.Create;

  results.size := 16 * 1024 * 1024;

  inherited Create(suspended);
end;

destructor TRescan.Destroy;
begin
  if pointerfilereader <> nil then
    FreeAndNil(pointerfilereader);

  if outputfile <> nil then
    FreeAndNil(outputfile);

  if results <> nil then
    FreeAndNil(results);

  inherited Destroy;
end;

function t_scanner.getPointerValue(address: ptruint; column: integer): ptruint;
var
  search: t_pointer_list_entry;
  pe: TAvgLvlTreeNode;
  r: p_pointer_list_entry;
begin
  if column = 1 then
  begin
    if (shadow <> 0) and (in_range_q(address, baseaddress, baseaddress + shadowsize)) then
      address := address + (shadow - baseaddress);
  end
  else
  begin
    if (shadow2 <> 0) and (in_range_q(address, baseaddress2, baseaddress2 + shadowsize2)) then
      address := address + (shadow2 - baseaddress2);
  end;

  Result := 0;
  map_region_if_needed(address, structsize);
  search.address := address;
  pe := pointerlist.Find(@search);
  if pe <> nil then
  begin
    r := pe.Data;
    Result := r.pointsto;
  end;
end;

function t_scanner.get_first_pointer_entry(base: ptruint): p_pointer_list_entry;
var
  pe: TAvgLvlTreeNode;
  search: t_pointer_list_entry;
  r: p_pointer_list_entry;
begin
  r := nil;
  zeromemory(@search, sizeof(search));
  search.address := base;

  pe := pointerlist.FindNearest(@search);

  if pe <> nil then
  begin
    r := pe.Data;

    while (r <> nil) and (r.address < base) do
      r := r.Next;

  end;

  Result := r;
end;

procedure t_scanner.fill_pointers(base: ptruint; size: integer);
var
  x: ptruint;
  i: integer;
  p: p_pointer_list_entry;
  pe, prev, Next: TAvgLvlTreeNode;
  a: ptruint;
begin
  if readprocessmemory(processhandle, pointer(base), fillpointerblock, size, x) then
  begin

    if is64bittarget then
    begin
      for i := 0 to (x div 8) - 1 do
      begin
        a := PPtrUintArray(fillpointerblock)[i];

        if shadow <> 0 then
        begin
          if in_range_q(a, baseaddress, baseaddress + shadowsize) then
            a := a + (shadow - baseaddress);

          PPtrUintArray(fillpointerblock)[i] := a;
        end;

        if (a > $10000) and ((a mod 8) = 0) and (isreadable(a)) then
        begin
          p := bma.alloc(sizeof(t_pointer_list_entry));

          p.address := base + (i * 8);
          p.pointsto := PPtrUintArray(fillpointerblock)[i];

          pe := pointerlist.Add(p);
          prev := pointerlist.FindPrecessor(pe);
          Next := pointerlist.FindSuccessor(pe);

          if prev = nil then
            p.previous := nil
          else
          begin
            p.previous := prev.Data;
            p_pointer_list_entry(prev.Data).Next := p;
          end;

          if Next = nil then
            p.Next := nil
          else
          begin
            p.Next := Next.Data;
            p_pointer_list_entry(Next.Data).previous := p;
          end;

        end;
      end;
    end
    else
    begin
      for i := 0 to (x div 4) - 1 do
      begin
        a := PDwordArray(fillpointerblock)[i];

        if shadow <> 0 then
        begin
          if in_range_q(a, baseaddress, baseaddress + shadowsize) then
            a := a + (shadow - baseaddress);

          PDwordArray(fillpointerblock)[i] := a;
        end;

        if (a > $10000) and ((a mod 4) = 0) and (isreadable(a)) then
        begin
          p := bma.alloc(sizeof(t_pointer_list_entry));

          p.address := base + (i * 4);
          p.pointsto := PDwordArray(fillpointerblock)[i];

          pe := pointerlist.Add(p);
          prev := pointerlist.FindPrecessor(pe);
          Next := pointerlist.FindSuccessor(pe);

          if prev = nil then
            p.previous := nil
          else
          begin
            p.previous := prev.Data;
            p_pointer_list_entry(prev.Data).Next := p;
          end;

          if Next = nil then
            p.Next := nil
          else
          begin
            p.Next := Next.Data;
            p_pointer_list_entry(Next.Data).previous := p;
          end;

        end;
      end;
    end;

  end;
end;

procedure t_scanner.map_region_if_needed(blockaddress: ptruint; size: integer);
var
  search: t_mapped_region;
  Result: TAvgLvlTreeNode;

  map, oldmap: p_mapped_region;

  prev, Next: TAvgLvlTreeNode;

  size2: integer;
begin
  search.baseaddress := blockaddress;
  Result := mapped_regions.FindNearest(@search);

  if Result <> nil then
    map := Result.Data
  else
    map := nil;

  if (map <> nil) and (not ((map.baseaddress <= blockaddress) and
    (map.baseaddress + map.size >= blockaddress))) then
  begin

    if (map.Next <> nil) and ((map.Next.baseaddress <= blockaddress) and
      (map.Next.baseaddress + map.Next.size >= blockaddress)) then
      map := map.Next
    else
    if (map.previous <> nil) and ((map.previous.baseaddress <= blockaddress) and
      (map.previous.baseaddress + map.previous.size >= blockaddress)) then
      map := map.previous
    else
      map := nil;

  end;

  if (map <> nil) then
  begin

    size2 := ((blockaddress + size) - (map.baseaddress + map.size));
    if size2 > 0 then
    begin
      Inc(blockaddress, size - size2);
      size := size2;

      if (map.Next <> nil) and (map.Next.baseaddress < blockaddress + size) then
      begin

        size2 := map.Next.baseaddress - (map.baseaddress + map.size);
      end;

      if size2 > 0 then
      begin
        fill_pointers(map.baseaddress + map.size, size2);
        map.size := map.size + size2;
        Dec(size, size2);
      end;

      if (size > 0) then
        map_region_if_needed(blockaddress, size);
    end;
  end
  else
  begin

    map := getmem(sizeof(t_mapped_region));

    map.baseaddress := blockaddress;

    Result := mapped_regions.Add(map);
    prev := mapped_regions.FindPrecessor(Result);
    Next := mapped_regions.FindSuccessor(Result);

    if prev = nil then
      map.previous := nil
    else
    begin
      map.previous := prev.Data;
      p_mapped_region(prev.Data).Next := map;
    end;

    if Next = nil then
      map.Next := nil
    else
    begin
      map.Next := Next.Data;
      p_mapped_region(Next.Data).previous := map;
    end;

    map.size := structsize;

    if (map.Next <> nil) and (map.Next.baseaddress < map.baseaddress + map.size) then
      map.size := map.Next.baseaddress - map.baseaddress;

    fill_pointers(map.baseaddress, map.size);

    if (map.Next <> nil) and (map.Next.baseaddress = map.baseaddress + map.size) then
    begin

      Result := mapped_regions.Find(map.Next);
      if Result <> nil then
      begin
        oldmap := Result.Data;
        map.Next := oldmap.Next;
        if map.Next <> nil then
          map.Next.previous := map;

        map.size := map.size + oldmap.size;

        mapped_regions.Remove(oldmap);
        FreeMemAndNil(oldmap);
      end;
    end;
  end;

end;

procedure t_scanner.flush_results;
begin
  lastwrite := GetTickCount;
  resultfile.WriteBuffer(results.Memory^, results.position);
  results.position := 0;
end;

function t_scanner.get_address_from_path(base: ptruint; column: integer;
  level: integer; const path: t_pointerpath): ptruint;
var
  x: ptruint;
  i: integer;
begin
  Result := base + path[0];

  if column = 1 then
  begin
    if (shadow <> 0) and (in_range_q(Result, baseaddress, baseaddress + shadowsize)) then
      Result := Result + (shadow - baseaddress);
  end
  else
  begin
    if (shadow2 <> 0) and (in_range_q(Result, baseaddress2, baseaddress2 + shadowsize2)) then
      Result := Result + (shadow2 - baseaddress2);
  end;

  for i := 1 to level do
  begin
    Result := getPointerValue(Result, column);
    if Result = 0 then exit;

    Result := Result + path[i];
  end;
end;

function t_scanner.compare_path(level: integer; path: t_pointerpath; stringsize: integer): boolean;
var
  i: integer;
  x: ptruint;
  address, address2: ptruint;
  e: boolean;

  Value, value2: pbytearray;
  br: ptruint;
begin
  Result := False;

  address2 := get_address_from_path(baseaddress2, 2, level, path);
  if address2 = 0 then exit;

  address := get_address_from_path(baseaddress, 1, level, path);
  if address = 0 then exit;

  if valuemap <> nil then
  begin
    Value := valuemap.GetDataPtr(address);

    if address2 = address then
      value2 := Value
    else
      value2 := valuemap.GetDataPtr(address2);
  end
  else
  begin
    Value := nil;
    value2 := nil;
  end;

  if Value = nil then
  begin
    if readprocessmemory(processhandle, pointer(address), @tempvariablebuffer[1],
      variablesize, br) then
    begin
      tempvariablebuffer[0] := 1;
      Value := tempvariablebuffer;

      if address2 = address then
        value2 := Value;
    end
    else
      tempvariablebuffer[0] := 0;

    if valuemap <> nil then
      valuemap.Add(address, tempvariablebuffer^);
  end;

  if Value = nil then exit;

  if value2 = nil then
  begin
    if readprocessmemory(processhandle, pointer(address2), @tempvariablebuffer2[1],
      variablesize, br) then
    begin
      tempvariablebuffer2[0] := 1;
      value2 := tempvariablebuffer2;
    end
    else
      tempvariablebuffer2[0] := 0;

    if valuemap <> nil then
      valuemap.Add(address2, tempvariablebuffer2^);
  end;

  if value2 = nil then exit;

  if Value[0] = 0 then exit;
  if value2[0] = 0 then exit;

  if diffkind = dk_dont_care then exit(True);

  Value := @Value[1];
  value2 := @value2[1];

  if address = address2 then
  begin
    Result := diffkind = dk_must_be_same;
    exit;
  end;

  if is_data_scan then
  begin
    Result := CompareMem(Value, value2, variablesize);

    if diffkind = dk_must_be_different then Result := not Result;
  end
  else
  begin
    Result := CompareMem(Value, value2, min(stringsize, variablesize));
    if diffkind = dk_must_be_different then Result := not Result;
  end;

end;

function t_scanner.add_string_path(level: integer; path: t_pointerpath;
  stringsize: integer; unicode: longbool): boolean;
begin
  Result := False;
  if (baseaddress2 <> 0) and (not compare_path(level, path, stringsize)) then exit;

  results.WriteBuffer(level, sizeof(level));
  results.WriteBuffer(stringsize, sizeof(stringsize));
  results.WriteBuffer(unicode, sizeof(unicode));
  results.WriteBuffer(path[0], sizeof(path[0]) * (maxlevel + 1));

  if (getTickCount - lastwrite > 5 * 60 * 1000) or (results.Position >= (15 * 1024 * 1024)) then
    flush_results;

  Inc(Count);

  Result := True;
end;

procedure t_scanner.handle_block(blockaddress: ptruint; level: integer; path: t_pointerpath);
var
  x: dword;
  i: integer;

  newaddress: ptruint;

  p: Pstringdata;

  pe: p_pointer_list_entry;
begin
  if terminated then exit;

  if shadow <> 0 then
  begin
    if in_range_q(blockaddress, baseaddress, baseaddress + shadowsize) then
      blockaddress := blockaddress + (shadow - baseaddress);
  end;

  if level > 0 then
  begin
    progress[level - 1] := path[level - 1];
    if (diffkind <> dk_dont_care) and (get_address_from_path(baseaddress2, 2, level - 1, path) = 0) then
      exit;
  end;

  if is_data_scan then
  begin
    i := 0;
    while i < structsize do
    begin
      path[level] := i;

      if (not mustbeinregion) or (InRangeX(blockaddress + i, pointerstart, pointerstop)) then
        add_string_path(level, path, -1, False);

      Inc(i, alignment);
    end;
  end
  else
  begin

    p := frm_string_map.find_nearest_string(blockaddress);

    if p <> nil then
    begin
      while (p <> nil) and (p.address < blockaddress + structsize) do
      begin
        if p.address >= blockaddress then
        begin
          path[level] := p.address - blockaddress;

          if (not mustbeinregion) or (InRangeX(p.address, pointerstart, pointerstop)) then
            add_string_path(level, path, p.stringsize, p.unicode);

        end
        else
        begin
          path[level] := 0;
          if (not mustbeinregion) or (InRangeX(blockaddress, pointerstart, pointerstop)) then
            add_string_path(level, path, p.stringsize - (blockaddress - p.address), p.unicode);

        end;
        p := p.Next;
      end;
    end;

  end;

  if level >= maxlevel then exit;

  map_region_if_needed(blockaddress, structsize);

  pe := get_first_pointer_entry(blockaddress);
  while (pe <> nil) and (pe.address < blockaddress + structsize) do
  begin
    path[level] := pe.address - blockaddress;
    handle_block(pe.pointsto, level + 1, path);
    pe := pe.Next;
  end;
end;

procedure t_scanner.Execute;
var
  pointerpath: t_pointerpath;
  i: integer;
begin
  try

    try

      setlength(pointerpath, maxlevel + 1);

      getmem(fillpointerblock, max(4096, structsize));

      results := TMemoryStream.Create;
      results.Size := 16 * 1024 * 1024;
      results.Position := 0;

      handle_block(baseaddress, 0, pointerpath);
      flush_results;

    except
      on e: Exception do
        messagebox(0, PChar(rs_spsu_exception + e.Message), 'ps', 0);
    end;

  finally

    Queue(tfrm_string_pointer_scan(owner_frm_string_pointer_scan).scan_done);
  end;
end;

constructor t_scanner.Create(is_data_scan, mustbeinregion: boolean;
  alignment: integer; pointerstart, pointerstop: ptruint; baseaddress: ptruint;
  shadow: ptruint; shadowsize: ptruint; baseaddress2: ptruint; shadow2: ptruint;
  shadowsize2: integer; diffkind: TDiffkind; vartype: t_variable_type;
  mapvalues: boolean; structsize: integer; maxlevel: integer;
  mapped_regions, pointerlist: TAvgLvlTree; bma: t_big_memory_alloc_handler;
  filename: string; owner_frm_string_pointer_scan: TCustomForm);
begin
  self.is64bittarget := processhandler.is64Bit;
  self.baseaddress := baseaddress;
  self.shadow := shadow;
  self.shadowsize := shadowsize;
  self.baseaddress2 := baseaddress2;
  self.shadow2 := shadow2;
  self.shadowsize2 := shadowsize2;
  self.diffkind := diffkind;
  self.vartype := vartype;
  self.structsize := structsize;
  self.maxlevel := maxlevel;
  self.mapped_regions := mapped_regions;
  self.pointerlist := pointerlist;
  self.bma := bma;

  self.is_data_scan := is_data_scan;
  self.alignment := alignment;
  self.pointerstart := pointerstart;
  self.pointerstop := pointerstop;
  self.mustbeinregion := mustbeinregion;

  self.owner_frm_string_pointer_scan := owner_frm_string_pointer_scan;

  begin
    case vartype of
      vtString: variablesize := 8;
      vt_byte: variablesize := 1;
      vt_word: variablesize := 2;
      vt_dword: variablesize := 4;
      vtQword: variablesize := 8;
      vt_single: variablesize := 4;
      vt_double: variablesize := 8;
      vtPointer: variablesize := processhandler.pointersize;
    end;

    if mapvalues then
      valuemap := TMap.Create(ituPtrSize, variablesize + 1);

    getmem(tempvariablebuffer, variablesize + 1);
    getmem(tempvariablebuffer2, variablesize + 1);
  end;

  resultfile := TFileStream.Create(filename, fmCreate or fmShareDenyNone);
  resultfile.Free;
  resultfile := TFileStream.Create(filename, fmOpenWrite or fmShareDenyNone);

  resultfile.Write(maxlevel, sizeof(maxlevel));

  Count := 0;
  setlength(progress, maxlevel + 1);

  inherited Create(False);
end;

destructor t_scanner.Destroy;
var
  i: integer;
begin

  if fillpointerblock <> nil then
    FreeMemAndNil(fillpointerblock);

  if resultfile <> nil then
    FreeAndNil(resultfile);

  if tempvariablebuffer <> nil then
    FreeMemAndNil(tempvariablebuffer);

  if tempvariablebuffer2 <> nil then
    FreeMemAndNil(tempvariablebuffer2);

  if valuemap <> nil then
    FreeAndNil(valuemap);
end;

function tfrm_string_pointer_scan.get_string_from_pointer(address: ptruint;
  offsets: TDwordArray; level, bytesize: integer; unicode: boolean; var a: ptruint): string;
var
  i: integer;
  x: ptruint;

  b: pchar;
  wb: pwidechar absolute b;
begin
  Result := '';
  a := address + offsets[0];
  for i := 1 to level do
  begin
    if readprocessmemory(processhandle, pointer(a), @a, processhandler.pointersize, x) then
    begin
      a := a + offsets[i];
    end
    else
    begin
      Result := '???';
      exit;
    end;
  end;

  getmem(b, bytesize + 2);
  if ReadProcessMemory(processhandle, pointer(a), b, bytesize, x) then
  begin
    b[bytesize] := #0;
    b[bytesize + 1] := #0;

    if unicode then
      Result := wb
    else
      Result := b;

  end;
  FreeMemAndNil(b);

end;

procedure tfrm_string_pointer_scan.list_view1_custom_draw_item(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
begin
  defaultdraw := True;

  if item.Data <> nil then
    Sender.Canvas.Font.Color := clblue;
end;

procedure tfrm_string_pointer_scan.list_view1_data(Sender: TObject; Item: TListItem);
var
  i: integer;
  s, s2: string;
  a: ptruint;

  a2: ptruint;

  p: p_pointer_record;
begin
  if pointerfilereader <> nil then
  begin
    item.Data := nil;

    a := address;

    s := pointerfilereader.get_string_and_address(item.index, a, p, shadow, shadowsize);

    if (shadow <> 0) and (in_range_q(a, address, address + shadowsize)) then
      a := a + (shadow - address);

    if p <> nil then
    begin
      item.Caption := inttohex(p.offset[0], 1);

      if length(p.offset) < p.level then
      begin
        item.subitems.add('bug');

      end
      else
      begin
        for i := 1 to p.level do
          item.SubItems.add(inttohex(p.offset[i], 1));

        for i := p.level + 1 to pointerfilereader.level_width do
          item.SubItems.Add('');
      end;
    end;

    if a > 0 then
      item.SubItems.Add(inttohex(a, 8) + ' : ' + s)
    else
      item.subitems.add('??? : ???');

    if has_address2 then
    begin
      a := address2;
      s2 := pointerfilereader.get_string_and_address(item.index, a, p, shadow2, shadowsize2);
      if a > 0 then
        item.SubItems.Add(inttohex(a, 8) + ' : ' + s2)
      else
        item.subitems.add('??? : ???');

      if s <> s2 then
        item.Data := pointer(1);
    end;
  end;
end;

procedure tfrm_string_pointer_scan.ListView1DblClick(Sender: TObject);
begin
  if listview1.Selected <> nil then
    memory_browser.hexview.address :=
      pointerfilereader.get_address_from_pointer_record(pointerfilereader.get_pointer_rec(
      listview1.Selected.Index), address, shadow, shadowsize2);
end;

procedure tfrm_string_pointer_scan.mi_find_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_string_pointer_scan.open_pointerfile(filename: string);
var
  lc: TListColumn;
  i: integer;
begin
  cleanup;

  pointerfilereader := t_pointerfile_reader.Create(filename);
  combo_type.OnChange(combo_type);

  for i := 0 to pointerfilereader.level_width do
  begin
    lc := listview1.Columns.Add;
    lc.MinWidth := 2;
    lc.Width := 70;
    lc.Caption := rs_spsu_offset + IntToStr(i);
  end;

  lc := listview1.Columns.Add;
  lc.MinWidth := 2;
  lc.Width := 120;
  lc.Caption := rs_spsu_address;

  lc := listview1.Columns.Add;
  lc.MinWidth := 2;
  lc.Width := 120;
  lc.Caption := rs_spsu_address2;

  lbl_extra.Enabled := True;
  edt_extra.Enabled := True;

  edt_extra_change(edt_extra);

  listview1.items.Count := dword(min(dword(1000000), dword(pointerfilereader.Count)));

  btn_scan.Caption := rs_spsu_rescan;
  btn_scan.tag := 1;
end;

procedure tfrm_string_pointer_scan.scan_done;
begin
  scanning := False;

  if scanner <> nil then
    lbl_info.Caption := rs_spsu_found + IntToStr(scanner.Count);

  if rescanner <> nil then
    lbl_info.Caption := rs_spsu_found + IntToStr(rescanner.Count);

  cleanup;

  open_pointerfile(SaveDialog1.FileName);

  btn_scan.Caption := rs_spsu_rescan;
  btn_scan.tag := 1;
  btn_scan.Left := panel1.clientwidth - btn_scan.Width - btn_new_scan.left;

  btn_new_scan.Visible := True;
  btn_new_scan.Enabled := True;

  if not rb_diff_dont_care.Checked then
    combo_type.ItemIndex := combo_compare_type.ItemIndex;

  if pointerfilereader <> nil then
    ShowMessage(rs_spsu_scan_done_found + IntToStr(pointerfilereader.Count))
  else
    raise Exception.Create(rs_spsu_errorduring_scan_no_scanresults);

  enable_gui;
end;

function tfrm_string_pointer_scan.map_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
begin
  Result := CompareValue(p_mapped_region(Data1).baseaddress, p_mapped_region(Data2).baseaddress);
end;

function tfrm_string_pointer_scan.pointer_compare(Tree: TAvgLvlTree;
  Data1, Data2: Pointer): integer;
begin
  Result := CompareValue(p_pointer_list_entry(Data1).address, p_pointer_list_entry(Data2).address);
end;

procedure tfrm_string_pointer_scan.cleanup;
var
  r: TAvgLvlTreeNode;
  p, m: p_mapped_region;
begin
  statusupdater.Enabled := False;
  progressbar1.Visible := False;
  progressbar1.Position := 0;

  if rescanner <> nil then
  begin
    rescanner.terminate;
    rescanner.waitfor;
    FreeAndNil(rescanner);
  end;

  if scanner <> nil then
  begin
    scanner.terminate;
    scanner.WaitFor;
    FreeAndNil(scanner);
  end;

  listview1.items.Count := 0;
  while listview1.ColumnCount > 0 do
    listview1.Columns.Delete(0);

  if bma <> nil then
    FreeAndNil(bma);

  if pointerlist <> nil then
    FreeAndNil(pointerlist);

  if pointerlist <> nil then
    FreeAndNil(pointerlist);

  if mapped_regions <> nil then
  begin
    r := mapped_regions.FindLowest;
    if r <> nil then
    begin
      m := p_mapped_region(r.Data);
      while m <> nil do
      begin
        p := m;
        m := m.Next;
        FreeMemAndNil(p);
      end;
    end;
    FreeAndNil(mapped_regions);
  end;

  if pointerfilereader <> nil then
    FreeAndNil(pointerfilereader);

end;

procedure tfrm_string_pointer_scan.btn_scan_click(Sender: TObject);
var
  baseaddress: ptruint;
  baseaddress2: ptruint;
  structsize: integer;
  maxlevel: integer;
  alignsize: integer;
  pointerstart: ptruint;
  pointerstop: ptruint;

  diffkind: TDiffkind;
  vartype: t_variable_type;

  shadow, shadow2: ptruint;
  shadowsize, shadowsize2: ptruint;

  oldpointerfile: string;
begin

  vartype := vtPointer;
  if (scanner = nil) and (rescanner = nil) and (not scanning) then
  begin
    baseaddress := symhandler.get_address_from_name(edt_base.Text);
    baseaddress2 := 0;

    shadow := 0;
    shadowsize := 0;
    shadow2 := 0;
    shadowsize2 := 0;

    pointerstart := 0;
    pointerstop := 0;
    alignsize := 4;

    if cb_has_shadow.Checked then
    begin
      shadow := symhandler.get_address_from_name(edt_shadow_address.Text);
      shadowsize := StrToInt(edt_shadow_size.Text);
    end;

    if ((shadow <> 0) and (not isreadable(shadow))) or ((shadow = 0) and
      (not isreadable(baseaddress))) then
      raise Exception.Create(rs_this_address_is_not_accessible);

    structsize := StrToInt(edt_structsize.Text);
    maxlevel := StrToInt(edt_max_level.Text);

    if edt_extra.Text = '' then
      rb_diff_dont_care.Checked := True
    else
    begin
      baseaddress2 := symhandler.get_address_from_name(edt_extra.Text);
      if cb_has_shadow2.Checked then
      begin
        shadow2 := symhandler.get_address_from_name(edt_shadow_address2.Text);
        shadowsize2 := StrToInt(edt_shadow_size2.Text);
      end;
    end;

    if rb_datascan.Checked then
    begin
      alignsize := StrToInt(edt_alignsize.Text);

      if cb_pointer_in_range.Checked then
      begin
        pointerstart := symhandler.get_address_from_name(edt_pointer_start.Text);
        pointerstop := symhandler.get_address_from_name(edt_pointer_stop.Text);
      end;
    end;

    if savedialog1.Execute then
    begin
      if pointerfilereader <> nil then
        oldpointerfile := pointerfilereader.filename
      else
        oldpointerfile := '';

      cleanup;

      disable_gui;

      if rb_must_be_same.Checked then
        diffkind := dk_must_be_same
      else
      if rb_must_be_different.Checked then
        diffkind := dk_must_be_different
      else
        diffkind := dk_dont_care;

      if diffkind = dk_dont_care then
        vartype := vt_byte
      else
        case combo_compare_type.ItemIndex of
          0: vartype := vtString;
          1: vartype := vt_byte;
          2: vartype := vt_word;
          3: vartype := vt_dword;
          4: vartype := vtQword;
          5: vartype := vt_single;
          6: vartype := vt_double;
          7: vartype := vtPointer;
        end;

      if rb_stringscan.Checked then
        vartype := vtString;

      btn_scan.Caption := rs_stop;
      btn_scan.Enabled := True;
      progressbar1.Visible := True;
      statusupdater.Enabled := True;
      scanning := True;

      try
        if btn_scan.tag = 0 then
        begin

          mapped_regions := TAvgLvlTree.CreateObjectCompare(map_compare);
          pointerlist := TAvgLvlTree.CreateObjectCompare(pointer_compare);

          bma := t_big_memory_alloc_handler.Create;

          if rb_stringscan.Checked then
          begin
            vartype := vtString;

            if (frm_string_map <> nil) and (not cb_reuse_stringmap.Checked) then
              FreeAndNil(frm_string_map);

            if frm_string_map = nil then
            begin
              frm_string_map := tfrm_string_map.Create(application);

              frm_string_map.cb_reg_exp.Checked := cb_reg_exp.Checked;
              frm_string_map.cb_case_sensitive.Checked := cb_case_sensitive.Checked;
              frm_string_map.cb_must_be_start.Checked := cb_must_be_start.Checked;
              frm_string_map.edt_reg_exp.Text := edt_reg_exp.Text;

              frm_string_map.btn_scan.click;
              lbl_info.Caption := rs_generating_stringmap;
              lbl_info.Repaint;
            end;

            while not frm_string_map.scanner.Finished do
            begin
              if scanning then
                application.ProcessMessages
              else
              begin
                cleanup;
                lbl_info.Caption := '';
                progressbar1.Visible := False;
                btn_scan.Caption := rs_scan;
                enable_gui;
                exit;
              end;
            end;
          end;
          lbl_info.Caption := rs_generated_scanning;

          scanner := t_scanner.Create(rb_datascan.Checked, cb_pointer_in_range.Checked,
            alignsize, pointerstart, pointerstop, baseAddress, shadow, shadowsize,
            baseaddress2, shadow2, shadowsize2, diffkind, vartype, cb_map_pointer_values.Checked,
            structsize, maxlevel, mapped_regions, pointerlist, bma, savedialog1.filename, self);

        end
        else
        begin

          listview1.items.Count := 0;
          rescanner := trescan.Create(False, address, address2, cb_pointer_in_range.Checked,
            pointerstart, pointerstop, rb_stringscan.Checked, cb_case_sensitive.Checked,
            cb_must_be_start.Checked, edt_reg_exp.Text, diffkind, vartype, oldpointerfile,
            savedialog1.filename, self);
        end;
      except
        scanning := False;
        raise;
      end;
    end;

  end
  else
  begin
    scanning := False;
    btn_scan.Enabled := False;
    btn_scan.Caption := rs_terminating;

    if scanner <> nil then
      scanner.terminate;

    if rescanner <> nil then
      rescanner.terminate;
  end;

end;

procedure tfrm_string_pointer_scan.cb_has_shadow_change(Sender: TObject);
begin

  edt_shadow_address.Visible := cb_has_shadow.Checked or cb_has_shadow2.Checked;
  edt_shadow_address2.Visible := edt_shadow_address.Visible;
  lblSize.Visible := edt_shadow_address.Visible;
  lblSize2.Visible := edt_shadow_address.Visible;
  edt_shadow_size.Visible := edt_shadow_address.Visible;
  edt_shadow_size2.Visible := edt_shadow_address.Visible;
  edt_base_change(edt_base);

  shadow := 0;
end;

procedure tfrm_string_pointer_scan.cb_reg_exp_change(Sender: TObject);
begin
  cb_case_sensitive.Enabled := rb_stringscan.Checked and cb_reg_exp.Enabled and cb_reg_exp.Checked;
  cb_must_be_start.Enabled := cb_case_sensitive.Enabled;
  edt_reg_exp.Enabled := cb_case_sensitive.Enabled;
  lbl_string.Enabled := cb_case_sensitive.Enabled;
end;

procedure tfrm_string_pointer_scan.cb_pointer_in_range_change(Sender: TObject);
begin
  edt_pointer_start.Enabled := cb_pointer_in_range.Checked;
  edt_pointer_stop.Enabled := cb_pointer_in_range.Checked;
  lbl_and.Enabled := cb_pointer_in_range.Checked;
end;

procedure tfrm_string_pointer_scan.cb_reuse_stringmap_change(Sender: TObject);
begin

end;

procedure tfrm_string_pointer_scan.combo_type_change(Sender: TObject);
begin
  if pointerfilereader <> nil then
  begin
    case combo_type.ItemIndex of
      0: pointerfilereader.vartype := vtString;
      1: pointerfilereader.vartype := vt_byte;
      2: pointerfilereader.vartype := vt_word;
      3: pointerfilereader.vartype := vt_dword;
      4: pointerfilereader.vartype := vtQword;
      5: pointerfilereader.vartype := vt_single;
      6: pointerfilereader.vartype := vt_double;
      7: pointerfilereader.vartype := vtPointer;
    end;

    listview1.Refresh;

  end;
end;

procedure tfrm_string_pointer_scan.edt_base_change(Sender: TObject);
var
  err: boolean;
begin
  try
    address := symhandler.get_address_from_name(edt_base.Text);
    shadow := symhandler.get_address_from_name(edt_shadow_address.Text, False, err);
    if err then
      shadow := 0;

    try
      shadowsize := StrToInt(edt_shadow_size.Text);
    except
    end;

    address2 := symhandler.get_address_from_name(edt_base.Text, False, err);
    if err then
      address2 := 0;

    shadow2 := symhandler.get_address_from_name(edt_shadow_address2.Text, False, err);
    if err then
      shadow2 := 0;

    try
      shadowsize2 := StrToInt(edt_shadow_size.Text);
    except
    end;

    listview1.Refresh;
  except
  end;
end;

procedure tfrm_string_pointer_scan.edt_extra_change(Sender: TObject);
begin
  has_address2 := edt_extra.Text <> '';

  rb_must_be_different.Enabled := has_address2;
  rb_must_be_same.Enabled := has_address2;
  rb_diff_dont_care.Enabled := has_address2;

  try
    address2 := symhandler.get_address_from_name(edt_extra.Text);
    listview1.Refresh;
  except
  end;

  rb_diff_dont_care_change(nil);
end;

procedure tfrm_string_pointer_scan.find_dialog1_find(Sender: TObject);
var
  i, start: integer;
  s: string;
  FindText: string;
  cs: boolean;
begin
  FindText := find_dialog1.FindText;
  if FindText = '' then exit;

  mi_find_next.Enabled := True;

  cs := frMatchCase in find_dialog1.Options;
  if not cs then findtext := uppercase(findtext);

  for i := listview1.ItemIndex + 1 to listview1.Items.Count - 1 do
  begin
    s := listview1.items[i].SubItems.Text;
    if not cs then s := uppercase(s);

    if pos(FindText, s) > 0 then
    begin
      listview1.ItemIndex := i;
      listview1.Items[i].MakeVisible(False);
      exit;
    end;
  end;

  beep;
end;

procedure tfrm_string_pointer_scan.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  scanning := False;
  cleanup;
end;

procedure tfrm_string_pointer_scan.FormCreate(Sender: TObject);
begin
  loaded_form_position := load_form_position(self);
end;

procedure tfrm_string_pointer_scan.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_string_pointer_scan.FormShow(Sender: TObject);
begin

  cb_has_shadow_change(nil);

  adjust_edit_box_size(edt_pointer_start, canvas.GetTextWidth('  XXXXXXXXXXXXXXXX  '));
  adjust_edit_box_size(edt_pointer_stop, canvas.GetTextWidth('  XXXXXXXXXXXXXXXX  '));

  adjust_edit_box_size(edt_base, canvas.GetTextWidth('XXXXXXXXXXXXXXXX'));
  adjust_edit_box_size(edt_extra, canvas.GetTextWidth('XXXXXXXXXXXXXXXX'));
  adjust_edit_box_size(edt_shadow_address, canvas.GetTextWidth('XXXXXXXXXXXXXXXX'));
  adjust_edit_box_size(edt_shadow_address2, canvas.GetTextWidth('XXXXXXXXXXXXXXXX'));

  adjust_edit_box_size(edt_shadow_size, canvas.GetTextWidth('999999'));
  adjust_edit_box_size(edt_shadow_size2, canvas.GetTextWidth('999999'));

  adjust_edit_box_size(edt_max_level, canvas.GetTextWidth(' 999 '));
  adjust_edit_box_size(edt_structsize, canvas.GetTextWidth(' 999999 '));

  adjust_combobox_size(combo_type, canvas);

  if not loaded_form_position then
  begin
    autosize := False;
    clientheight := panel9.top + panel9.Height + lbl_info.Height + progressbar1.Height;
    clientwidth := panel1.Width + panel6.Width * 2 + 16 + max(lblvds.Width, combo_type.Width);
  end;
end;

procedure tfrm_string_pointer_scan.mi_new_scan_click(Sender: TObject);
begin
  if MessageDlg(rs_are_you_sure_yo, mtConfirmation, mbYesNo, 0) = mrYes then
  begin
    cleanup;
    btn_scan.tag := 0;
    btn_scan.Caption := rs_scan;

    btn_scan.Left := (panel1.ClientWidth div 2) - (btn_scan.Width div 2);

    enable_gui;

    edt_max_level.Enabled := True;
    edt_structsize.Enabled := True;
    lbl_max_level.Enabled := True;
    lbl_structsize.Enabled := True;

    lbl_base_region.Enabled := True;
    lbl_extra.Enabled := True;
    edt_base.Enabled := True;
    edt_extra.Enabled := True;

    cb_has_shadow.Enabled := True;
    cb_has_shadow2.Enabled := True;

    edt_shadow_address.Enabled := True;
    edt_shadow_address2.Enabled := True;

    edt_shadow_size.Enabled := True;
    edt_shadow_size2.Enabled := True;

    lblSize.Enabled := True;
    lblSize2.Enabled := True;

    btn_new_scan.Visible := False;
  end;
end;

procedure tfrm_string_pointer_scan.mi_open_click(Sender: TObject);
begin
  if (scanner = nil) and (rescanner = nil) and OpenDialog1.Execute then
  begin
    open_pointerfile(opendialog1.filename);
    enable_gui;
  end;

end;

procedure tfrm_string_pointer_scan.menu_item7_click(Sender: TObject);
begin
  with tfrm_string_pointer_scan.Create(Application) do Show;
end;

procedure tfrm_string_pointer_scan.mi_clear_cache_click(Sender: TObject);
begin
  if pointerfilereader <> nil then
    pointerfilereader.clear_pointer_cache;

  listview1.Refresh;
end;

procedure tfrm_string_pointer_scan.menu_item6_click(Sender: TObject);
begin

end;

procedure tfrm_string_pointer_scan.panel3_click(Sender: TObject);
begin

end;

procedure tfrm_string_pointer_scan.rb_datascan_change(Sender: TObject);
begin
  cb_reg_exp.Enabled := rb_stringscan.Enabled and rb_stringscan.Checked;
  cb_case_sensitive.Enabled := cb_reg_exp.Enabled and rb_stringscan.Checked and cb_reg_exp.Checked;
  cb_must_be_start.Enabled := cb_case_sensitive.Enabled;
  lbl_string.Enabled := cb_case_sensitive.Enabled;
  edt_reg_exp.Enabled := cb_case_sensitive.Enabled;
  cb_reuse_stringmap.Enabled := cb_case_sensitive.Enabled;

  lbl_align.Enabled := rb_datascan.Enabled and rb_datascan.Checked;
  edt_alignsize.Enabled := lbl_align.Enabled;
  edt_pointer_start.Enabled := cb_pointer_in_range.Enabled and cb_pointer_in_range.Checked;
  lbl_and.Enabled := edt_pointer_start.Enabled;
  edt_pointer_stop.Enabled := edt_pointer_start.Enabled;
end;

procedure tfrm_string_pointer_scan.rb_diff_dont_care_change(Sender: TObject);
begin
  lbl_compare.Enabled := rb_diff_dont_care.Enabled and (not rb_diff_dont_care.Checked);
  combo_compare_type.Enabled := lbl_compare.Enabled;
  cb_map_pointer_values.Enabled := combo_compare_type.Enabled;
end;

procedure tfrm_string_pointer_scan.statusupdater_timer(Sender: TObject);
var
  scannerprogress: double;
  scanner_total: double;
  i: integer;
  x: integer;
begin

  if (rescanner <> nil) and (pointerfilereader <> nil) then
    progressbar1.position := trunc((rescanner.currentPosition / pointerfilereader.Count) * 1000);

  if scanner <> nil then
  begin
    lbl_info.Caption := Format(rs_scanning_foun, [IntToStr(scanner.Count)]);

    scanner_total := power(scanner.structsize, scanner.maxlevel + 1);

    scannerprogress := 0;
    for i := 0 to scanner.maxlevel - 1 do
    begin
      x := scanner.progress[i];
      scannerprogress := scannerprogress + x * power(scanner.structsize, (scanner.maxlevel + 1) - i - 1);
    end;

    progressbar1.position := trunc((scannerprogress / scanner_total) * 1000);

  end
  else
  if rescanner <> nil then
    lbl_info.Caption := Format(rs_scanning_foun, [IntToStr(rescanner.Count)]);

end;

procedure tfrm_string_pointer_scan.set_gui_state_enabled(state: boolean);
begin
  lbl_base_region.Enabled := state;
  lbl_extra.Enabled := state;

  cb_pointer_in_range.Enabled := state;
  cb_pointer_in_range.OnChange(cb_pointer_in_range);

  lbl_base_region.Enabled := state;
  lbl_extra.Enabled := state;
  lblvds.Enabled := state;

  edt_base.Enabled := state;
  edt_extra.Enabled := state;
  edt_extra.OnChange(edt_extra);

  rb_datascan.Enabled := state;
  rb_stringscan.Enabled := state;

  cb_reg_exp_change(rb_stringscan);
  combo_type.Enabled := state;

  rb_datascan_change(nil);

  cb_has_shadow.Enabled := state;
  cb_has_shadow2.Enabled := state;

  edt_shadow_address.Enabled := state;
  edt_shadow_address2.Enabled := state;

  edt_shadow_size.Enabled := state;
  edt_shadow_size2.Enabled := state;

  lblSize.Enabled := state;
  lblSize2.Enabled := state;

  btn_scan.Enabled := state;
end;

procedure tfrm_string_pointer_scan.disable_gui;
begin
  set_gui_state_enabled(False);
end;

procedure tfrm_string_pointer_scan.enable_gui;
begin
  set_gui_state_enabled(True);
end;

initialization
  {$I frmStringPointerScanUnit.lrs}

end.
