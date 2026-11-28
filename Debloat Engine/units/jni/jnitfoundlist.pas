unit jnitfoundlist;

{$mode delphi}

interface

uses
  Classes, SysUtils, jni;

procedure initialize_jni_t_found_list(env: PJNIEnv);

implementation

uses unixporthelper, jniTObject, foundlisthelper, memscan, symbolhandler, Math;

function t_found_list_initialize(PEnv: PJNIEnv; Obj: JObject): jlong; cdecl;
var
  fl: t_found_list;
begin
  Result := 0;

  log('TFoundList_initialize');
  fl := t_found_list(j_object_to_t_object(penv, obj));

  if fl <> nil then
  begin
    try
      Result := fl.Initialize;
    except
      on e: Exception do
      begin
        log(e.Message);
      end;
    end;
  end
  else
    log('fl is nil');

end;

procedure t_found_list_deinitialize(PEnv: PJNIEnv; Obj: JObject); cdecl;
var
  fl: t_found_list;
begin
  fl := t_found_list(j_object_to_t_object(penv, obj));
  fl.Deinitialize;
end;

procedure t_found_list_refetch_value_list(PEnv: PJNIEnv; Obj: JObject); cdecl;
var
  fl: t_found_list;
begin
  fl := t_found_list(j_object_to_t_object(penv, obj));
  fl.refetch_value_list;
end;

function t_found_list_get_count(PEnv: PJNIEnv; Obj: JObject): jlong; cdecl;
var
  extra: dword;
  Value: string;
begin
  Result := t_found_list(j_object_to_t_object(penv, obj)).Count;
end;

function t_found_list_in_module(PEnv: PJNIEnv; Obj: JObject; index: jint): jboolean; cdecl;
begin
  if t_found_list(j_object_to_t_object(penv, obj)).in_module(index) then
    Result := 1
  else
    Result := 0;
end;

function t_found_list_get_address(PEnv: PJNIEnv; Obj: JObject; index: jint): jlong; cdecl;
begin
  Result := t_found_list(j_object_to_t_object(penv, obj)).GetAddress(index);
end;

function t_found_list_get_address_string(PEnv: PJNIEnv; Obj: JObject; index: jint): jstring; cdecl;
var
  fl: t_found_list;
  address: ptruint;
  r: string;
begin
  fl := t_found_list(j_object_to_t_object(penv, obj));
  address := fl.GetAddress(index);

  r := symhandler.get_name_from_address(address);
  Result := penv^.NewStringUTF(penv, PChar(r));
end;

function t_found_list_get_var_type(PEnv: PJNIEnv; Obj: JObject): jint; cdecl;
begin
  Result := integer(t_found_list(j_object_to_t_object(penv, obj)).vartype);
end;

function t_found_list_get_var_length(PEnv: PJNIEnv; Obj: JObject): jint; cdecl;
begin
  Result := t_found_list(j_object_to_t_object(penv, obj)).GetVarLength;
end;

function t_found_list_is_unicode(PEnv: PJNIEnv; Obj: JObject): jboolean; cdecl;
begin
  Result := ifthen(t_found_list(j_object_to_t_object(penv, obj)).isUnicode, 1, 0);
end;

function t_found_list_get_value(PEnv: PJNIEnv; Obj: JObject; index: jint): jstring; cdecl;
var
  s: string;
  extra: dword;
  a: ptruint;
begin
  a := t_found_list(j_object_to_t_object(penv, obj)).GetAddress(index, extra, s);

  Result := penv^.NewStringUTF(penv, PChar(s));
end;

function t_found_list_create(PEnv: PJNIEnv; Obj: JObject; ownerms: JObject): jlong; cdecl;
var
  ms: t_mem_scan;
  fl: t_found_list;
begin
  log('Creating a foundlist object');
  ms := t_mem_scan(j_object_to_t_object(penv, ownerms));

  if (ms <> nil) then
    log('ms.ScanResultFolder=' + ms.scanresult_folder)
  else
    log('ms = nil');

  fl := t_found_list.Create(nil, ms);

  Result := ptrint(fl);
end;

const
  methodcount = 12;

var
  jnimethods: array [0..methodcount - 1] of JNINativeMethod = ((Name: 'create';
    signature: '(Lorg/debloatengine/TMemScan;)J'; fnPtr: @t_found_list_create), (Name: 'initialize';
    signature: '()J'; fnPtr: @t_found_list_initialize), (Name: 'deinitialize';
    signature: '()V'; fnPtr: @t_found_list_deinitialize), (Name: 'getCount';
    signature: '()J'; fnPtr: @t_found_list_get_count), (Name: 'getAddress';
    signature: '(I)J'; fnPtr: @t_found_list_get_address), (Name: 'getAddressString';
    signature: '(I)Ljava/lang/String;'; fnPtr: @t_found_list_get_address_string), (Name: 'getValue';
    signature: '(I)Ljava/lang/String;'; fnPtr: @t_found_list_get_value), (Name: 'getVarType';
    signature: '()I'; fnPtr: @t_found_list_get_var_type), (Name: 'getVarLength';
    signature: '()I'; fnPtr: @t_found_list_get_var_length), (Name: 'isUnicode';
    signature: '()Z'; fnPtr: @t_found_list_is_unicode), (Name: 'inModule';
    signature: '(I)Z'; fnPtr: @t_found_list_in_module), (Name: 'refetchValueList';
    signature: '()V'; fnPtr: @t_found_list_refetch_value_list));

procedure initialize_jni_t_found_list(env: PJNIEnv);
var
  c: jclass;
begin
  log('InitializeJniTFoundList entry');
  c := env^.FindClass(env, 'org/debloatengine/TFoundList');
  env^.RegisterNatives(env, c, @jnimethods[0], methodcount);

  log('InitializeJniTFoundList exit');
end;

end.
