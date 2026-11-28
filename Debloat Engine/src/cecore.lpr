library cecore;
{$mode DELPHI}

uses
  cthreads,
  Classes,
  jni,
  networkInterfaceApi,
  NewKernelHandler,
  networkInterface,
  SysUtils,
  unixporthelper,
  ProcessHandlerUnit,
  elfsymbols,
  resolve,
  Sockets,
  ProcessList,
  memscan,
  Parsers,
  Globals,
  commonTypeDefs,
  strutils,
  savedscanhandler,
  VirtualQueryExCache,
  foundlisthelper,
  groupscancommandparser,
  CustomTypeHandler,
  SymbolListHandler,
  symbolhandler,
  DotNetTypes,
  DotNetPipe,
  byteinterpreter,
  MemoryRecordUnit,
  jnitfoundlist,
  jniTMemScan,
  jniTObject,
  jniSymbolHandler,
  jniByteInterpreter,
  pointerparser,
  Assemblerunit,
  DisassemblerArm,
  assemblerArm,
  DisassemblerThumb,
  LastDisassembleData,
  autoassembler,
  disassembler,
  jniAddressList,
  jniTDisassembler;

type
  t_main_thread = class(TThread)
  public
    procedure Execute; override;
  end;
var
  MainThread: t_main_thread;

  memscan: t_mem_scan;

  procedure t_main_thread.Execute;
  begin

    curvm^.AttachCurrentThread(curvm, @MainThreadEnv, nil);
    MainThreadID := GetCurrentThreadId;

    while not terminated do
      CheckSynchronize(1000);

    curvm^.DetachCurrentThread(curvm);
  end;

type
  t_test_thread = class(TThread)
  private
    procedure runinmain;
  public
    procedure Execute; override;
  end;

  procedure t_test_thread.runinmain;
  begin
    log(IntToHex(GetThreadID, 8) + ':runinmain:This should be running from the main thread');
  end;

  procedure t_test_thread.Execute;
  begin

    log(IntToHex(GetThreadID, 8) + ':This should run from a separate thread');
    synchronize(runinmain);

    log(IntToHex(GetThreadID, 8) + ':After runinmain');

    FreeOnTerminate := True;
  end;

  procedure Java_org_debloatengine_cecore_f1(PEnv: PJNIEnv; Obj: JObject); cdecl;
  var
    i: integer;
  begin

    log('Java_org_debloatengine_jnitest_cecore_f1 called');

    log('Creating test thread');
    t_test_thread.Create(False);
    log('Thread created');

  end;

  function ce_connect(PEnv: PJNIEnv; Obj: JObject; hname: jstring;
    timeout: integer): jboolean; cdecl;
  var
    c: tce_connection;
    hostname: string;

    t: qword;
  begin
    Result := 0;

    log('CEConnect called');

    hostname := jniGetString(PEnv, hname);
    log('address=' + hostname);

    host := StrToNetAddr(hostname);
    port := ShortHostToNet(52736);

    log('Host=' + inttohex(host.s_addr, 1));
    log('Port=' + inttohex(port, 1));

    c := nil;

    t := GetTickCount64;
    while GetTickCount64 < t + timeout do
    begin
      c := getConnection;
      if c <> nil then break;
      sleep(200);
    end;
    log('c=' + inttohex(ptruint(c), 1));

    if c = nil then
      Result := 0
    else
      Result := 1;
  end;

  function GetProcessList(PEnv: PJNIEnv; Obj: JObject): jobject; cdecl;
  var
    pl: TStringList;
    i: integer;

    cl: jclass;
    arraylist: jobject;
    initmethod: jmethodID;
    addmethod: jmethodID;
    tempstr: jstring;
  begin
    pl := TStringList.Create;

    try
      ProcessList.GetProcessList(pl, False, True);

    except
      on e: Exception do
        log('EXCEPTION:' + e.message);
    end;

    cl := Penv^.FindClass(PEnv, 'java/util/ArrayList');

    initmethod := Penv^.GetMethodID(penv, cl, '<init>', '()V');
    addmethod := Penv^.GetMethodID(penv, cl, 'add', '(Ljava/lang/Object;)Z');
    arraylist := Penv^.NewObject(penv, cl, initmethod);

    for i := 0 to pl.Count - 1 do
    begin
      tempstr := penv^.NewStringUTF(penv, PChar(pl[i]));
      penv^.CallBooleanMethodA(penv, arraylist, addmethod, @tempstr);

      penv^.DeleteLocalRef(penv, tempstr);

    end;

    pl.Free;

    Result := arraylist;
  end;

  function read_pointer(PEnv: PJNIEnv; Obj: JObject; Address: jlong): jlongArray; cdecl;
  var
    res: jlong;
    x: ptruint;
    iscopy: jboolean;

    resarr: PJLong;
  begin
    res := 0;
    Result := penv^.NewLongArray(penv, 2);
    resarr := penv^.GetLongArrayElements(penv, Result, iscopy);

    if readProcessmemory(processhandle, pointer(address), @res, processhandler.pointersize, x) then
    begin
      puint64_array(resarr)[1] := 1;
      puint64_array(resarr)[0] := res;
    end
    else
    begin
      puint64_array(resarr)[1] := 0;
    end;

    penv^.ReleaseLongArrayElements(penv, Result, resarr, 0);
  end;

  function read_memory_into_buffer(PEnv: PJNIEnv; Obj: JObject; baseAddress: jlong;
    buffer: jbyteArray): jboolean; cdecl;
  var
    buffersize: jint;
    iscopy: jboolean;
    pbuf: PJByte;
    x: ptruint;

    test: PByteArray;
    i: integer;
  begin
    Result := 0;

    buffersize := PEnv^.GetArrayLength(penv, buffer);

    iscopy := 0;
    pbuf := penv^.GetByteArrayElements(penv, buffer, iscopy);
    if (pbuf <> nil) then
    begin

      for i := 0 to buffersize - 1 do
        pbytearray(pbuf)[i] := i;

      if ReadProcessMemory(processhandle, pointer(baseaddress), pbuf, buffersize, x) then
        Result := 1;

      penv^.ReleaseByteArrayElements(penv, buffer, pbuf, 0);
    end
    else
    begin

    end;

  end;

  function get_region_info_string(PEnv: PJNIEnv; Obj: JObject; address: jlong): jstring; cdecl;
  var
    mbi: TMemoryBasicInformation;
    mapsline: string;
  begin
    log('GetRegionInfoString');
    Log('1');
    mapsline := '';
    Log('2');
    if get_region_info(processhandle, pointer(address), mbi, sizeof(mbi), mapsline) > 0 then
    begin
      Log('3a');
      log('success');

      if (mapsline = '') then
        mapsline := inttohex(ptruint(mbi.BaseAddress), 8) + ' -> ' + inttohex(
          ptruint(mbi.baseaddress) + mbi.RegionSize, 8);

      if (mbi.Protect = PAGE_NOACCESS) then
        mapsline := 'Not readable: ' + inttohex(ptruint(mbi.BaseAddress), 8) + ' -> ' +
          inttohex(ptruint(mbi.baseaddress) + mbi.RegionSize, 8);

      Result := penv^.NewStringUTF(penv, PChar(mapsline));
    end
    else
    begin
      Log('3b');
      Log('fail');
      Result := penv^.newStringUTF(penv, '----');
    end;

  end;

  procedure set_network_rpm_cache_timeout(PEnv: PJNIEnv; Obj: JObject; timeout: jfloat); cdecl;
  begin
    if timeout > 0 then
      network_rpm_cache_timeout := timeout
    else
      network_rpm_cache_timeout := 0;
  end;

  procedure select_process(PEnv: PJNIEnv; Obj: JObject; pid: jint); cdecl;
  begin
    processhandler.processid := pid;
    processhandler.processhandle := OpenProcess(PROCESS_ALL_ACCESS, False, pid);
    symhandler.reinitialize;

  end;

  function get_selected_process_id(PEnv: PJNIEnv; Obj: JObject): jint; cdecl;
  begin
    Result := processhandler.processid;
  end;

  procedure first_scan(PEnv: PJNIEnv; Obj: JObject; Value: jint); cdecl;
  begin
    log('FirstScan');

    if memscan = nil then
      memscan := t_mem_scan.Create(nil)
    else
      memscan.newscan;

    log('created memscan');
    memscan.first_scan(so_exact_value, vt_dword, rt_truncated, IntToStr(Value),
      '', 0, $ffffffff, False, False, False, False);

  end;

  procedure fetch_symbols(PEnv: PJNIEnv; Obj: JObject; state: jboolean); cdecl;
  begin
    Globals.fetch_symbols := state <> 0;
  end;

  procedure SetTempPath(PEnv: PJNIEnv; Obj: JObject; path: jstring); cdecl;
  var
    _path: string;
  begin
    log('SetTempPath');
    _path := jniGetString(penv, path);
    dontusetempdir := True;
    tempdiralternative := _path;
    tempdir_override := _path;
  end;

  procedure terminate_ce_server(PEnv: PJNIEnv; Obj: JObject); cdecl;
  var
    c: tce_connection;
  begin
    c := getConnection;
    if c <> nil then
      c.terminate_server;
  end;

const
  methodcount = 11;

var
  jnimethods: array [0..methodcount - 1] of
  JNINativeMethod = ((Name: 'CEConnect'; signature: '(Ljava/lang/String;I)Z';
    fnPtr: @ce_connect), (Name: 'GetProcessList'; signature: '()Ljava/util/ArrayList;';
    fnPtr: @GetProcessList), (Name: 'SelectProcess'; signature: '(I)V';
    fnPtr: @select_process), (Name: 'GetSelectedProcessID'; signature: '()I';
    fnPtr: @get_selected_process_id), (Name: 'FetchSymbols'; signature: '(Z)V';
    fnPtr: @fetch_symbols), (Name: 'SetTempPath'; signature: '(Ljava/lang/String;)V';
    fnPtr: @SetTempPath), (Name: 'SetNetworkRPMCacheTimeout'; signature: '(F)V';
    fnPtr: @set_network_rpm_cache_timeout), (Name: 'ReadPointer'; signature: '(J)[J';
    fnPtr: @read_pointer), (Name: 'ReadMemoryIntoBuffer'; signature: '(J[B)Z';
    fnPtr: @read_memory_into_buffer), (Name: 'GetRegionInfoString';
    signature: '(J)Ljava/lang/String;'; fnPtr: @get_region_info_string), (Name: 'TerminateCEServer';
    signature: '()V'; fnPtr: @terminate_ce_server));

  function JNI_OnLoad(vm: PJavaVM; reserved: pointer): jint; cdecl;
  var
    env: PJNIEnv;
    c: JClass;
    pname: string;
  begin
    curVM := vm;

    if (vm^.GetEnv(vm, @env, JNI_VERSION_1_6) <> JNI_OK) then
      Result := -1
    else
    begin
      initialize_network_interface;

      log('Creating main thread');
      MainThread := t_main_thread.Create(False);

      c := env^.FindClass(env, 'org/debloatengine/cecore');
      env^.RegisterNatives(env, c, @jnimethods[0], methodcount);
      env^.DeleteLocalRef(env, c);

      initialize_jni_t_object(env);
      initialize_jni_t_mem_scan(env);
      initialize_jni_t_found_list(env);
      initialize_jni_symbol_handler(env);
      initialize_jni_byte_interpreter(env);
      initialize_jni_address_list(env);
      InitializeJniTDisassembler(env);

      Result := JNI_VERSION_1_6;
    end;
  end;

  procedure JNI_OnUnload(vm: PJavaVM; reserved: pointer); cdecl;
  begin

    Log('Goodbye');
    if memscan <> nil then
      FreeAndNil(memscan);

    if MainThread <> nil then
    begin
      MainThread.Terminate;
      MainThread.WaitFor;
      FreeAndNil(MainThread);
    end;

  end;

exports Java_org_debloatengine_cecore_f1;
exports JNI_OnLoad;
exports JNI_OnUnload;

begin
  Log('CECORE entry point executing');
  Log('calling symhandlerInitialize');
  symhandler_initialize;
  Log('Returned from symhandlerInitialize');

end.
