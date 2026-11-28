unit jniTMemScan;

{$mode delphi}

interface

uses
  Classes, SysUtils, jni, unixporthelper, commonTypeDefs, Math;

procedure initialize_jni_t_mem_scan(env: PJNIEnv);

implementation

uses jniTObject, memscan, Globals;

var
  scan_done_method_id: jmethodID;

type
  t_jni_memscan = class(t_mem_scan)
  private
    procedure cleanup;
  protected
    procedure scan_done; override;
  public
    javaowner: jobject;
    destructor Destroy; override;
  end;

procedure t_jni_memscan.scan_done;
begin
  log('TJniMemscan.ScanDone');

  if javaowner <> nil then
  begin
    MainThreadEnv^.CallVoidMethod(MainThreadEnv, javaowner, scan_done_method_id);
    log('Returned from OnScanDone');
  end;
end;

procedure t_jni_memscan.cleanup;
begin
  log('TJniMemscan.destroy');
  MainThreadEnv^.DeleteGlobalRef(MainThreadEnv, javaowner);
end;

destructor t_jni_memscan.Destroy;
begin
  log('TJniMemscan.destroy');
  if javaowner <> nil then
    TThread.Synchronize(nil, cleanup);

  inherited Destroy;
end;

function t_mem_scan_create(PEnv: PJNIEnv; Obj: JObject; owner: JObject): jlong; cdecl;
var
  ms: t_jni_memscan;
begin
  log('Creating a memscan object');
  ms := t_jni_memscan.Create(nil);

  if penv^.IsSameObject(PEnv, obj, owner) <> 0 then
    log('Weird');

  ms.javaowner := penv^.NewGlobalRef(penv, owner);
  Result := ptruint(ms);
end;

procedure t_mem_scan_new_scan(PEnv: PJNIEnv; Obj: JObject); cdecl;
var
  ms: t_mem_scan;
begin
  log('new scan');
  ms := t_mem_scan(j_object_to_t_object(penv, obj));
  ms.newscan;
end;

function t_mem_scan_get_progress(PEnv: PJNIEnv; Obj: JObject): jint; cdecl;
var
  ms: t_mem_scan;
  total, current: qword;

  p: integer;
begin
  Result := 0;
  p := 0;
  try
    ms := t_mem_scan(j_object_to_t_object(penv, obj));
    if (ms <> nil) then
    begin
      p := 1;
      ms.GetProgress(total, current);
      p := 2;

      if total > 0 then
      begin
        p := 3;
        Result := (current * 100) div total;
        p := 4;

      end;
    end;

    p := 5;
  except
    on e: Exception do
      log('Exception in TMemScan_GetProgress:' + e.message + '  (p=' + IntToStr(p));
  end;
end;

procedure t_mem_scan_next_scan(PEnv: PJNIEnv; Obj: JObject; scan_option: jint;
  roundingtype: jint; sv1: jstring; sv2: jstring; hexadecimal: jboolean;
  binaryasstring: jboolean; unicode: jboolean; casesensitive: jboolean;
  percentage: jboolean; compare_to_saved_scan: jboolean; ssn: jstring); cdecl;
var
  ms: t_jni_memscan;
  scanvalue1, scanvalue2, saved_scan_name: string;
begin
  log('Next scan');
  ms := t_jni_memscan(j_object_to_t_object(penv, obj));

  scanvalue1 := jniGetString(penv, sv1);
  scanvalue2 := jniGetString(penv, sv2);
  saved_scan_name := jniGetString(penv, ssn);

  ms.next_scan(t_scan_option(scan_option), t_rounding_type(roundingtype),
    scanValue1, scanValue2, hexadecimal <> 0, binaryAsString <> 0, unicode <> 0,
    casesensitive <> 0, percentage <> 0, compare_to_saved_scan <> 0, saved_scan_name);
end;

procedure t_mem_scan_first_scan(PEnv: PJNIEnv; Obj: JObject; scan_option: jint;
  variabletype: jint; roundingtype: jint; sv1: jstring; sv2: jstring; pf: jstring;
  startaddress: jlong; stop_address: jlong; fastscanmethod: jint;
  fastscanparameter: jstring; hexadecimal: jboolean; binaryasstring: jboolean;
  unicode: jboolean; casesensitive: jboolean; pagedonly: jboolean; dirtyonly: jboolean;
  noshared: jboolean); cdecl;
var
  ms: t_jni_memscan;
  scanvalue1, scanvalue2, protectionflags: string;
  c: jclass;
begin
  log('First scan');

  c := penv^.FindClass(penv, 'org/debloatengine/TObject');

  if penv^.IsInstanceOf(penv, obj, c) = 0 then
  begin
    log('memscantest: obj<>TObject');
  end;

  penv^.DeleteLocalRef(penv, c);

  ms := t_jni_memscan(j_object_to_t_object(penv, obj));

  Scan_MEM_MAPPED := noshared = 0;
  scan_dirtyonly := dirtyonly <> 0;
  scan_pagedonly := pagedonly <> 0;

  scanvalue1 := jniGetString(penv, sv1);
  scanvalue2 := jniGetString(penv, sv2);
  protectionflags := jniGetString(penv, pf);

  log('scanvalue1=' + scanvalue1);
  log('scanvalue2=' + scanvalue2);
  log('protectionflags=' + protectionflags);

  ms.parse_protectionflags(protectionflags);
  ms.first_scan(t_scan_option(scan_option), t_variable_type(variabletype),
    t_rounding_type(roundingtype), scanvalue1, scanvalue2, startaddress, stop_address,
    hexadecimal <> 0, binaryasstring <> 0, unicode <> 0, casesensitive <> 0,
    t_fast_scan_method(fastscanmethod), jnigetstring(penv, fastscanparameter), nil);
end;

function t_mem_scan_has_done_first_scan(PEnv: PJNIEnv; Obj: JObject): jboolean; cdecl;
var
  ms: t_jni_memscan;
begin
  ms := t_jni_memscan(j_object_to_t_object(penv, obj));
  Result := ifthen(ms.last_scan_type <> st_new_scan, 1, 0);
end;

function t_mem_scan_get_var_type(PEnv: PJNIEnv; Obj: JObject): jint; cdecl;
var
  ms: t_jni_memscan;
begin
  ms := t_jni_memscan(j_object_to_t_object(penv, obj));
  Result := integer(ms.VarType);
end;

function t_mem_scan_get_binary_size(PEnv: PJNIEnv; Obj: JObject): jint; cdecl;
var
  ms: t_jni_memscan;
begin
  ms := t_jni_memscan(j_object_to_t_object(penv, obj));
  Result := ms.Getbinarysize;
end;

const
  methodcount = 8;

var
  jnimethods: array [0..methodcount - 1] of JNINativeMethod = ((Name: 'create';
    signature: '(Lorg/debloatengine/TMemScan;)J'; fnPtr: @t_mem_scan_create), (Name: 'newScan';
    signature: '()V'; fnPtr: @t_mem_scan_new_scan), (Name: 'firstScan';
    signature: '(IIILjava/lang/String;Ljava/lang/String;Ljava/lang/String;JJILjava/lang/String;ZZZZZZZ)V';
    fnPtr: @t_mem_scan_first_scan), (Name: 'nextScan';
    signature: '(IILjava/lang/String;Ljava/lang/String;ZZZZZZLjava/lang/String;)V';
    fnPtr: @t_mem_scan_next_scan), (Name: 'hasDoneFirstScan'; signature: '()Z';
    fnPtr: @t_mem_scan_has_done_first_scan), (Name: 'getVarType'; signature: '()I';
    fnPtr: @t_mem_scan_get_var_type), (Name: 'getProgress'; signature: '()I';
    fnPtr: @t_mem_scan_get_progress), (Name: 'getBinarySize'; signature: '()I';
    fnPtr: @t_mem_scan_get_binary_size));

procedure initialize_jni_t_mem_scan(env: PJNIEnv);
var
  c: jclass;
begin
  log('InitializeJniTMemScan entry');
  c := env^.FindClass(env, 'org/debloatengine/TMemScan');
  env^.RegisterNatives(env, c, @jnimethods[0], methodcount);

  scan_done_method_id := env^.GetMethodID(env, c, 'OnScanDone', '()V');

  log('scanDoneMethodID=' + inttohex(ptruint(scan_done_method_id), 8));
  log('InitializeJniTMemScan exit');
end;

end.
