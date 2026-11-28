unit frmstructurecompareunit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$else}
  Windows,
  {$endif}
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, ComCtrls,
  cefuncproc, newkernelhandler, frmStringMapUnit, MemFuncs, AvgLvlTree, Menus,
  bigmemallochandler, Math, maps, oldRegExpr, symbolhandler, commonTypeDefs,
  pagemap, syncobjs2, syncobjs, Clipbrd, betterControls;

const
  compareversion = 1;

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
    offset: TDwordArray;
  end;
  p_pointer_record = ^t_pointer_record;

  t_pointerfile_reader = class
  private
    files: array of record
      f: Tfilestream;
      startindex: qword;
      lastindex: qword;
      end;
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
    fhexadecimal: boolean;

    function get_byte_from_address(address: ptruint; var error: boolean): byte;
    function get_word_from_address(address: ptruint; var error: boolean): word;
    function get_d_word_from_address(address: ptruint; var error: boolean): dword;
    function get_q_word_from_address(address: ptruint; var error: boolean): qword;
    function get_single_from_address(address: ptruint; var error: boolean): single;
    function get_double_from_address(address: ptruint; var error: boolean): double;
    function get_pointer_from_address(address: ptruint; var error: boolean): ptruint;

    procedure writeRecord(filestream: TfileStream; precord: p_pointer_record);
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

    procedure sort(offsetnr: integer);

    procedure CloseFile;
    procedure LoadFile(filename: string);
    constructor Create(filename: string);
    destructor Destroy; override;

    property level_width: integer read pointerfile_levelwidth;
    property Count: qword read fcount;
    property filename: string read ffilename;
    property hexadecimal: boolean read fhexadecimal write fhexadecimal;
  end;

  TAddressWithShadow = record
    address: ptruint;
    shadow: ptruint;
    shadowsize: ptruint;
  end;

  t_address_with_shadow_list = array of TAddressWithShadow;

  t_structure_compare_work_item = record
    currentLevel: integer;
    path: t_pointerpath;
    looking_for_list: array of ptruint;
    not_looking_for_list: array of ptruint;
  end;

  tfrm_structure_compare = class;

  t_struct_compare_rescan = class(tthread)
  private
    lf_list: t_address_with_shadow_list;
    nlf_list: t_address_with_shadow_list;

    outputfile: tfilestream;
    pointerfilereader: t_pointerfile_reader;

    outputfilename: string;
    oldpointerfilename: string;

    results: TMemorystream;
    fcount: qword;
    fCurrentPosition: qword;
    f_max_position: qword;
    sameonly: boolean;

    lastwrite: qword;

    owner_frm_structure_compare: tfrm_structure_compare;
    comparesize: integer;

    procedure addPointer(p: p_pointer_record);
    procedure flush_results;
  public
    progressbar: TProgressBar;
    errorstring: string;

    procedure Execute; override;
    constructor Create(comparesize: integer; sameonly: boolean;
      const LFL: t_address_with_shadow_list; const NLFL: t_address_with_shadow_list;
      oldpointerfilename: string; outputfilename: string;
      owner_frm_structure_compare: tfrm_structure_compare);
    destructor Destroy; override;
    property Count: qword read fcount;
    property currentPosition: qword read fCurrentPosition;
    property maxPosition: qword read f_max_position;
  end;

  t_struct_compare_controller = class;

  t_struct_compare_scanner = class(TThread)
  private
    owner: t_struct_compare_controller;
    is64bittarget: boolean;
    maxlevel: integer;
    structsize: integer;
    alignment: integer;
    looking_for_shadow_list: array of TAddressWithShadow;
    not_looking_for_shadow_list: array of TAddressWithShadow;

    memoryblock_lf: array of PByteArray;
    memoryblock_nlf: array of PByteArray;
    blocksize: integer;

    newwi: t_structure_compare_work_item;

    readmemorycache: array of record
      pageindex: ptruint;
      Data: pointer;
      lasttimeaccess: qword;
      end;

    filename: string;
    lastwrite: qword;
    results: TMemorystream;
    resultfile: TFileStream;

    sameonly: boolean;

    procedure flush_results;
    procedure writeResult(path: t_pointerpath; level: integer);
    function readMemory(address: ptruint; destination: pointer; size: integer): boolean;

    function get_work_item(var wi: t_structure_compare_work_item): boolean;
    procedure add_new_work_item_to_queue;
    procedure handle_work_item(wi: t_structure_compare_work_item);
  public
    foundcount: integer;

    idle: boolean;
    procedure Execute; override;
    destructor Destroy; override;
  end;

  t_struct_compare_controller = class(tthread)
  private
    lf_list: t_address_with_shadow_list;
    nlf_list: t_address_with_shadow_list;

    structsize: ptruint;
    maxlevel: integer;

    foundcount: integer;

    sameonly: boolean;

    results: TMemorystream;
    resultfile: tfilestream;
    lastwrite: dword;

    alignment: integer;

    mustbeinregion: boolean;
    pointerstart: ptruint;
    pointerstop: ptruint;
    owner: tfrm_structure_compare;

    is64bittarget: boolean;
  public
    workqueue: array [0..63] of t_structure_compare_work_item;
    workqueue_cs: TCriticalSection;
    workqueue_semaphore: TSemaphore;
    workqueuepos: integer;

    workers: array of t_struct_compare_scanner;

    memory_map: t_page_map;
    memorymap_cs: TCriticalSection;
    filename: string;

    configfile: tfilestream;
    errorstring: string;

    procedure Execute; override;
    constructor Create(alignment: integer; sameonly: boolean;
      const LFL: t_address_with_shadow_list; const NLFL: t_address_with_shadow_list;
      structsize: integer; maxlevel: integer; filename: string; owner: tfrm_structure_compare);
    destructor Destroy; override;
  end;

  tfrm_structure_compare = class(TForm)
    btn_add_address_lf: TButton;
    btn_add_address_nlf: TButton;
    btn_new_scan: TButton;
    btn_scan: TButton;
    cb_hexadecimal: TCheckBox;
    cb_same_only: TCheckBox;
    combo_type: TComboBox;
    edt_alignsize: TEdit;
    edt_max_level: TEdit;
    edt_structsize: TEdit;
    find_dialog1: TFindDialog;
    gb_lf: TGroupBox;
    gb_nlf: TGroupBox;
    sc_image_list: TImageList;
    lbl_align: TLabel;
    lbl_info: TLabel;
    lbl_max_level: TLabel;
    lbl_structsize: TLabel;
    lblvds: TLabel;
    lv_results: TListView;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    mi_max_addresses: TMenuItem;
    mi_delete_address: TMenuItem;
    mi_shadow: TMenuItem;
    miCut: TMenuItem;
    miCopy: TMenuItem;
    miPaste: TMenuItem;
    MenuItem9: TMenuItem;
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
    Panel9: TPanel;
    pnl_nlf: TPanel;
    pnl_lf: TPanel;
    Panel7: TPanel;
    pm_pointerfile: TPopupMenu;
    pm_address_popup: TPopupMenu;
    SaveDialog1: TSaveDialog;
    sb_lf: TScrollBox;
    sb_nlf: TScrollBox;
    Splitter1: TSplitter;
    statusupdater: TTimer;
    t_refresher: TTimer;
    procedure btn_add_address_click(Sender: TObject);
    procedure btn_scan_click(Sender: TObject);
    procedure cb_hexadecimal_change(Sender: TObject);
    procedure combo_type_change(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure gb_nlf_click(Sender: TObject);
    procedure lv_results_column_click(Sender: TObject; Column: TListColumn);
    procedure lv_results_custom_draw_sub_item(Sender: TCustomListView;
      Item: TListItem; SubItem: integer; State: TCustomDrawState; var DefaultDraw: boolean);
    procedure lv_results_data(Sender: TObject; Item: TListItem);
    procedure lv_results_dbl_click(Sender: TObject);
    procedure mi_copy_click(Sender: TObject);
    procedure mi_cut_click(Sender: TObject);
    procedure mi_delete_address_click(Sender: TObject);
    procedure mi_find_click(Sender: TObject);
    procedure mi_max_addresses_click(Sender: TObject);
    procedure mi_new_scan_click(Sender: TObject);
    procedure mi_open_click(Sender: TObject);
    procedure menu_item7_click(Sender: TObject);
    procedure mi_clear_cache_click(Sender: TObject);
    procedure miPasteClick(Sender: TObject);
    procedure mi_shadow_click(Sender: TObject);
    procedure pm_address_popup_popup(Sender: TObject);
    procedure statusupdater_timer(Sender: TObject);
    procedure t_refresher_timer(Sender: TObject);
  private
    scanner: t_struct_compare_controller;
    rescanner: t_struct_compare_rescan;
    pointerfilereader: t_pointerfile_reader;

    btncancel: TButton;
    maxaddresses: integer;

    function map_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
    function pointer_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
    procedure cleanup;
    procedure open_pointerfile(filename: string);
    procedure scan_done;
    procedure rescanDone;
    procedure scanError;

    function get_string_from_pointer(address: ptruint; offsets: TDwordArray;
      level, bytesize: integer; unicode: boolean; var a: ptruint): string;
    procedure set_gui_state_enabled(state: boolean);
    procedure reloadlistviewcolumns;
    procedure address_edit_change(Sender: TObject);
    procedure btn_cancel_click(Sender: TObject);
  public

    edt_lf: TList;
    edt_nlf: TList;

    donotfreeonclose: boolean;
    procedure disable_gui;
    procedure enable_gui;
    procedure addAddress(address: ptruint; shadow: qword; shadowsize: integer; group: integer);
  end;

var
  frm_structure_compare: tfrm_structure_compare;

implementation

uses frmStructPointerRescanUnit, MemoryBrowserFormUnit, ProcessHandlerUnit,
  Parsers, addressedit, PointerscanresultReader, DPIHelper, ceregistry;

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
  rs_invalid_group = 'Group %d address %s (%s) is not valid';
  rs_too_small_align = 'Alignsize must be greater than 0';
  rs_sps_invalidstruct = 'Invalid structure pointerfile';
  rs_sps_need_new_ce = 'You''ll need a newer CE version to open this file';
  rs_sps_no_error = 'No error';
  rs_sps_unlock = 'Unlock (%.8x-%.8x)';
  rs_sps_lock = 'Lock';
  rs_structure_compare = 'Structure Compare';
  rs_max_addresses_shown = 'Max addresses shown :';
  rs_max_reached = '...<max reached>...';
  rs_same_address = 'This will result in 0 results as address %s appears multiple times';

type
  t_shadow = class
    address: ptruint;
    size: ptruint;
    donotfree: boolean;
  end;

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
  i: integer;

  relativeindex: qword;
  found: boolean;

  pos: int64;
begin
  if index > fcount then exit(nil);

  Result := nil;

  if (buffersize = 0) or (not in_range_q(index, bufferindex, bufferindex + buffersize - 1)) then
  begin

    found := False;
    for i := 0 to length(files) - 1 do
      if in_range_q(index, files[i].startindex, files[i].lastindex) then
      begin
        relativeindex := index - files[i].startindex;

        blocksize := files[i].lastindex - files[i].startindex + 1 - relativeindex;
        blocksize := min(blocksize, 4096);

        pos := relativeindex * entrysize;
        files[i].f.position := pos;
        if files[i].f.Read(pointerrecords^, entrysize * blocksize) = entrysize * blocksize then
        begin
          bufferindex := index;
          buffersize := blocksize;
        end else
          exit(nil);

        found := True;
        break;
      end;

    if not found then exit(nil);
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
  if p = nil then exit;

  address := baseaddress + p.offset[0];

  if (shadow <> 0) and in_range_q(address, baseaddress, baseaddress + shadowsize) then
    address := address + (shadow - baseaddress);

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
  e := False;
  Result := '';
  address := get_address_from_pointer_record(p, address, shadow, shadowsize);

  case vartype of
    vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double, vtPointer:
    begin
      e := False;
      case vartype of
        vt_byte: if fhexadecimal then Result := inttohex(get_byte_from_address(address, e), 2)
          else
            Result := IntToStr(get_byte_from_address(address, e));
        vt_word: if fhexadecimal then Result := inttohex(get_word_from_address(address, e), 4)
          else
            Result := IntToStr(get_word_from_address(address, e));
        vt_dword: if fhexadecimal then Result := inttohex(get_d_word_from_address(address, e), 8)
          else
            Result := IntToStr(get_d_word_from_address(address, e));
        vtQword: if fhexadecimal then Result := inttohex(get_q_word_from_address(address, e), 16)
          else
            Result := IntToStr(get_q_word_from_address(address, e));
        vt_single: Result := format('%.3f', [get_single_from_address(address, e)]);
        vt_double: Result := format('%.3f', [get_double_from_address(address, e)]);
        vtPointer: Result := IntToHex(get_pointer_from_address(address, e),
            processhandler.pointersize * 2);
      end;
    end;

    vtString:
    begin

      i := 16;
      if readprocessmemory(processhandle, pointer(address), stringbuf, i, x) then
      begin
        stringbuf[i] := #0;
        stringbuf[i + 1] := #0;

        Result := stringbuf;
      end;
    end;

    vtUnicodeString:
    begin

      i := 16;
      if readprocessmemory(processhandle, pointer(address), stringbuf, i, x) then
      begin
        stringbuf[i] := #0;
        stringbuf[i + 1] := #0;

        Result := widestringbuf;
      end;
    end
    else
      Result := rs_spsu_not_yet_implemented;

  end;

  if e then
    Result := '???';
end;

function t_pointerfile_reader.get_string_and_address(index: qword; var address: ptruint;
  out p: p_pointer_record; shadow: ptruint; shadowsize: integer): string;
begin
  Result := '';
  address := 0;
  p := get_pointer_rec(index);
  if p <> nil then
  begin
    Result := get_string_from_pointer_record(p, address, shadow, shadowsize);
    address := get_address_from_pointer_record(p, address, shadow, shadowsize);
  end;
end;

procedure t_pointerfile_reader.writeRecord(filestream: TfileStream; precord: p_pointer_record);
begin
  filestream.WriteBuffer(precord^, entrysize);
end;

procedure t_pointerfile_reader.sort(offsetnr: integer);
var
  configfile: TFilestream = nil;

  results: array of Tfilestream;
  resultcount: integer;

  tempfilename: string;
  i: qword;
  j: integer;
  pr: p_pointer_record;

  fl: TStringList;

  s1, s2: string;
begin
  if Count = 0 then exit;
  if offsetnr > pointerfile_levelwidth then exit;

  tempfilename := filename + '.sorting';
  configfile := tfilestream.Create(tempfilename, fmCreate);

  configfile.WriteByte($ec);
  configfile.WriteByte(compareversion);
  configfile.WriteDWord(pointerfile_levelwidth);
  configfile.Free;
  configfile := nil;

  setlength(results, pointerfile_levelwidth);
  resultcount := pointerfile_levelwidth;
  for j := 0 to length(results) - 1 do
    results[j] := tfilestream.Create(tempfilename + '.results.' + IntToStr(j + 1), fmCreate);

  i := 0;
  while (i <= Count - 1) do
  begin
    pr := get_pointer_rec(i);
    writeRecord(results[pr^.level], pr);
    Inc(i);
  end;

  for j := 0 to length(results) - 1 do
  begin
    results[j].Free;
    results[j] := nil;
  end;
  setlength(results, 0);

  closeFile;

  fl := TStringList.Create;
  find_all_result_files_for_this_ptr(filename, fl);
  for j := 0 to fl.Count - 1 do
    DeleteFile(fl[j]);

  DeleteFile(filename);

  fl.Free;
  RenameFile(tempfilename, filename);
  for j := 1 to resultcount do
  begin
    s1 := tempfilename + '.results.' + IntToStr(j);
    s2 := filename + '.results.' + IntToStr(j);
    if not RenameFile(s1, s2) then
      OutputDebugString('Failed to rename sorted results');
  end;

  loadFile(filename);
end;

procedure t_pointerfile_reader.closeFile;
var
  i: integer;
begin
  if pointerrecords <> nil then
    FreeMemAndNil(pointerrecords);

  if stringbuf <> nil then
    FreeMemAndNil(stringbuf);

  widestringbuf := nil;

  if pointermap <> nil then
    FreeAndNil(pointermap);

  for i := 0 to length(files) - 1 do
  begin
    if files[i].f <> nil then
      FreeAndNil(files[i].f);
  end;

  setlength(files, 0);

  fcount := 0;
  entrysize := 0;
end;

procedure t_pointerfile_reader.LoadFile(filename: string);
var
  f: TStringList = nil;
  configfile: TFilestream = nil;
  i, j: integer;
begin
  ffilename := filename;

  try
    configfile := TFileStream.Create(filename, fmOpenRead);
    if configfile.ReadByte <> $ec then raise Exception.Create(rs_sps_invalidstruct);
    if configfile.readbyte > compareversion then raise Exception.Create(rs_sps_need_new_ce);
    pointerfile_levelwidth := configfile.ReadDWord;
    entrysize := sizeof(pointerfile_levelwidth) + pointerfile_levelwidth * sizeof(dword);

    f := TStringList.Create;
    find_all_result_files_for_this_ptr(ffilename, f);

    setlength(files, f.Count);
    for i := 0 to f.Count - 1 do
      files[i].f := nil;

    fcount := 0;

    try
      for i := 0 to f.Count - 1 do
      begin
        files[i].f := tfilestream.Create(f[i], fmOpenRead);
        files[i].startindex := fcount;

        if files[i].f.Size > 0 then
        begin
          Inc(fcount, files[i].f.Size div entrysize);
          files[i].lastindex := fcount - 1;
        end
        else
          FreeAndNil(files[i].f);
      end;

      i := 0;
      while i < length(files) do
      begin
        if files[i].f = nil then
        begin
          for j := i to length(files) - 2 do
            files[j] := files[j + 1];

          setlength(files, length(files) - 1);
        end
        else
          Inc(i);
      end;

    except
      for i := 0 to f.Count - 1 do
        if files[i].f <> nil then
          FreeAndNil(files[i].f);
      raise;
    end;

    getmem(pointerrecords, entrysize * 4096);

    getmem(stringbuf, 512);
    widestringbuf := pwidechar(stringbuf);

    pointermap := TMap.Create(ituPtrSize, sizeof(pointer))

  finally
    if f <> nil then
      FreeAndNil(f);

    if configfile <> nil then
      FreeAndNil(configfile);
  end;
end;

constructor t_pointerfile_reader.Create(filename: string);
begin
  loadFile(filename);
end;

destructor t_pointerfile_reader.Destroy;
var
  i: integer;
begin
  closefile;

  inherited Destroy;
end;

procedure t_struct_compare_rescan.flush_results;
begin
  lastwrite := GetTickCount;
  outputfile.WriteBuffer(results.Memory^, results.position);
  results.position := 0;
end;

procedure t_struct_compare_rescan.addPointer(p: p_pointer_record);
begin
  Inc(fcount);
  results.WriteBuffer(p^, pointerfilereader.entrysize);

  if ((gettickcount64 - lastwrite) > 5 * 60 * 1000) or (results.Position >= (15 * 1024 * 1024)) then
    flush_results;
end;

procedure t_struct_compare_rescan.Execute;
var
  index, i, j: integer;
  p: p_pointer_record;

  passed: boolean;

  g1: array of pointer;
  g2: array of pointer;

  g1same, g2same: boolean;

  a: ptruint;
  x: ptruint;

  r: TStringList = nil;
begin
  setlength(g1, length(lf_list));
  setlength(g2, length(nlf_list));
  for i := 0 to length(g1) - 1 do
    getmem(g1[i], comparesize);

  for i := 0 to length(g2) - 1 do
    getmem(g2[i], comparesize);

  try
    try
      for index := 0 to pointerfilereader.Count - 1 do
      begin
        fCurrentPosition := index;
        p := pointerfilereader.get_pointer_rec(index);
        if p = nil then continue;

        passed := True;

        for j := 0 to length(lf_list) - 1 do
        begin
          a := pointerfilereader.get_address_from_pointer_record(
            p, lf_list[j].address, lf_list[j].shadow, lf_list[j].shadowsize);
          if a = 0 then
          begin
            passed := False;
            break;
          end;

          if not readprocessmemory(processhandle, pointer(a), g1[j], comparesize, x) then
          begin
            passed := False;
            break;
          end;
        end;
        if not passed then continue;

        for j := 0 to length(nlf_list) - 1 do
        begin
          a := pointerfilereader.get_address_from_pointer_record(
            p, nlf_list[j].address, nlf_list[j].shadow, nlf_list[j].shadowsize);
          if a = 0 then
          begin
            passed := False;
            break;
          end;

          if not readprocessmemory(processhandle, pointer(a), g2[j], comparesize, x) then
          begin
            passed := False;
            break;
          end;
        end;
        if not passed then continue;

        g1same := True;
        g2same := True;
        for i := 0 to length(g2) - 1 do
        begin

          for j := 0 to length(g1) - 1 do
          begin

            if (i = 0) and (j > 0) and (not CompareMem(g1[0], g1[j], comparesize)) then
            begin
              g1same := False;
              if sameonly then
              begin
                passed := False;
                break;
              end;
            end;

            if CompareMem(g2[i], g1[j], comparesize) then
            begin
              passed := False;
              break;
            end;
          end;
          if not passed then break;

          if (i > 0) and (not CompareMem(g2[0], g2[i], comparesize)) then
          begin
            g2same := False;
            if sameonly then
            begin
              passed := False;
              break;
            end;
          end;
        end;

        if passed and ((not g1same) and (not g2same)) then
          passed := False;

        if passed then
          addPointer(p);

        if terminated then exit;
      end;

      flush_results;

      if outputfile <> nil then
        FreeAndNil(outputfile);

      if results <> nil then
        FreeAndNil(results);

      if pointerfilereader <> nil then
        FreeAndNil(pointerfilereader);

      r := TStringList.Create;
      find_all_result_files_for_this_ptr(outputfilename, r);

      for i := 0 to r.Count - 1 do
        DeleteFile(r[i]);

      FreeAndNil(r);

      if not deletefile(outputfilename) then
        OutputDebugString('Failure deleting ' + outputfilename);

      RenameFile(outputfilename + '.temp', outputfilename);
      RenameFile(outputfilename + '.results.0.temp', outputfilename + '.results.0');

      Queue(owner_frm_structure_compare.rescandone);
    finally
      if r <> nil then
        FreeAndNil(r);

      if outputfile <> nil then
        FreeAndNil(outputfile);

      if results <> nil then
        FreeAndNil(results);

      if pointerfilereader <> nil then
        FreeAndNil(pointerfilereader);

      for i := 0 to length(g1) - 1 do
        FreeMemAndNil(g1[i]);

      for i := 0 to length(g2) - 1 do
        FreeMemAndNil(g2[i]);
    end;
  except
    on e: Exception do
    begin
      errorstring := e.message;
      Queue(owner_frm_structure_compare.scanerror);
    end;
  end;

end;

constructor t_struct_compare_rescan.Create(comparesize: integer; sameonly: boolean;
  const LFL: t_address_with_shadow_list; const NLFL: t_address_with_shadow_list;
  oldpointerfilename: string; outputfilename: string;
  owner_frm_structure_compare: tfrm_structure_compare);
var
  i: integer;
  regflags: tregexprflags;
  lw: integer;
  configfile: tfilestream;
begin
  progressbar := tprogressbar.Create(owner_frm_structure_compare);
  progressbar.align := alBottom;
  progressbar.parent := owner_frm_structure_compare;

  self.comparesize := comparesize;

  setlength(lf_list, length(LFL));
  for i := 0 to length(LFL) - 1 do
    lf_list[i] := LFL[i];

  setlength(nlf_list, length(NLFL));
  for i := 0 to length(NLFL) - 1 do
    nlf_list[i] := NLFL[i];

  self.oldpointerfilename := oldpointerfilename;
  pointerfilereader := t_pointerfile_reader.Create(oldpointerfilename);
  f_max_position := pointerfilereader.Count;

  self.outputfilename := outputfilename;
  self.owner_frm_structure_compare := owner_frm_structure_compare;
  self.sameonly := sameonly;
  pointerfilereader.clear_pointer_cache;

  configfile := TFileStream.Create(outputfilename + '.temp', fmCreate);
  configfile.WriteByte($ec);
  configfile.WriteByte(compareversion);
  configfile.WriteDWord(pointerfilereader.level_width);
  configfile.Free;

  outputfile := Tfilestream.Create(outputfilename + '.results.0.temp', fmcreate);

  lastwrite := GetTickCount64;
  results := TMemoryStream.Create;
  results.size := 16 * 1024 * 1024;
  inherited Create(suspended);
end;

destructor t_struct_compare_rescan.Destroy;
begin
  if pointerfilereader <> nil then
    FreeAndNil(pointerfilereader);

  if outputfile <> nil then
    FreeAndNil(outputfile);

  if results <> nil then
    FreeAndNil(results);

  if progressbar <> nil then
    FreeAndNil(progressbar);

  inherited Destroy;
end;

procedure t_struct_compare_scanner.flush_results;
begin
  resultfile.WriteBuffer(results.Memory^, results.position);
  results.position := 0;
  lastwrite := GetTickCount;
end;

procedure t_struct_compare_scanner.writeResult(path: t_pointerpath; level: integer);
begin
  results.WriteBuffer(level, sizeof(level));
  results.WriteBuffer(path[0], sizeof(path[0]) * (maxlevel + 1));

  if (getTickCount - lastwrite > 5 * 60 * 1000) or (results.Position >= (15 * 1024 * 1024)) then
    flush_results;

  Inc(foundcount);
end;

function t_struct_compare_scanner.readMemory(address: ptruint; destination: pointer;
  size: integer): boolean;
var
  pi: PPageInfo;
  pageindex: ptruint;
  i: integer;
  x: ptruint;
  readok: boolean;

  Data: PByteArray;
  offset: word;

  block: integer;
begin

  while size > 0 do
  begin
    pageindex := address shr 12;
    offset := address and $fff;

    pi := owner.memory_map.GetPageInfo(pageindex);
    if pi = nil then
    begin
      getmem(Data, 4096);
      x := 0;
      readok := ReadProcessMemory(processhandle, pointer(pageindex shl 12), Data, 4096, x);

      if (not readok) or (x <> 4096) then
      begin

        FreeMemAndNil(Data);

        exit(False);
      end;

      owner.memorymap_cs.Enter;
      try
        owner.memory_map.Add(pageindex, Data);
      finally
        owner.memorymap_cs.Leave;
      end;

    end
    else
      Data := pi^.Data;

    block := 4096 - offset;

    if block > size then
      block := size;

    copymemory(destination, @Data[offset], block);

    Dec(size, block);
    destination := pointer(ptruint(destination) + block);
  end;

  Result := True;
end;

function t_struct_compare_scanner.get_work_item(var wi: t_structure_compare_work_item): boolean;
var
  i: integer;
begin
  Result := False;
  if not owner.workqueue_semaphore.tryAcquire then
  begin

    idle := True;
    owner.workqueue_semaphore.Acquire;
  end;
  idle := False;

  owner.workqueue_cs.Enter;
  try
    if owner.workqueuepos > 0 then
    begin
      wi.currentLevel := owner.workqueue[owner.workqueuepos - 1].currentLevel;
      for i := 0 to length(wi.looking_for_list) - 1 do
        wi.looking_for_list[i] := owner.workqueue[owner.workqueuepos - 1].looking_for_list[i];

      for i := 0 to length(wi.not_looking_for_list) - 1 do
        wi.not_looking_for_list[i] := owner.workqueue[owner.workqueuepos - 1].not_looking_for_list[i];

      for i := 0 to length(wi.path) - 1 do
        wi.path[i] := owner.workqueue[owner.workqueuepos - 1].path[i];

      Dec(owner.workqueuepos);
      Result := True;
    end;
  finally
    owner.workqueue_cs.Leave;
  end;

  if terminated then Result := False;
end;

procedure t_struct_compare_scanner.add_new_work_item_to_queue;
var
  added_to_queue: boolean = False;
  i: integer;
begin
  if owner.workqueuepos < 60 then
  begin
    if owner.workqueue_cs.tryenter then
    begin
      try
        if (owner.workqueuepos < 64) then
        begin
          for i := 0 to length(newwi.not_looking_for_list) - 1 do
            owner.workqueue[owner.workqueuepos].not_looking_for_list[i] :=
              newwi.not_looking_for_list[i];

          for i := 0 to length(newwi.looking_for_list) - 1 do
            owner.workqueue[owner.workqueuepos].looking_for_list[i] := newwi.looking_for_list[i];

          for i := 0 to length(newwi.path) - 1 do
            owner.workqueue[owner.workqueuepos].path[i] := newwi.path[i];

          owner.workqueue[owner.workqueuepos].currentLevel := newwi.currentLevel;

          Inc(owner.workqueuepos);
          added_to_queue := True;
          owner.workqueue_semaphore.Release;
        end;
      finally
        owner.workqueue_cs.Leave;
      end;
    end;
  end;

  if (not added_to_queue) and (not terminated) then
    handle_work_item(newwi);
end;

procedure t_struct_compare_scanner.handle_work_item(wi: t_structure_compare_work_item);
var
  i, j: integer;
  a: ptruint;
  pi: PPageInfo;
  pageindex: integer;

  pos: integer;
  valid: boolean;

  t1same: boolean;
  t2same: boolean;

  potentialpointer: boolean;
  allreadablepointers: boolean;
  p: ptruint;
begin

  pos := 0;
  for i := 0 to wi.currentLevel - 1 do
    newwi.path[i] := wi.path[i];

  while pos < structsize do
  begin
    for i := 0 to length(memoryblock_lf) - 1 do
    begin
      a := wi.looking_for_list[i] + pos;
      if (looking_for_shadow_list[i].shadow <> 0) and
        in_range_q(a, looking_for_shadow_list[i].address,
        looking_for_shadow_list[i].address + looking_for_shadow_list[i].shadowsize) then
      begin

        a := a - looking_for_shadow_list[i].address + looking_for_shadow_list[i].shadow;
        if not readMemory(a, memoryblock_lf[i], blocksize) then
        begin
          Inc(pos, alignment);
          continue;
        end;
      end
      else
      if not readMemory(a, memoryblock_lf[i], blocksize) then
        exit;
    end;

    for i := 0 to length(memoryblock_nlf) - 1 do
    begin
      a := wi.not_looking_for_list[i] + pos;
      if (not_looking_for_shadow_list[i].shadow <> 0) and
        in_range_q(a, not_looking_for_shadow_list[i].address,
        not_looking_for_shadow_list[i].address + not_looking_for_shadow_list[i].shadowsize) then
      begin

        a := (a - not_looking_for_shadow_list[i].address) + not_looking_for_shadow_list[i].shadow;
        if not readMemory(a, memoryblock_nlf[i], blocksize) then
        begin
          Inc(pos, alignment);
          continue;
        end;
      end
      else
      if not readMemory(a, memoryblock_nlf[i], blocksize) then
        exit;
    end;

    valid := True;
    t1same := True;
    t2same := True;
    potentialpointer := True;
    for i := 0 to length(memoryblock_nlf) - 1 do
    begin

      for j := 0 to length(memoryblock_lf) - 1 do
      begin

        if (i = 0) and (j > 0) and (not CompareMem(memoryblock_lf[0],
          memoryblock_lf[j], alignment)) then
        begin
          t1same := False;
          if sameonly then
          begin
            valid := False;
            break;
          end;
        end;

        if CompareMem(memoryblock_nlf[i], memoryblock_lf[j], alignment) then
        begin

          valid := False;
          potentialpointer := False;
          break;
        end;

      end;
      if not valid then break;

      if (i > 0) and (not CompareMem(memoryblock_nlf[0], memoryblock_nlf[i], alignment)) then
      begin
        t2same := False;
        if sameonly then
        begin
          valid := False;
          break;
        end;
      end;
    end;

    if valid then
      if (not t1same) and (not t2same) then valid := False;

    if valid then
    begin

      wi.path[wi.currentLevel] := pos;
      writeResult(wi.path, wi.currentLevel);
    end;

    if (potentialpointer) then
    begin
      allreadablepointers := (wi.currentLevel < maxlevel) and potentialpointer;

      if allreadablepointers then
      begin
        for i := 0 to length(memoryblock_lf) - 1 do
        begin
          p := 0;
          if is64bittarget then
          begin
            newwi.looking_for_list[i] := pqword(memoryblock_lf[i])^;
          end
          else
          begin
            newwi.looking_for_list[i] := pdword(memoryblock_lf[i])^;
          end;

          if not readMemory(newwi.looking_for_list[i], @p, 1) then
          begin
            allreadablepointers := False;
            break;
          end;
        end;
      end;

      if allreadablepointers then
      begin
        for i := 0 to length(memoryblock_nlf) - 1 do
        begin
          p := 0;
          if is64bittarget then
          begin
            newwi.not_looking_for_list[i] := pqword(memoryblock_nlf[i])^;
          end
          else
          begin
            newwi.not_looking_for_list[i] := pdword(memoryblock_nlf[i])^;
          end;

          if not readMemory(newwi.not_looking_for_list[i], @p, 1) then
          begin
            allreadablepointers := False;
            break;
          end;
        end;
      end;
      if allreadablepointers then
      begin
        newwi.currentLevel := wi.currentLevel + 1;

        newwi.path[wi.currentLevel] := pos;
        add_new_work_item_to_queue;
      end;

    end;

    Inc(pos, alignment);
  end;

end;

procedure t_struct_compare_scanner.Execute;
var
  wi: t_structure_compare_work_item;
  i: integer;
begin

  results := tmemorystream.Create;

  lastwrite := gettickcount64;
  resultfile := TFileStream.Create(filename, fmCreate);

  setlength(newwi.looking_for_list, length(looking_for_shadow_list));
  setlength(newwi.not_looking_for_list, length(not_looking_for_shadow_list));
  setlength(newwi.path, maxlevel + 1);

  setlength(memoryblock_lf, length(looking_for_shadow_list));
  setlength(memoryblock_nlf, length(not_looking_for_shadow_list));

  blocksize := max(alignment, processhandler.pointersize);
  for i := 0 to length(memoryblock_lf) - 1 do
    getmem(memoryblock_lf[i], blocksize);

  for i := 0 to length(memoryblock_nlf) - 1 do
    getmem(memoryblock_nlf[i], blocksize);

  setlength(readmemorycache, length(looking_for_shadow_list) + length(not_looking_for_shadow_list));
  for i := 0 to length(readmemorycache) - 1 do
  begin
    readmemorycache[i].pageindex := 0;
    readmemorycache[i].lasttimeaccess := 0;
    readmemorycache[i].Data := nil;
  end;

  try
    setlength(wi.path, maxlevel + 1);
    setlength(wi.looking_for_list, length(looking_for_shadow_list));
    setlength(wi.not_looking_for_list, length(not_looking_for_shadow_list));
    while not terminated and get_work_item(wi) do
      handle_work_item(wi);
  except
    on e: Exception do
      OutputDebugString('TStructCompareScanner.Error:' + e.message);
  end;

  idle := True;
  flush_results;

  FreeAndNil(results);
  FreeAndNil(resultfile);
end;

destructor t_struct_compare_scanner.Destroy;
var
  i: integer;
begin
  for i := 0 to length(memoryblock_lf) - 1 do
    FreeMemAndNil(memoryblock_lf[i]);

  for i := 0 to length(memoryblock_nlf) - 1 do
    FreeMemAndNil(memoryblock_nlf[i]);

  if results <> nil then
    FreeAndNil(results);

  if resultfile <> nil then
    FreeAndNil(resultfile);
  inherited Destroy;
end;

procedure t_struct_compare_controller.Execute;
var
  Count: integer;
  pointerpath: t_pointerpath;
  i, j: integer;

  t: t_struct_compare_scanner;

  released: boolean;
  allidle: boolean;
begin
  try
    errorstring := rs_sps_no_error;

    memory_map := t_page_map.Create;
    memorymap_cs := TCriticalSection.Create;
    ;
    try
      Count := GetCPUCount;
      workqueue_cs := TCriticalSection.Create;
      workqueue_semaphore := TSemaphore.Create(64, True);

      configfile := tfilestream.Create(filename, fmCreate);

      setlength(workers, Count);
      for i := 0 to length(workers) - 1 do
      begin
        workers[i] := t_struct_compare_scanner.Create(True);
        workers[i].looking_for_shadow_list := lf_list;
        workers[i].not_looking_for_shadow_list := nlf_list;
        workers[i].maxlevel := maxlevel;
        workers[i].structsize := structsize;
        workers[i].alignment := alignment;
        workers[i].is64bittarget := is64bittarget;
        workers[i].filename := filename + '.results.' + IntToStr(i);
        workers[i].sameonly := sameonly;
        workers[i].owner := self;
        workers[i].Start;
      end;

      for i := 0 to 63 do
      begin
        setlength(workqueue[i].path, maxlevel + 1);
        for j := 0 to maxlevel do
          workqueue[i].path[j] := 0;

        setlength(workqueue[i].looking_for_list, length(lf_list));
        setlength(workqueue[i].not_looking_for_list, length(nlf_list));
      end;

      for i := 0 to length(lf_list) - 1 do
        workqueue[0].looking_for_list[i] := lf_list[i].address;

      for i := 0 to length(nlf_list) - 1 do
        workqueue[0].not_looking_for_list[i] := nlf_list[i].address;

      workqueue[0].currentLevel := 0;

      workqueuepos := 1;
      workqueue_semaphore.Release;

      configfile.WriteByte($ec);
      configfile.WriteByte(compareversion);
      configfile.WriteDword(maxlevel + 1);
      FreeAndNil(configfile);

      allidle := False;
      released := False;

      while (not terminated) and ((not allidle) or (workqueuepos > 0)) do
      begin
        j := 0;
        allidle := True;
        for i := 0 to length(workers) - 1 do
        begin
          Inc(j, workers[i].foundcount);
          if not workers[i].idle then
            allidle := False;
        end;

        foundcount := j;

      end;

    finally
      for i := 0 to length(workers) - 1 do
        workers[i].Terminate;

      while workqueue_semaphore.Release <> -1 do ;

      for i := 0 to length(workers) - 1 do
      begin
        workers[i].WaitFor;
        workers[i].Free;
      end;

      setlength(workers, 0);

      if configfile <> nil then
        FreeAndNil(configfile);

      Queue(owner.scan_done);

      FreeAndNil(workqueue_cs);
      FreeAndNil(workqueue_semaphore);
      FreeAndNil(memorymap_cs);
      FreeAndNil(memory_map);
    end;

  except
    on e: Exception do
    begin
      errorstring := e.message;
      Queue(owner.scanerror);
    end;
  end;
end;

constructor t_struct_compare_controller.Create(alignment: integer; sameonly: boolean;
  const LFL: t_address_with_shadow_list; const NLFL: t_address_with_shadow_list;
  structsize: integer; maxlevel: integer; filename: string; owner: tfrm_structure_compare);
var
  i: integer;
  r: TStringList;
begin
  setlength(lf_list, length(LFL));
  for i := 0 to length(LFL) - 1 do
    lf_list[i] := LFL[i];

  setlength(nlf_list, length(NLFL));
  for i := 0 to length(NLFL) - 1 do
    nlf_list[i] := NLFL[i];

  self.is64bittarget := processhandler.is64Bit;
  self.structsize := structsize;
  self.maxlevel := maxlevel;

  self.alignment := alignment;
  self.mustbeinregion := mustbeinregion;

  self.owner := owner;
  self.filename := filename;
  self.sameonly := sameonly;

  r := TStringList.Create;
  find_all_result_files_for_this_ptr(filename, r);
  for i := 0 to r.Count - 1 do
    DeleteFile(r[i]);

  r.Free;
  inherited Create(False);
end;

destructor t_struct_compare_controller.Destroy;
var
  i: integer;
begin
  if resultfile <> nil then
    FreeAndNil(resultfile);

  inherited Destroy;
end;

function tfrm_structure_compare.get_string_from_pointer(address: ptruint;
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

procedure tfrm_structure_compare.lv_results_column_click(Sender: TObject; Column: TListColumn);
begin
  if pointerfilereader <> nil then
  begin
    if (pointerfilereader.Count > 10000000) and
      (MessageDlg('There are over 10000000 entries in this list. This may take a while. Are you sure?',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then exit;

    pointerfilereader.sort(column.Index);
  end;
end;

procedure tfrm_structure_compare.lv_results_data(Sender: TObject; Item: TListItem);
var
  i: integer;
  s, s2: string;
  a: ptruint;

  a2: ptruint;

  p: p_pointer_record;

  Count: integer;

  procedure handle_address(edt: t_address_edit);
  var
    shadow: ptruint;
    shadowsize: integer;
  begin
    a := edt.address;

    if edt.tag <> 0 then
    begin
      shadow := t_shadow(edt.tag).address;
      shadowsize := t_shadow(edt.tag).size;
    end
    else
    begin
      shadow := 0;
      shadowsize := 0;
    end;

    if not edt.invalid_address then
    begin
      s := pointerfilereader.get_string_from_pointer_record(p, a, shadow, shadowsize);
      a := pointerfilereader.get_address_from_pointer_record(p, a, shadow, shadowsize);

      if (shadow <> 0) and in_range_q(a, shadow, shadow + shadowsize - 1) then
        a := (a - shadow) + edt.address;

      item.SubItems.Add(inttohex(a, 8) + ' : ' + s);
    end
    else
    begin
      item.subitems.add(' ');
    end;
  end;

begin
  if pointerfilereader <> nil then
  begin
    item.Data := nil;

    p := pointerfilereader.get_pointer_rec(item.index);

    if p <> nil then
    begin
      item.Caption := inttohex(p.offset[0], 1);
      for i := 1 to p.level do
        item.SubItems.add(inttohex(p.offset[i], 1));

      for i := p.level + 1 to pointerfilereader.level_width - 1 do
        item.SubItems.Add(' ');

      Count := 0;

      for i := 0 to edt_lf.Count - 1 do
      begin
        Inc(Count);
        if Count > maxAddresses then
        begin
          item.subitems.add(rs_max_reached);
          exit;
        end;

        handle_address(t_address_edit(edt_lf[i]));
      end;

      for i := 0 to edt_nlf.Count - 1 do
      begin
        Inc(Count);
        if Count > maxAddresses then
        begin
          item.subitems.add(rs_max_reached);
          exit;
        end;
        handle_address(t_address_edit(edt_nlf[i]));
      end;

    end;
  end;
end;

procedure tfrm_structure_compare.lv_results_dbl_click(Sender: TObject);
var
  p: tpoint;
  i, j: integer;
  x: integer;
  a: ptruint;
begin
  if (lv_results.Selected <> nil) and (pointerfilereader <> nil) then
  begin
    if edt_lf.Count > 1 then
      a := t_address_edit(edt_lf[0]).address
    else
    if edt_nlf.Count > 1 then
      a := t_address_edit(edt_nlf[0]).address
    else
      exit;

    p := lv_results.ScreenToClient(mouse.CursorPos);
    x := 0;
    for i := 0 to lv_results.Columns.Count - 1 do
    begin
      if (p.x > x) and (p.x < x + lv_results.Column[i].Width) then
      begin

        j := i - pointerfilereader.pointerfile_levelwidth;
        if j >= 0 then
        begin
          if j >= edt_lf.Count then
          begin
            Dec(j, edt_lf.Count);
            a := t_address_edit(edt_nlf[j]).address;
          end
          else
            a := t_address_edit(edt_lf[j]).address;
        end;
        break;
      end;

      Inc(x, lv_results.Column[i].Width);
    end;
    memory_browser.hexview.address :=
      pointerfilereader.get_address_from_pointer_record(pointerfilereader.get_pointer_rec(
      lv_results.Selected.Index), a, 0, 0);
  end;
end;

procedure tfrm_structure_compare.mi_copy_click(Sender: TObject);
var
  e: t_address_edit;
  i: integer;
begin
  e := t_address_edit(pm_address_popup.PopupComponent);

  for i := 0 to edt_lf.Count - 1 do
    if t_address_edit(edt_lf[i]).Focused then
    begin
      e := edt_lf[i];
      break;
    end;

  for i := 0 to edt_nlf.Count - 1 do
    if t_address_edit(edt_nlf[i]).Focused then
    begin
      e := edt_nlf[i];
      break;
    end;

  if e = nil then exit;

  if e.SelLength > 0 then
    e.CopyToClipboard;
end;

procedure tfrm_structure_compare.mi_cut_click(Sender: TObject);
var
  e: t_address_edit;
  i: integer;
begin
  e := t_address_edit(pm_address_popup.PopupComponent);

  for i := 0 to edt_lf.Count - 1 do
    if t_address_edit(edt_lf[i]).Focused then
    begin
      e := edt_lf[i];
      break;
    end;

  for i := 0 to edt_nlf.Count - 1 do
    if t_address_edit(edt_nlf[i]).Focused then
    begin
      e := edt_nlf[i];
      break;
    end;

  if e = nil then exit;

  if e.SelLength > 0 then
  begin
    if e.ReadOnly then
      e.CopyToClipboard
    else
      e.CutToClipboard;
  end;
end;

procedure tfrm_structure_compare.mi_delete_address_click(Sender: TObject);
var
  e: t_address_edit;
  i: integer;
begin
  e := t_address_edit(pm_address_popup.PopupComponent);
  i := edt_lf.IndexOf(e);
  if i <> -1 then
  begin
    if edt_lf.Count = 1 then exit;
    edt_lf.Delete(i);
  end;

  i := edt_nlf.IndexOf(e);
  if i <> -1 then
  begin
    if edt_nlf.Count = 1 then exit;
    edt_nlf.Delete(i);
  end;

  e.Free;
end;

procedure tfrm_structure_compare.mi_find_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_structure_compare.mi_max_addresses_click(Sender: TObject);
var
  s: string;
  i: integer;
begin
  s := IntToStr(maxaddresses);
  if InputQuery(rs_structure_compare, rs_max_addresses_shown, s) then
  begin
    maxaddresses := StrToInt(s);
    if maxaddresses < 0 then
      maxaddresses := 0;

    mi_max_addresses.Caption := format(rs_max_addresses_shown + ' %d', [maxaddresses]);
  end;
end;

procedure tfrm_structure_compare.open_pointerfile(filename: string);
begin
  cleanup;

  pointerfilereader := t_pointerfile_reader.Create(filename);
  combo_type.OnChange(combo_type);
  cb_hexadecimal.OnChange(cb_hexadecimal);

  reloadlistviewcolumns;

  lv_results.items.Count := dword(min(dword(1000000), dword(pointerfilereader.Count)));
  lbl_info.Caption := IntToStr(pointerfilereader.Count);
end;

procedure tfrm_structure_compare.scanerror;
begin
  if rescanner <> nil then
    messagedlg(rescanner.errorstring, mtError, [mbOK], 0);

  if scanner <> nil then
    messagedlg(scanner.errorstring, mtError, [mbOK], 0);

  cleanup;
end;

procedure tfrm_structure_compare.rescanDone;
begin
  if rescanner <> nil then
    lbl_info.Caption := rs_spsu_found + IntToStr(rescanner.Count);

  cleanup;
  beep;

  btn_scan.Visible := True;
  btn_new_scan.Visible := True;

  open_pointerfile(SaveDialog1.FileName);

  if btncancel <> nil then
    FreeAndNil(btncancel);

  enable_gui;
  beep;
end;

procedure tfrm_structure_compare.scan_done;
begin
  if scanner <> nil then
    lbl_info.Caption := rs_spsu_found + IntToStr(scanner.foundcount);

  cleanup;

  open_pointerfile(SaveDialog1.FileName);

  btn_scan.Visible := True;
  btn_scan.Caption := rs_spsu_rescan;
  btn_scan.tag := 1;

  btn_new_scan.Visible := True;
  btn_new_scan.Enabled := True;

  if btncancel <> nil then
    FreeAndNil(btncancel);

  enable_gui;
  beep;
end;

function tfrm_structure_compare.map_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
begin
  Result := CompareValue(p_mapped_region(Data1).baseaddress, p_mapped_region(Data2).baseaddress);
end;

function tfrm_structure_compare.pointer_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
begin
  Result := CompareValue(p_pointer_list_entry(Data1).address, p_pointer_list_entry(Data2).address);
end;

procedure tfrm_structure_compare.cleanup;
var
  r: TAvgLvlTreeNode;
  p, m: p_mapped_region;
begin
  statusupdater.Enabled := False;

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

  lv_results.items.Count := 0;
  while lv_results.ColumnCount > 0 do
    lv_results.Columns.Delete(0);

  if pointerfilereader <> nil then
    FreeAndNil(pointerfilereader);
end;

procedure tfrm_structure_compare.btn_cancel_click(Sender: TObject);
begin
  if scanner <> nil then
    scanner.Terminate;

  if rescanner <> nil then
    rescanner.terminate;

  btncancel.Enabled := False;
end;

procedure tfrm_structure_compare.btn_scan_click(Sender: TObject);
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

  i, j: integer;
  LF: array of TAddressWithShadow;
  NLF: array of TAddressWithShadow;

  s: string;
begin

  if pointerfilereader <> nil then
    oldpointerfile := pointerfilereader.filename
  else
    oldpointerfile := '';

  setlength(LF, edt_lf.Count);

  for i := 0 to edt_lf.Count - 1 do
  begin
    lf[i].address := t_address_edit(edt_lf[i]).address;

    if t_address_edit(edt_lf[i]).tag <> 0 then
    begin
      lf[i].shadow := t_shadow(t_address_edit(edt_lf[i]).tag).Address;
      lf[i].shadowsize := t_shadow(t_address_edit(edt_lf[i]).tag).Size;
    end
    else
    begin
      lf[i].shadow := 0;
      lf[i].shadowsize := 0;
    end;

    if t_address_edit(edt_lf[i]).invalid_address then
      raise Exception.Create(Format(rs_invalid_group, [1, IntToStr(i + 1),
        t_address_edit(edt_lf[i]).Text]));

    for j := 0 to i - 1 do
      if (lf[j].address = lf[i].address) and (lf[i].shadow = lf[j].shadow) then
        raise Exception.Create(Format(rs_same_address, [t_address_edit(edt_lf[i]).Text]));
  end;

  setlength(NLF, edt_nlf.Count);
  for i := 0 to edt_nlf.Count - 1 do
  begin
    nlf[i].address := t_address_edit(edt_nlf[i]).address;

    if t_address_edit(edt_nlf[i]).tag <> 0 then
    begin
      nlf[i].shadow := t_shadow(t_address_edit(edt_nlf[i]).tag).Address;
      nlf[i].shadowsize := t_shadow(t_address_edit(edt_nlf[i]).tag).Size;
    end
    else
    begin
      nlf[i].shadow := 0;
      nlf[i].shadowsize := 0;
    end;
    if t_address_edit(edt_nlf[i]).invalid_address then
      raise Exception.Create(Format(rs_invalid_group, [2, IntToStr(i + 1),
        t_address_edit(edt_nlf[i]).Text]));

    for j := 0 to i - 1 do
    begin
      if (nlf[j].address = nlf[i].address) and (nlf[i].shadow = nlf[j].shadow) then
      begin
        s := t_address_edit(edt_nlf[i]).Text;
        raise Exception.Create(Format(rs_same_address, [s]));
      end;
    end;

    for j := 0 to length(lf) - 1 do
    begin
      if (lf[j].address = nlf[i].address) and (lf[i].shadow = nlf[j].shadow) then
      begin
        s := t_address_edit(edt_nlf[i]).Text;
        raise Exception.Create(Format(rs_same_address, [s]));
      end;
    end;
  end;

  maxlevel := StrToInt(edt_max_level.Text);
  structsize := StrToInt(edt_structsize.Text);
  alignsize := StrToInt(edt_alignsize.Text);

  vartype := vtPointer;

  if alignsize <= 0 then raise Exception.Create(rs_too_small_align);

  if not savedialog1.Execute then exit;

  cleanup;
  disable_gui;

  if btn_scan.tag = 1 then
  begin
    if oldpointerfile <> '' then
      rescanner := t_struct_compare_rescan.Create(alignsize, cb_same_only.Checked,
        lf, nlf, oldpointerfile, savedialog1.filename, self)
    else
      rescandone;
  end
  else
  begin
    scanner := t_struct_compare_controller.Create(alignsize, cb_same_only.Checked,
      lf, nlf, structsize, maxlevel, savedialog1.filename, self);
    statusupdater.Enabled := True;
  end;

  btn_scan.Visible := False;
  btn_new_scan.Visible := False;

  btncancel := TButton.Create(self);
  btncancel.parent := panel9;
  btncancel.Caption := rs_stop;
  btncancel.AutoSize := True;
  btncancel.OnClick := btn_cancel_click;
end;

procedure tfrm_structure_compare.cb_hexadecimal_change(Sender: TObject);
begin
  if pointerfilereader <> nil then
    pointerfilereader.hexadecimal := cb_hexadecimal.Checked;

  lv_results.Refresh;
end;

procedure tfrm_structure_compare.reloadlistviewcolumns;
var
  nr: integer;
  lc: TListColumn;
  i: integer;
begin
  if pointerfilereader = nil then
  begin
    if lv_results.Columns.Count > 0 then
      lv_results.Columns.Clear;
  end
  else
  begin
    nr := 0;
    for i := 0 to pointerfilereader.level_width - 1 do
    begin
      if lv_results.Columns.Count <= nr then
      begin
        lc := lv_results.Columns.Add;
        lc.MinWidth := 2;
        lc.Width := 70;
      end
      else
        lc := lv_results.Column[nr];

      lc.Caption := rs_spsu_offset + IntToStr(i);
      Inc(nr);
    end;

    for i := 0 to edt_lf.Count - 1 do
    begin
      if lv_results.Columns.Count <= nr then
      begin
        lc := lv_results.Columns.Add;
        lc.MinWidth := 2;
        lc.Width := 120;
      end
      else
        lc := lv_results.Column[nr];

      lc.Caption := 'G1:' + t_address_edit(edt_lf[i]).Text;
      Inc(nr);
    end;

    for i := 0 to edt_nlf.Count - 1 do
    begin
      if lv_results.Columns.Count <= nr then
      begin
        lc := lv_results.Columns.Add;
        lc.MinWidth := 2;
        lc.Width := 120;
      end
      else
        lc := lv_results.Column[nr];

      lc.Caption := 'G2:' + t_address_edit(edt_nlf[i]).Text;
      Inc(nr);
    end;

    while lv_results.columns.Count > nr do
      lv_results.Columns.Delete(lv_results.columns.Count - 1);

  end;
end;

procedure tfrm_structure_compare.address_edit_change(Sender: TObject);
begin
  reloadlistviewcolumns;
  lv_results.Refresh;
end;

procedure tfrm_structure_compare.btn_add_address_click(Sender: TObject);
var
  e: t_address_edit;
begin
  e := t_address_edit.Create(self);
  e.OnChange := address_edit_change;
  e.PopupMenu := pm_address_popup;

  if (Sender as TButton).tag = 0 then
  begin
    e.parent := pnl_lf;
    edt_lf.Add(e);
  end
  else
  begin
    e.parent := pnl_nlf;
    edt_nlf.Add(e);
  end;
end;

procedure tfrm_structure_compare.combo_type_change(Sender: TObject);
begin
  if pointerfilereader <> nil then
  begin
    case combo_type.ItemIndex of
      0: pointerfilereader.vartype := vtString;
      1: pointerfilereader.vartype := vtUnicodeString;
      2: pointerfilereader.vartype := vt_byte;
      3: pointerfilereader.vartype := vt_word;
      4: pointerfilereader.vartype := vt_dword;
      5: pointerfilereader.vartype := vtQword;
      6: pointerfilereader.vartype := vt_single;
      7: pointerfilereader.vartype := vt_double;
      8: pointerfilereader.vartype := vtPointer;
    end;

    lv_results.Refresh;

  end;
end;

procedure tfrm_structure_compare.find_dialog1_find(Sender: TObject);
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

  for i := lv_results.ItemIndex + 1 to lv_results.Items.Count - 1 do
  begin
    s := lv_results.items[i].SubItems.Text;
    if not cs then s := uppercase(s);

    if pos(FindText, s) > 0 then
    begin
      lv_results.ItemIndex := i;
      lv_results.Items[i].MakeVisible(False);
      exit;
    end;
  end;

  beep;
end;

procedure tfrm_structure_compare.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  cleanup;

  if donotfreeonclose then exit;

  if self <> frm_structure_compare then closeaction := cafree;
end;

procedure tfrm_structure_compare.FormCreate(Sender: TObject);
begin
  edt_lf := TList.Create;
  edt_nlf := TList.Create;
  autosize := False;
  load_form_position(self);

  maxAddresses := cereg.readInteger('Structure Compare Max Addresses', 32);
end;

procedure tfrm_structure_compare.FormDestroy(Sender: TObject);
begin
  edt_lf.Free;
  edt_nlf.Free;

  SaveFormPosition(self);
  cereg.writeInteger('Structure Compare Max Addresses', maxaddresses);
end;

procedure tfrm_structure_compare.FormShow(Sender: TObject);
var
  w, b, mh: integer;
begin

  if edt_lf.Count = 0 then
    btn_add_address_lf.click;

  if edt_nlf.Count = 0 then
    btn_add_address_nlf.click;

  adjust_combobox_size(combo_type, canvas);

  w := get_edit_box_margins(edt_max_level) + canvas.TextWidth(' XXXXXXXXXXXXXXXX ');
  ;

  b := TEdit(edt_lf[0]).ClientToParent(point(0, 0), gb_lf).x;

  gb_lf.Constraints.MinWidth := w + b;
  gb_nlf.Constraints.MinWidth := w + b;

  gb_lf.ClientWidth := w + b;
  gb_nlf.ClientWidth := w + b;

  Constraints.MinWidth := panel7.left + panel7.Width;

  mh := panel9.top + panel9.Height + lbl_info.Height;
  panel3.Constraints.MinHeight := mh;
end;

procedure tfrm_structure_compare.gb_nlf_click(Sender: TObject);
begin

end;

procedure tfrm_structure_compare.lv_results_custom_draw_sub_item(Sender: TCustomListView;
  Item: TListItem; SubItem: integer; State: TCustomDrawState; var DefaultDraw: boolean);
var
  i: integer;
begin
  defaultdraw := True;
  if pointerfilereader <> nil then
  begin
    i := subitem - pointerfilereader.level_width;
    if i >= 0 then
    begin

      Sender.Canvas.Font.Color := clBlue;
      if i >= edt_lf.Count then
      begin
        Sender.Canvas.Font.Color := clRed;
      end;
    end;

  end;
end;

procedure tfrm_structure_compare.mi_new_scan_click(Sender: TObject);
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

    btn_new_scan.Visible := False;
  end;
end;

procedure tfrm_structure_compare.mi_open_click(Sender: TObject);
begin
  if (scanner = nil) and (rescanner = nil) and OpenDialog1.Execute then
  begin
    open_pointerfile(opendialog1.filename);
    enable_gui;

    btn_scan.Caption := rs_spsu_rescan;
    btn_scan.tag := 1;

    btn_new_scan.Visible := True;
    btn_new_scan.Enabled := True;
  end;

end;

procedure tfrm_structure_compare.menu_item7_click(Sender: TObject);
begin
  with tfrm_structure_compare.Create(Application) do Show;
end;

procedure tfrm_structure_compare.mi_clear_cache_click(Sender: TObject);
begin
  if pointerfilereader <> nil then
    pointerfilereader.clear_pointer_cache;

  lv_results.Refresh;
end;

procedure tfrm_structure_compare.miPasteClick(Sender: TObject);
var
  e: t_address_edit;
  i: integer;
begin
  e := t_address_edit(pm_address_popup.PopupComponent);

  for i := 0 to edt_lf.Count - 1 do
    if t_address_edit(edt_lf[i]).Focused then
    begin
      e := edt_lf[i];
      break;
    end;

  for i := 0 to edt_nlf.Count - 1 do
    if t_address_edit(edt_nlf[i]).Focused then
    begin
      e := edt_nlf[i];
      break;
    end;

  if e = nil then exit;
  if e.ReadOnly then exit;

  if Clipboard.AsText <> '' then
    e.PasteFromClipboard;
end;

procedure tfrm_structure_compare.mi_shadow_click(Sender: TObject);
var
  e: t_address_edit;
  a: ptruint;

  temp: pointer;
  size: integer;
  x: ptruint;
  s: t_shadow;
begin
  e := t_address_edit(pm_address_popup.PopupComponent);
  if e = nil then exit;

  a := e.address;
  if e.invalid_address then exit;

  if e.tag <> 0 then
  begin
    s := t_shadow(e.tag);
    if not s.donotfree then
      VirtualFreeEx(processhandle, pointer(t_shadow(e.tag).address), 0, MEM_DECOMMIT);

    s.Free;
    e.tag := 0;
    e.ReadOnly := False;

    lv_results.Refresh;
    exit;
  end;

  size := StrToInt(edt_structsize.Text);
  getmem(temp, size);

  if ReadProcessMemory(processhandle, pointer(a), temp, size, x) then
  begin
    a := ptruint(VirtualAllocEx(processhandle, nil, size, mem_Commit or mem_Reserve, PAGE_READWRITE));
    if a <> 0 then
    begin
      WriteProcessMemory(processhandle, pointer(a), temp, size, x);
      s := t_shadow.Create;
      s.address := a;
      s.size := size;
      e.tag := ptruint(s);
      e.ReadOnly := True;
    end;
  end;

  FreeMemAndNil(temp);
end;

procedure tfrm_structure_compare.pm_address_popup_popup(Sender: TObject);
var
  e: t_address_edit;
begin
  e := t_address_edit(pm_address_popup.PopupComponent);
  miPaste.Enabled := Clipboard.AsText <> '';
  miCut.Enabled := e.SelLength > 0;
  miCopy.Enabled := e.SelLength > 0;
  mi_shadow.Enabled := (not e.invalid_address) or (e.tag <> 0);

  if e.tag <> 0 then
    mi_shadow.Caption := format(rs_sps_unlock, [t_shadow(e.tag).address,
      t_shadow(e.tag).address + t_shadow(e.tag).size])
  else
    mi_shadow.Caption := rs_sps_lock;
end;

procedure tfrm_structure_compare.statusupdater_timer(Sender: TObject);
var
  scannerprogress: double;
  scanner_total: double;
  i: integer;
  x: integer;
begin
  if scanner <> nil then
  begin
    lbl_info.Caption := Format(rs_scanning_foun, [IntToStr(scanner.foundcount)]);

  end
  else
  if rescanner <> nil then
  begin
    if rescanner.progressbar <> nil then
      rescanner.progressbar.position := (rescanner.currentPosition * 100) div rescanner.maxPosition;

    lbl_info.Caption := Format(rs_scanning_foun, [IntToStr(rescanner.Count)]);
  end;

end;

procedure tfrm_structure_compare.t_refresher_timer(Sender: TObject);
begin
  lv_results.refresh;
end;

procedure tfrm_structure_compare.set_gui_state_enabled(state: boolean);
begin
  lblvds.Enabled := state;
  combo_type.Enabled := state;

  btn_new_scan.Enabled := state;
  btn_scan.Enabled := state;
end;

procedure tfrm_structure_compare.disable_gui;
begin
  set_gui_state_enabled(False);
end;

procedure tfrm_structure_compare.enable_gui;
begin
  set_gui_state_enabled(True);
end;

procedure tfrm_structure_compare.addAddress(address: ptruint; shadow: qword;
  shadowsize: integer; group: integer);
var
  e: t_address_edit;
  s: t_shadow;
begin
  if group = 0 then
  begin
    btn_add_address_lf.click;
    e := t_address_edit(edt_lf[edt_lf.Count - 1]);
  end
  else
  begin
    btn_add_address_nlf.click;
    e := t_address_edit(edt_nlf[edt_nlf.Count - 1]);
  end;

  e.Text := inttohex(address, 8);

  if shadow <> 0 then
  begin
    s := t_shadow.Create;
    s.address := shadow;
    s.size := shadowsize;
    s.donotfree := True;
    e.tag := ptruint(s);
    e.ReadOnly := True;
  end;
end;

initialization
  {$I frmstructurecompareunit.lrs}

end.
