unit PointerscanresultReader;

{$MODE Delphi}

interface

{$ifdef darwin}
uses macport, MacTypes, LCLIntf, sysutils, classes, CEFuncProc, NewKernelHandler,
  symbolhandler, math, dialogs, LazUTF8,macportdefines;
{$endif}

{$ifdef windows}
uses windows, LCLIntf, sysutils, classes, CEFuncProc, NewKernelHandler,
  symbolhandler, math, dialogs, LazUTF8;
{$endif}

resourcestring
  rs_psr_corrupted_pointerscan_file = 'Corrupted pointerscan file';
  rs_psr_invalid_pointerscan_file_version = 'Invalid pointerscan file version';
  rs_bugged_list = 'BuggedList';

  {$ifdef windows}
function GetFileSizeEx(hFile:HANDLE; FileSize:PQWord):BOOL; stdcall; external 'kernel32.dll' name 'GetFileSizeEx';
  {$endif}

type
  t_pointerscan_result = packed record
    modulenr: integer;
    moduleoffset: int64;
    offset_count: integer;
    offsets: array [0..1000] of integer;
  end;

type
  p_pointerscan_result = ^t_pointerscan_result;

type
  t_pointerscanresult_reader = class;

  t_pointerscanresult_reader = class
  private
    Fcount: qword;

    sizeOfEntry: integer;
    maxlevel: integer;
    ModuleList: TStringList;

    FFileName: widestring;
    files: array of record
      startindex: qword;
      lastindex: qword;
      filename: widestring;
      filesize: qword;
      f, fm: Thandle;
      end;

    cache_start: integer;
    cacheSize: size_t;
    cache: pointer;

    cache_start2: integer;
    cache_size2: integer;
    cache2: pointer;

    f_external_scanners: integer;
    f_generated_by_worker_id: integer;
    f_compressed_ptr: boolean;
    f_aligned: boolean;

    mask_module_index: dword;
    mask_level: dword;
    mask_offset: dword;

    f_max_bit_count_module_index: dword;
    f_max_bit_count_module_offset: dword;
    f_max_bit_count_level: dword;
    f_max_bit_count_offset: dword;

    f_ends_with_offset_list: array of dword;

    f_can_resume: boolean;
    fdid_base_range_scan: boolean;
    foriginal_base_scan_range: qword;

    compressed_pointer_scan_result: p_pointerscan_result;
    compressed_temp_buffer: PByteArray;

    f_last_raw_pointer: pointer;

    fmergedresults: array of integer;
    function InitializeCache(i: qword): boolean;
    function get_module_list_count: integer;

    function get_merged_result_count: integer;
    function get_merged_result(index: integer): integer;

    function get_ends_with_offset_list_count: integer;
    function get_ends_with_offset_list_entry(index: integer): dword;
  public
    procedure resync_modulelist;
    procedure save_module_list_to_results(s: Tstream);
    function getModulename(modulenr: integer): string;
    function get_module_base(modulenr: integer): ptrUint;
    procedure set_module_base(modulenr: integer; new_module_base: ptruint);
    function getPointer(i: qword): p_pointerscan_result; overload;
    function getPointer(i: qword; var pointsto: ptrUint): p_pointerscan_result; overload;
    procedure getFileList(list: TStrings);

    procedure release_files;

    constructor Create(filename: widestring; original: t_pointerscanresult_reader = nil);

    destructor Destroy; override;
    property Count: qword read FCount;
    property offset_count: integer read maxlevel;
    property filename: widestring read FFilename;
    property entrySize: integer read sizeOfEntry;
    property modulelistCount: integer read get_module_list_count;
    property modulename[index: integer]: string read getModuleName;
    property modulebase[index: integer]: ptruint read get_module_base write set_module_base;
    property mergedresultcount: integer read get_merged_result_count;
    property mergedresults[index: integer]: integer read get_merged_result;
    property EndsWithOffsetListCount: integer read get_ends_with_offset_list_count;
    property EndsWithOffsetList[index: integer]: dword read get_ends_with_offset_list_entry;

    property compressedptr: boolean read f_compressed_ptr;
    property aligned: boolean read f_aligned;
    property max_bit_count_module_index: dword read f_max_bit_count_module_index;
    property max_bit_count_module_offset: dword read f_max_bit_count_module_offset;
    property max_bit_count_level: dword read f_max_bit_count_level;
    property max_bit_count_offset: dword read f_max_bit_count_offset;
    property LastRawPointer: pointer read f_last_raw_pointer;
    property CanResume: boolean read f_can_resume;
    property did_base_range_scan: boolean read fdid_base_range_scan;
    property base_scan_range: qword read foriginal_base_scan_range;
  end;

procedure find_all_result_files_for_this_ptr(filename: string; rs: TStrings;
  lookupmode: integer = 0);

implementation

uses ProcessHandlerUnit, PointerscanStructures, Maps, AvgLvlTree;

procedure find_all_result_files_for_this_ptr(filename: string; rs: TStrings;
  lookupmode: integer = 0);
var
  fr: TRawbyteSearchRec;
  i, j: integer;
  ext1, ext2: string;

  basesort: boolean;
  v1, v2: int64;

  sepindex: integer;
  temp: string;
  swap: boolean;

  filemap: TMap;

  f: string;
  fn: pchar;

  path: string;

  it: TMapIterator;
begin

  rs.Clear;
  filemap := TMap.Create(its8, sizeof(pointer));

  if lookupmode = 1 then
    filename := UTF8ToWinCP(filename);

  path := ExtractFilePath(filename);

  if FindFirst(filename + '.results.*', 0, fr) = 0 then
  begin
    repeat
      ext1 := ExtractFileExt(fr.Name);
      ext1 := copy(ext1, 2, length(ext1) - 1);

      if copy(ext1, 1, 5) = 'child' then
      begin
        rs.add(path + fr.Name);
      end
      else if TryStrToInt64('$' + ext1, v1) then
      begin
        f := path + fr.Name;
        getmem(fn, length(f) + 1);
        strcopy(fn, @f[1]);

        filemap.Add(v1, fn);
      end;
    until FindNext(fr) <> 0;

    FindClose(fr);
  end
  else
  begin
    if lookupmode < 1 then
    begin
      find_all_result_files_for_this_ptr(filename, rs, lookupmode + 1);
      exit;
    end;
  end;

  it := TMapIterator.Create(filemap);
  it.First;
  while not it.EOM do
  begin
    it.GetData(fn);
    rs.add(fn);
    freememandnil(fn);
    it.Next;
  end;

  it.Free;
  filemap.Clear;
  FreeAndNil(filemap);

end;

function t_pointerscanresult_reader.get_merged_result_count: integer;
begin
  Result := length(fmergedresults);
end;

function t_pointerscanresult_reader.get_merged_result(index: integer): integer;
begin
  if index < mergedresultcount then
    Result := fmergedresults[index]
  else
    Result := -1;
end;

function t_pointerscanresult_reader.get_ends_with_offset_list_count: integer;
begin
  Result := length(f_ends_with_offset_list);
end;

function t_pointerscanresult_reader.get_ends_with_offset_list_entry(index: integer): dword;
begin
  Result := f_ends_with_offset_list[index];
end;

procedure t_pointerscanresult_reader.resync_modulelist;
var
  tempmodulelist: TStringList;
  i, j: integer;
begin
  tempmodulelist := TStringList.Create;
  try
    symhandler.get_module_list(tempmodulelist);

    for i := 0 to ModuleList.Count - 1 do
    begin
      j := tempmodulelist.IndexOf(ModuleList[i]);
      if j <> -1 then
        ModuleList.Objects[i] := tempmodulelist.Objects[j]
      else
      begin
        try
          ModuleList.Objects[i] := pointer(symhandler.get_address_from_name(ModuleList[i]));
        except
          ModuleList.Objects[i] := nil;
        end;
      end;
    end;
  finally
    tempmodulelist.Free;
  end;
end;

procedure t_pointerscanresult_reader.save_module_list_to_results(s: TStream);
var
  i: integer;
  x: dword;
begin

  x := ModuleList.Count;
  s.Write(x, sizeof(x));

  for i := 0 to ModuleList.Count - 1 do
  begin

    x := length(ModuleList[i]);
    s.Write(x, sizeof(x));

    s.Write(ModuleList[i][1], x);

    s.WriteQWord(qword(ModuleList.Objects[i]));
  end;
end;

function t_pointerscanresult_reader.InitializeCache(i: qword): boolean;
var
  j: integer;
  actualread: dword;

  wantedoffset: qword;
  offset: qword;
begin
  Result := False;

  if i >= fcount then exit;

  for j := 0 to length(files) - 1 do
  begin
    if in_range_q(i, files[j].startindex, files[j].lastindex) then
    begin
      wantedoffset := int64(sizeOfEntry * (i - files[j].startindex));

      if (wantedoffset mod systeminfo.dwAllocationGranularity) <> 0 then
      begin

        offset := wantedoffset - (wantedoffset mod systeminfo.dwAllocationGranularity);
      end
      else
        offset := wantedoffset;

      {$if FPC_FULLVERSION<30200}
      cachesize := min(files[j].filesize - offset, systeminfo.dwAllocationGranularity * 32);
      {$else}
      cachesize:=min(files[j].filesize-offset, qword(systeminfo.dwAllocationGranularity*32));
      {$endif}
      if cache2 <> nil then
        unmapviewoffile(cache2);

      cache2 := MapViewOfFile(files[j].fm, FILE_MAP_READ, offset shr 32, offset and
        $ffffffff, cachesize);

      cache := pointer(ptruint(cache2) + (wantedoffset - offset));
      cachesize := (cachesize - (wantedoffset - offset)) div sizeofentry;

      Result := cache2 <> nil;

      exit;
    end;
  end;

end;

function t_pointerscanresult_reader.get_module_list_count: integer;
begin
  Result := ModuleList.Count;
end;

function t_pointerscanresult_reader.get_module_base(modulenr: integer): ptrUint;
begin

  if (modulenr >= 0) and (modulenr < ModuleList.Count) then
    Result := ptrUint(ModuleList.Objects[modulenr])
  else
    Result := 0;
end;

procedure t_pointerscanresult_reader.set_module_base(modulenr: integer; new_module_base: ptruint);
begin
  if (modulenr >= 0) and (modulenr < ModuleList.Count) then
    ModuleList.objects[modulenr] := pointer(new_module_base);
end;

function t_pointerscanresult_reader.getModulename(modulenr: integer): string;
begin
  if (modulenr >= 0) and (modulenr < ModuleList.Count) then
    Result := ModuleList[modulenr]
  else
    Result := rs_bugged_list;
end;

function t_pointerscanresult_reader.getPointer(i: uint64): p_pointerscan_result;
var
  cachepos: integer;

  p: PByteArray;
  bit: integer;
  j: integer;
begin
  Result := nil;
  if i >= Count then exit;

  if not InRange(i, cache_start, cache_start + cachesize - 1) then
  begin

    if not InitializeCache(i) then exit;

    cache_start := i;
  end;

  cachepos := i - cache_start;

  if f_compressed_ptr then
  begin
    p := PByteArray(ptrUint(cache) + (cachepos * sizeofentry));

    CopyMemory(compressed_temp_buffer, p, sizeofentry);

    if max_bit_count_module_offset = 32 then
      compressed_pointer_scan_result.moduleoffset := PInteger(compressed_temp_buffer)^
    else
      compressed_pointer_scan_result.moduleoffset := PInt64(compressed_temp_buffer)^;

    bit := max_bit_count_module_offset;

    compressed_pointer_scan_result.modulenr := pdword(@compressed_temp_buffer[bit shr 3])^;
    compressed_pointer_scan_result.modulenr :=
      compressed_pointer_scan_result.modulenr and mask_module_index;

    if compressed_pointer_scan_result.modulenr shr (f_max_bit_count_module_index - 1) = 1 then
    begin

      dword(compressed_pointer_scan_result.modulenr) :=
        dword(compressed_pointer_scan_result.modulenr) or (not mask_module_index);

      if compressed_pointer_scan_result.modulenr <> -1 then
      begin

        compressed_pointer_scan_result.modulenr := -1;
      end;
    end;

    Inc(bit, f_max_bit_count_module_index);

    compressed_pointer_scan_result.offset_count :=
      (pdword(@compressed_temp_buffer[bit shr 3])^ shr (bit and $7)) and mask_level;
    Inc(compressed_pointer_scan_result.offset_count, length(f_ends_with_offset_list));

    Inc(bit, f_max_bit_count_level);

    for j := 0 to length(f_ends_with_offset_list) - 1 do
      compressed_pointer_scan_result.offsets[j] := f_ends_with_offset_list[j];

    for j := length(f_ends_with_offset_list) to compressed_pointer_scan_result.offset_count - 1 do
    begin

      if aligned then
        compressed_pointer_scan_result.offsets[j] :=
          ((pdword(@compressed_temp_buffer[bit shr 3])^ shr (bit and $7)) and mask_offset) shl 2
      else
        compressed_pointer_scan_result.offsets[j] :=
          (pdword(@compressed_temp_buffer[bit shr 3])^ shr (bit and $7)) and mask_offset;

      Inc(bit, f_max_bit_count_offset);
    end;

    Result := compressed_pointer_scan_result;
    f_last_raw_pointer := compressed_temp_buffer;
  end
  else
  begin
    Result := p_pointerscan_result(ptrUint(cache) + (cachepos * sizeofentry));
    f_last_raw_pointer := Result;
  end;
end;

function t_pointerscanresult_reader.getPointer(i: qword;
  var pointsto: ptrUint): p_pointerscan_result;
var
  x: ptruint;
  address, address2: ptrUint;
  j: integer;
begin
  Result := getpointer(i);
  address := 0;
  address2 := 0;

  pointsto := 0;
  if Result.modulenr = -1 then
    address := Result.moduleoffset
  else
  begin
    if Result.modulenr < ModuleList.Count then
    begin
      address := ptruint(ModuleList.objects[Result.modulenr]);
      address := address + Result.moduleoffset;
    end
    else
    begin

      address := $12345678;
    end;

  end;

  for j := Result.offset_count - 1 downto 0 do
  begin
    if readprocessmemory(processhandle, pointer(address), @address2,
      processhandler.pointersize, x) then
      address := address2 + Result.offsets[j]
    else
      exit;
  end;

  pointsto := address;
end;

procedure t_pointerscanresult_reader.getFileList(list: TStrings);
var
  i: integer;
begin
  for i := 0 to length(files) - 1 do
    list.add(files[i].FileName);
end;

constructor t_pointerscanresult_reader.Create(filename: widestring;
  original: t_pointerscanresult_reader = nil);
var
  configfile: TFileStream;
  modulelist_length: integer;
  tempmodulelist: TStringList;
  x: dword;
  i, j: integer;
  temppchar: pchar;
  temppcharmaxlength: dword;

  filenamecount: integer;
  error: boolean;
  a: ptruint;

  fn: widestring;
  filenames: array of widestring;

  fnames: TStringList;

  pscanversion: byte;
begin
  FFilename := filename;
  configfile := TFileStream.Create(filename, fmOpenRead or fmShareDenyWrite);

  if configfile.ReadByte <> $ce then
    raise Exception.Create(rs_psr_corrupted_pointerscan_file);

  pscanversion := configfile.ReadByte;
  if pscanversion > pointerscanfileversion then
    raise Exception.Create(rs_psr_invalid_pointerscan_file_version);

  configfile.ReadBuffer(modulelist_length, sizeof(modulelist_length));
  ModuleList := TStringList.Create;
  tempmodulelist := TStringList.Create;

  temppcharmaxlength := 256;
  getmem(temppchar, temppcharmaxlength);

  if original = nil then
    symhandler.get_module_list(tempmodulelist)
  else
    ModuleList.Assign(original.ModuleList);

  for i := 0 to modulelist_length - 1 do
  begin
    configfile.Read(x, sizeof(x));
    while x >= temppcharmaxlength do
    begin
      temppcharmaxlength := temppcharmaxlength * 2;
      ReallocMem(temppchar, temppcharmaxlength);
    end;

    configfile.Read(temppchar[0], x);
    temppchar[x] := #0;

    a := configfile.ReadQWord;

    if original = nil then
    begin
      j := tempmodulelist.IndexOf(temppchar);
      if j <> -1 then
        ModuleList.Addobject(temppchar, tempmodulelist.Objects[j])
      else
      begin
        a := symhandler.get_address_from_name(temppchar, False, error, nil);
        if not error then
          ModuleList.Addobject(temppchar, pointer(a))
        else
          ModuleList.Add(temppchar);

      end;
    end;
  end;

  configfile.Read(maxlevel, sizeof(maxlevel));

  f_compressed_ptr := configfile.ReadByte = 1;
  if f_compressed_ptr then
  begin
    f_aligned := configFile.ReadByte = 1;
    f_max_bit_count_module_index := configfile.ReadByte;
    f_max_bit_count_module_offset := configfile.ReadByte;
    f_max_bit_count_level := configfile.ReadByte;
    f_max_bit_count_offset := configfile.ReadByte;
    setlength(f_ends_with_offset_list, configfile.ReadByte);
    for i := 0 to length(f_ends_with_offset_list) - 1 do
      f_ends_with_offset_list[i] := configfile.ReadDWord;

    sizeofentry := max_bit_count_module_offset + max_bit_count_module_index +
      max_bit_count_level + max_bit_count_offset * (maxlevel - length(f_ends_with_offset_list));
    sizeofentry := (sizeofentry + 7) div 8;

    mask_module_index := 0;
    for i := 1 to max_bit_count_module_index do
      mask_module_index := (mask_module_index shl 1) or 1;

    for i := 1 to max_bit_count_level do
      mask_level := (mask_level shl 1) or 1;

    for i := 1 to max_bit_count_offset do
      mask_offset := (mask_offset shl 1) or 1;

    getmem(compressed_pointer_scan_result, 16 + 4 * maxlevel);
    getmem(compressed_temp_buffer, sizeofentry + 4);
  end
  else
  begin
    sizeofentry := 16 + (4 * maxlevel);
  end;

  if pscanversion >= 2 then
  begin
    fdid_base_range_scan := configFile.readByte = 1;
    if fdid_base_range_scan then
      foriginal_base_scan_range := configfile.ReadQWord;
  end;

  fnames := TStringList.Create;
  find_all_result_files_for_this_ptr(filename, fnames);

  setlength(filenames, fnames.Count);
  for i := 0 to fnames.Count - 1 do
    filenames[i] := fnames[i];

  fnames.Free;

  setlength(files, length(filenames));
  j := 0;

  for i := 0 to length(filenames) - 1 do
  begin
    try
      if pos(PathDelim, filenames[i]) = 0 then
        fn := ExtractFilePath(filename) + filenames[i]
      else
        fn := filenames[i];

      files[j].filename := fn;

      files[j].f := CreateFileW(pwchar(fn), GENERIC_READ, FILE_SHARE_READ or
        FILE_SHARE_DELETE, nil, OPEN_EXISTING, FILE_FLAG_SEQUENTIAL_SCAN, 0);

      if (files[j].f <> 0) and (files[j].f <> INVALID_HANDLE_VALUE) then
      begin
        files[j].startindex := fcount;

        if not GetFileSizeEx(files[j].f, @files[j].filesize) then
        begin
          OutputDebugString('GetFileSizeEx failed with error: ' + IntToStr(GetLastError));
        end;

        if files[j].filesize > 0 then
        begin
          fcount := fcount + uint64(files[j].filesize div uint64(sizeofentry));
          files[j].lastindex := fcount - 1;

          files[j].fm := CreateFileMapping(files[j].f, nil, PAGE_READONLY, 0, 0, nil);
        end
        else
          files[j].fm := 0;

        if (files[j].fm = 0) then
          closehandle(files[j].f)
        else
          Inc(j);
      end;

    except
    end;
  end;
  setlength(files, j);

  InitializeCache(0);

  freememandnil(temppchar);
  configfile.Free;

  f_can_resume := fileexists(filename + '.resume.config') and
    fileexists(filename + '.resume.scandata') and fileexists(filename + '.resume.queue');

  if length(filenames) = 0 then
    MessageDlg('There was an error loading the results. Check that the path is readable',
      mtError, [mbOK], 0);

end;

procedure t_pointerscanresult_reader.release_files;
var
  i: integer;
begin
  for i := 0 to length(files) - 1 do
    if files[i].f <> 0 then
    begin
      if files[i].fm <> 0 then
        closehandle(files[i].fm);

      closehandle(files[i].f);
    end;
end;

destructor t_pointerscanresult_reader.Destroy;
var
  i: integer;
begin
  if ModuleList <> nil then
    ModuleList.Free;

  if cache2 <> nil then
    UnmapViewOfFile(cache2);

  release_files;

  if compressed_temp_buffer <> nil then
    freememandnil(compressed_temp_buffer);

  if compressed_pointer_scan_result <> nil then
    freememandnil(compressed_pointer_scan_result);

end;

end.
