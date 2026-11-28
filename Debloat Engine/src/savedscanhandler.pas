unit savedscanhandler;

{$MODE Delphi}

interface

{$ifdef darwin}
uses macport, LCLIntf,classes,sysutils,syncobjs, CEFuncProc, CustomTypeHandler, commonTypeDefs;
{$endif}

{$ifdef windows}
uses windows, LCLIntf,classes,sysutils,syncobjs, CEFuncProc, CustomTypeHandler, commonTypeDefs;

{$define customtypeimplemented}

{$endif}

{$ifdef jni}
uses Classes,sysutils,syncobjs,unixporthelper, CustomTypeHandler, commonTypeDefs;

{$endif}

type
  t_saved_scantype = (fs_advanced, fs_addresslist);

type

  e_saved_scan_exception = class(Exception);
  e_saved_scan_exception_bad = class(Exception);

  t_saved_scan_handler = class
  private
    saved_scanmemory_fs: TFileStream;
    saved_scanaddress_fs: TFileStream;
    saved_scantype: t_saved_scantype;

    maxaddresslistcount: integer;
    currentaddresslistcount: integer;
    addresslistmemory: pointer;
    addresslistoffset: qword;
    saved_scanmemory: pointer;

    maxnumberofregions: integer;
    scandir: string;
    savedresultsname: string;

    saved_scanaddress_size_without_header: qword;
    saved_scanaddress_count_all, saved_scanaddress_count_normal: qword;

    last_address_accessed: record
      address: ptruint;
      index: integer;
      end;

    currentRegion: integer;
    current_sub_region: QWORD;
    Deinitialized: boolean;

    reinitialize_later: boolean;
    reinitialize_timeout: qword;

    procedure cleanup;
    function load_if_not_loaded_region(p: pointer): pointer;

    procedure load_next_chunk(valuetype: t_variable_type);
    procedure load_memory_for_current_chunk(valuetype: t_variable_type; ct: t_custom_type);
    procedure load_current_region_memory;
    procedure initialize_scan_handler;
  public
    last_fail: integer;
    allow_random_access: boolean;
    allow_not_found: boolean;

    memscan: TObject;
    function getpointertoaddress(address: ptruint; valuetype: t_variable_type;
      ct: t_custom_type; recallifneeded: boolean = True): pointer;
    function get_string_from_address(address: ptruint; out r: string;
      Hexadecimal: boolean = False; Signed: boolean = False; all_vt: t_variable_type = vt_all;
      all_custom_type: t_custom_type = nil): boolean;

    procedure deinitialize;
    procedure reinitialize;

    property Name: string read savedresultsname;

    constructor Create(scandir: string; savedresultsname: string;
      reinitialize_later_on_failure: boolean = False);
    destructor Destroy; override;
  end;

implementation

uses Math, globals, memscan, lua, lauxlib, lualib, LuaClass, LuaObject,
  LuaHandler, byteinterpreter;

resourcestring
  rs_maxaddresslistcount_is0_means_the_addresslist_is_bad =
    'maxaddresslistcount is 0 (Means: the addresslist is bad)';
  rs_failure_in_finding_in_the_previous_scan_results =
    'Failure in finding %s in the previous scan results';
  rs_invalid_order_of_calling_getpointertoaddress = 'Invalid order of calling getpointertoaddress';
  rs_failure_in_finding_in_the_first_scan_results =
    'Failure in finding %s in the first scan results';
  rs_no_first_scan_data_files_found = 'No first scan data files found';

type
  t_arr_memory_region = array [0..0] of TMemoryRegion;

function t_saved_scan_handler.load_if_not_loaded_region(p: pointer): pointer;
var
  index: integer;
  base: pointer;
begin
  Result := p;

end;

procedure t_saved_scan_handler.load_current_region_memory;
var
  pm: ^t_arr_memory_region;
begin
  pm := addresslistmemory;

  saved_scanmemory_fs.position := ptruint(pm^[currentRegion].startaddress) + current_sub_region;
  saved_scanmemory_fs.readbuffer(saved_scanmemory^,
    integer(min(qword(buffersize + 64), qword(pm^[currentRegion].memorysize - current_sub_region))));

end;

procedure t_saved_scan_handler.load_memory_for_current_chunk(valuetype: t_variable_type;
  ct: t_custom_type);
var
  addressliststart: qword;
  index: qword;
  i: integer;
  varsize: integer;
begin
  if valuetype <> vt_all then
  begin

    addressliststart := (saved_scanaddress_fs.Position) - currentaddresslistcount * sizeof(ptruint);
    index := (addressliststart - 7) div sizeof(ptruint);
  end
  else
  begin
    addressliststart := (saved_scanaddress_fs.Position) - currentaddresslistcount *
      sizeof(t_bit_address);
    index := (addressliststart - 7) div sizeof(t_bit_address);
  end;

  varsize := 1;

  case valuetype of
    vt_byte: varsize := 1;
    vt_word: varsize := 2;
    vt_dword, vt_single: varsize := 4;
    vt_double, vtQword: varsize := 8;
    vt_all:
    begin
      varsize := 8;
      {$ifdef customtypeimplemented}
      if vt_custom in scan_all_types then
        varsize:=max(varsize, max_custom_type_size);
      {$endif}
    end;

    {$ifdef customtypeimplemented}
    vt_custom: varsize:= ct.bytesize;
    {$endif}
  end;

  saved_scanmemory_fs.Position := index * varsize;
  saved_scanmemory_fs.ReadBuffer(saved_scanmemory^, currentaddresslistcount * varsize);
end;

procedure t_saved_scan_handler.load_next_chunk(valuetype: t_variable_type);
begin

  if valuetype <> vt_all then
  begin

    currentaddresslistcount := min(maxaddresslistcount,
      (saved_scanaddress_fs.size - saved_scanaddress_fs.Position) div sizeof(ptruint));

    if addresslistmemory = nil then
      getmem(addresslistmemory, maxaddresslistcount * sizeof(ptruint));

    saved_scanaddress_fs.ReadBuffer(addresslistmemory^, currentaddresslistcount * sizeof(ptruint));
  end
  else
  begin
    currentaddresslistcount := min(maxaddresslistcount,
      (saved_scanaddress_fs.size - saved_scanaddress_fs.Position) div sizeof(t_bit_address));

    if addresslistmemory = nil then
      getmem(addresslistmemory, maxaddresslistcount * sizeof(t_bit_address));

    saved_scanaddress_fs.ReadBuffer(addresslistmemory^,
      currentaddresslistcount * sizeof(t_bit_address));
  end;

  if currentaddresslistcount = 0 then
  begin
    raise e_saved_scan_exception.Create(rs_maxaddresslistcount_is0_means_the_addresslist_is_bad +
      ' (savedscanaddressfs.size=' + IntToStr(saved_scanaddress_fs.size) + ')');
  end;

  last_address_accessed.index := 0;
end;

function t_saved_scan_handler.get_string_from_address(address: ptruint;
  out r: string; Hexadecimal: boolean = False; Signed: boolean = False;
  all_vt: t_variable_type = vt_all; all_custom_type: t_custom_type = nil): boolean;
var
  p: pointer;
  ms: t_mem_scan;

  vtype: t_variable_type;
  ct: t_custom_type;
begin
  Result := False;
  if memscan = nil then exit;

  ms := t_mem_scan(memscan);

  p := getpointertoaddress(address, ms.VarType, ms.Customtype);
  if p <> nil then
  begin
    if ms.vartype = vt_all then
    begin
      vtype := all_vt;
      ct := all_custom_type;
    end
    else
    begin
      if all_vt = vt_all then
      begin
        vtype := ms.VariableType;
        ct := ms.Customtype;
      end
      else
      begin
        vtype := all_vt;
        ct := all_custom_type;
      end;
    end;

    r := read_and_parse_pointer(address, p, vtype, ct, hexadecimal, Signed);
    Result := True;
  end;
end;

function t_saved_scan_handler.getpointertoaddress(address: ptruint; valuetype: t_variable_type;
  ct: t_custom_type; recallifneeded: boolean = True): pointer;
var
  i, j: integer;
  pm: ^t_arr_memory_region;
  pa: PptruintArray;
  pab: p_bit_address_array;
  p: pbyte;
  p1: PByteArray;
  p2: PWordArray absolute p1;
  p3: PDwordArray absolute p1;
  p4: p_single_array absolute p1;
  p5: PDoubleArray absolute p1;
  p6: pint64_array absolute p1;

  First, last: integer;

  pivot: integer;
begin
  Result := nil;
  last_fail := 0;

  if Deinitialized then
  begin
    if reinitialize_later and (gettickcount64 > reinitialize_timeout) then
    begin
      try
        reinitialize;

        reinitialize_later := False;
        deinitialized := False;
      except
        deinitialized := True;
        reinitialize_later := True;
        reinitialize_timeout := GetTickCount64 + 1000;
        last_fail := 1;
        exit;
      end;

    end
    else
    begin
      last_fail := 1;
      exit;
    end;
  end;

  if allow_random_access then
  begin
    last_address_accessed.address := 0;
    last_address_accessed.index := 0;
  end;

  if saved_scantype = fs_advanced then
  begin

    pm := addresslistmemory;

    if allow_random_access and (currentregion >= 0) and
      (address < pm^[currentregion].baseaddress + current_sub_region) then
    begin
      currentRegion := -1;
      current_sub_region := 0;
    end;

    if (currentRegion = -1) or (address > pm^[currentregion].baseaddress + pm^
      [currentregion].memorysize) or (address > pm^[currentregion].baseaddress +
      current_sub_region + buffersize) then
    begin

      if (currentRegion = -1) or (address > pm^[currentregion].baseaddress + pm^
        [currentregion].memorysize) then
        Inc(currentRegion);

      while (address > pm[currentregion].baseaddress + pm^[currentregion].memorysize) and
        (currentregion < maxnumberofregions) do
        Inc(currentRegion);

      if currentregion >= maxnumberofregions then
      begin
        if not allow_not_found then
          raise e_saved_scan_exception.Create(
            Format(rs_failure_in_finding_in_the_previous_scan_results, [inttohex(address, 8)]))
        else
        begin
          last_fail := 2;
          exit;
        end;
      end;

      current_sub_region := address - pm^[currentregion].baseaddress;

      load_current_region_memory;
    end;

    Result := pointer(ptruint(saved_scanmemory) +
      (address - (pm^[currentregion].baseaddress + current_sub_region)));
    exit;

  end
  else
  begin

    if addresslistmemory = nil then
    begin

      case valuetype of

        vt_byte: maxaddresslistcount := 20 * 4096 div 1;
        vt_word: maxaddresslistcount := 20 * 4096 div 2;
        vt_dword, vt_single: maxaddresslistcount := 20 * 4096 div 4;
        vt_double, vtQword: maxaddresslistcount := 20 * 4096 div 8;

        vt_all:
        begin
          maxaddresslistcount := 8;
          {$ifdef customtypeimplemented}
          if vt_custom in scan_all_types then
            maxaddresslistcount:=max(maxaddresslistcount, max_custom_type_size);
          {$endif}

          if maxaddresslistcount > 20 * 4096 then
          begin
            ReAllocMem(saved_scanmemory, maxaddresslistcount);
            maxaddresslistcount := 1;
          end
          else
            maxaddresslistcount := 20 * 4096 div maxaddresslistcount;

        end
          {$ifdef customtypeimplemented}
;

        vt_custom:
        begin
          maxaddresslistcount:=ct.bytesize;
          if maxaddresslistcount>20*4096 then
          begin
            ReAllocMem(saved_scanmemory, maxaddresslistcount);
            maxaddresslistcount:=1
          end
          else
            maxaddresslistcount:=20*4096 div maxaddresslistcount;

        end
          {$endif}

        else
          maxaddresslistcount := 1;
      end;

      load_next_chunk(valuetype);
      load_memory_for_current_chunk(valuetype, ct);
    end;

    pa := addresslistmemory;
    pab := addresslistmemory;
    p1 := saved_scanmemory;

    if (valuetype <> vt_all) then
    begin

      if pa[0] > address then
      begin
        if allow_random_access then
        begin

          if not recallifneeded then
          begin
            last_fail := 3;
            exit;
          end;

          initialize_scan_handler;
          exit(getpointertoaddress(address, valuetype, ct, False));
        end
        else
          raise e_saved_scan_exception.Create(rs_invalid_order_of_calling_getpointertoaddress);
      end;

      if pa[currentaddresslistcount - 1] < address then
      begin
        while pa[currentaddresslistcount - 1] < address do
        begin
          try
            load_next_chunk(valuetype);
          except
            on e: Exception do
            begin
              if allow_random_access then
              begin
                if not recallifneeded then
                begin
                  last_fail := 4;
                  exit;
                end;

                initialize_scan_handler;
                exit(getpointertoaddress(address, valuetype, ct, False));
              end
              else
                raise e_saved_scan_exception.Create(e.message);
            end;
          end;
        end;

        load_memory_for_current_chunk(valuetype, ct);
      end;

      j := currentaddresslistcount;

      First := last_address_accessed.index;

      last := j - 1;

      while (First <= Last) do
      begin

        Pivot := (First + Last) div 2;

        if address = pa[pivot] then
        begin

          case valuetype of
            vt_byte: Result := @p1[pivot];
            vt_word: Result := @p2[pivot];
            vt_dword: Result := @p3[pivot];
            vt_single: Result := @p4[pivot];
            vt_double: Result := @p5[pivot];
            vtQword: Result := @p6[pivot];
            {$ifdef customtypeimplemented}
            vt_custom: result:=@p1[pivot*ct.bytesize]
            {$endif}
          end;
          last_address_accessed.address := address;
          last_address_accessed.index := pivot;
          exit;
        end

        else if pa[pivot] > address then
          Last := Pivot - 1

        else
          First := Pivot + 1;
      end;

      if not allow_not_found then
        raise e_saved_scan_exception.Create(Format(rs_failure_in_finding_in_the_first_scan_results,
          [inttohex(address, 8)]));
    end
    else
    begin

      if pab[0].address > address then
      begin
        if allow_random_access then
        begin

          if not recallifneeded then
          begin
            last_fail := 5;
            exit;
          end;

          initialize_scan_handler;
          exit(getpointertoaddress(address, valuetype, ct, False));
        end
        else
          raise e_saved_scan_exception_bad.Create(rs_invalid_order_of_calling_getpointertoaddress);
      end;

      if pab[currentaddresslistcount - 1].address < address then
      begin
        while pab[currentaddresslistcount - 1].address < address do
        try
          load_next_chunk(valuetype);
        except
          on e: Exception do
          begin
            if allow_random_access then
            begin
              if not recallifneeded then
              begin
                last_fail := 6;
                exit;
              end;

              initialize_scan_handler;
              exit(getpointertoaddress(address, valuetype, ct, False));
            end
            else
              raise e_saved_scan_exception_bad.Create(e.message);
          end;
        end;

        load_memory_for_current_chunk(valuetype, ct);
      end;

      j := currentaddresslistcount;

      First := last_address_accessed.index;
      last := j - 1;

      while (First <= Last) do
      begin

        Pivot := (First + Last) div 2;

        if address = pab[pivot].address then
        begin

          {$ifdef customtypeimplemented}
          if vt_custom in scan_all_types then
            result:=@p1[pivot*max(8, max_custom_type_size)]
          else
          {$endif}
          Result := @p6[pivot];

          last_address_accessed.address := address;
          last_address_accessed.index := pivot;
          exit;
        end

        else if pab[pivot].address > address then
          Last := Pivot - 1

        else
          First := Pivot + 1;
      end;

    end;

  end;

  if not allow_not_found then
    raise e_saved_scan_exception_bad.Create(
      Format(rs_failure_in_finding_in_the_previous_scan_results, [inttohex(address, 8)]));

end;

procedure t_saved_scan_handler.initialize_scan_handler;
var
  datatype: string[6];
  pm: ^t_arr_memory_region;
  i: integer;
  p: ptrUint;

  maxregionsize: integer;
begin
  Log('TSavedScanHandler.InitializeScanHandler');
  cleanup;
  maxregionsize := 20 * 4096;
  try
    try
      saved_scanaddress_fs := tfilestream.Create(scandir + 'ADDRESSES.' + savedresultsname,
        fmopenread or fmsharedenynone);
    except
      raise e_saved_scan_exception.Create(rs_no_first_scan_data_files_found);
    end;
    saved_scanaddress_fs.ReadBuffer(datatype, 7);

    if datatype = 'REGION' then
    begin
      saved_scantype := fs_advanced;
      maxnumberofregions := (saved_scanaddress_fs.Size - 7) div sizeof(TMemoryRegion);

      getmem(addresslistmemory, (saved_scanaddress_fs.Size - 7));
      saved_scanaddress_fs.ReadBuffer(addresslistmemory^, (saved_scanaddress_fs.Size - 7));

      pm := addresslistmemory;

      p := 0;
      for i := 0 to maxnumberofregions - 1 do
      begin
        maxregionsize := max(maxregionsize,
          integer(min(qword(buffersize + 64 + max_custom_type_size), qword(pm^[i].memorysize))));
        pm[i].startaddress := pointer(p);
        Inc(p, pm[i].MemorySize);
      end;

      currentRegion := -1;
      current_sub_region := 0;
    end
    else
    begin
      saved_scantype := fs_addresslist;
      saved_scanaddress_size_without_header := (saved_scanaddress_fs.Size - 7);
      saved_scanaddress_count_normal := saved_scanaddress_size_without_header div sizeof(ptruint);
      saved_scanaddress_count_all := saved_scanaddress_size_without_header div sizeof(t_bit_address);

    end;

    try
      saved_scanmemory_fs := Tfilestream.Create(scandir + 'MEMORY.' + savedresultsname, fmOpenRead or
        fmsharedenynone);
      getmem(saved_scanmemory, maxregionsize + 512);
    except
      raise e_saved_scan_exception.Create(rs_no_first_scan_data_files_found);
    end;

    deinitialized := False;

  except
    on e: Exception do
    begin

      log('Error during TSavedScanHandler.InitializeScanHandler:' + e.Message);
      cleanup;
      raise e_saved_scan_exception.Create(e.Message);
    end;
  end;
end;

constructor t_saved_scan_handler.Create(scandir: string; savedresultsname: string;
  reinitialize_later_on_failure: boolean = False);
begin
  inherited Create;

  Log('TSavedScanHandler.create(''' + scandir + ''',''' + savedresultsname + '''');
  if savedresultsname = '' then
    savedresultsname := 'TMP';

  self.scandir := scandir;
  self.savedresultsname := savedresultsname;

  try
    initialize_scan_handler;
  except
    on e: Exception do
    begin
      if reinitialize_later_on_failure then
      begin
        Deinitialized := True;
        reinitialize_later := True;
        reinitialize_timeout := gettickcount64 + 1000;
      end
      else
        raise;
    end;
  end;
end;

destructor t_saved_scan_handler.Destroy;
begin
  cleanup;
  inherited Destroy;
end;

procedure t_saved_scan_handler.cleanup;
begin
  if saved_scanmemory <> nil then
  begin
    freememandnil(saved_scanmemory);

  end;

  if addresslistmemory <> nil then
  begin
    freememandnil(addresslistmemory);

  end;

  if saved_scanaddress_fs <> nil then
    FreeAndNil(saved_scanaddress_fs);

  if saved_scanmemory_fs <> nil then
    FreeAndNil(saved_scanmemory_fs);
end;

procedure t_saved_scan_handler.deinitialize;
begin
  cleanup;
  Deinitialized := True;
  reinitialize_later := False;
end;

procedure t_saved_scan_handler.reinitialize;
begin
  initialize_scan_handler;
  deinitialized := False;
end;

function savedscanhandler_get_string_from_address(L: PLua_State): integer; cdecl;
var
  address: ptruint;
  ssh: t_saved_scan_handler;
  r: string;
  hexadecimal, signed: boolean;
begin
  Result := 0;
  ssh := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    try
      address := lua_toaddress(L, 1);
    except
      on e: Exception do
      begin
        lua_pushnil(L);
        lua_pushstring(L, e.Message);
        exit(2);
      end;
    end;

    if lua_Gettop(L) >= 2 then
      hexadecimal := lua_toboolean(L, 2)
    else
      hexadecimal := False;

    if lua_get_property(L) >= 3 then
      signed := lua_toboolean(L, 3)
    else
      signed := False;

    if ssh.get_string_from_address(address, r, hexadecimal, signed) then
      lua_pushstring(L, r)
    else
      lua_pushnil(L);

    Result := 1;
  end;
end;

procedure savedscanhandler_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getStringFromAddress',
    savedscanhandler_get_string_from_address);
end;

initialization
  luaclass_register(t_saved_scan_handler, savedscanhandler_add_meta_data);

end.
