unit jniAddressList;

{$mode delphi}{$H+}

interface

uses
  Classes, SysUtils, jni;

procedure initialize_jni_address_list(env: PJNIEnv);

implementation

uses MemoryRecordUnit, unixporthelper, commonTypeDefs, syncobjs, Math;

type
  t_address_list_freezer = class(TThread)
  private
  public
    procedure Execute; override;
  end;

var
  addresslist: TList = nil;
  address_list_cs: TCriticalsection;

  address_list_entry_class: jclass;
  address_list_entry_init_method: jmethodID;
  description_fieldid: JFieldID;
  vartype_fieldid: JFieldID;
  address_string_fieldid: JFieldID;
  address_fieldid: JFieldID;
  offsets_fieldid: JFieldID;
  index_fieldid: JFieldID;
  active_fieldid: jfieldID;

  is_unicode_fieldid: jfieldID;
  size_fieldid: jFieldid;

  freeze_interval: integer;
  freezerthread: t_address_list_freezer;

procedure t_address_list_freezer.Execute;
var
  i: integer;
  r: t_memory_record;
begin
  while not terminated do
  begin
    address_list_cs.enter;
    try
      for i := 0 to addresslist.Count - 1 do
      begin
        r := t_memory_record(addresslist[i]);
        if (r.Active) then
          r.apply_freeze;
      end;
    finally
      address_list_cs.Leave;
    end;
    sleep(freeze_interval);
  end;
end;

function addresslist_get_count(PEnv: PJNIEnv; Obj: JObject): jint; cdecl;
begin

  if (addresslist <> nil) then
    Result := addresslist.Count
  else
  begin
    Result := 0;
    log('addresslist=nil');
  end;
end;

function addresslist_set_active(PEnv: PJNIEnv; Obj: JObject; index: jint;
  state: jboolean): jboolean; cdecl;
var
  r: t_memory_record;
begin
  log('addresslist_setActive');
  if (index >= 0) and (index < addresslist.Count) then
  begin
    r := t_memory_record(addresslist[index]);
    r.Active := state = 1;

    Result := ifthen(r.Active, 1, 0);

    if r.Active and (freezerthread = nil) then
      freezerthread := t_address_list_freezer.Create(False);
  end;
end;

function addresslist_set_freeze_timer(PEnv: PJNIEnv; Obj: JObject; interval: jint): jobject; cdecl;
begin
  log('Setting freeze interval to ' + IntToStr(interval));
  freeze_interval := interval;
end;

procedure addresslist_set_entry_value(PEnv: PJNIEnv; Obj: JObject; index: jint;
  Value: jstring); cdecl;
var
  r: t_memory_record;
begin
  if (index >= 0) and (index < addresslist.Count) then
  begin
    r := t_memory_record(addresslist[index]);
    try
      r.Value := jniGetString(penv, Value);
    except
      log('addresslist_setEntryValue: Error trying to set value');
    end;
  end;
end;

function addresslist_get_entry_value(PEnv: PJNIEnv; Obj: JObject; index: jint): jstring; cdecl;
var
  r: t_memory_record;
  v: string;
begin
  if (index >= 0) and (index < addresslist.Count) then
  begin
    r := t_memory_record(addresslist[index]);
    v := r.Value;
    Result := penv^.NewStringUTF(penv, PChar(v));
  end;
end;

function addresslist_get_entry(PEnv: PJNIEnv; Obj: JObject; index: jint): jobject; cdecl;
var
  i: integer;
  r: t_memory_record;
  descriptionstring, addressString: jstring;

  offsetsarr: jintArray;
  offsets: Pjint;
  iscopy: jboolean;
begin
  Result := nil;

  if (index >= 0) and (index < addresslist.Count) then
  begin
    r := t_memory_record(addresslist[index]);
    Result := penv^.NewObject(penv, address_list_entry_class, address_list_entry_init_method);

    descriptionstring := penv^.NewStringUTF(penv, PChar(r.Description));

    penv^.SetObjectField(penv, Result, description_fieldid, descriptionstring);

    addressString := penv^.NewStringUTF(penv, PChar(r.interpretableaddress));

    penv^.SetObjectField(penv, Result, address_string_fieldid, addressString);

    penv^.SetLongField(penv, Result, address_fieldid, r.get_real_address);
    penv^.SetIntField(penv, Result, vartype_fieldid, integer(r.VarType));
    penv^.SetIntField(penv, Result, index_fieldid, index);
    penv^.SetBooleanField(penv, Result, active_fieldid, ifthen(r.active, 1, 0));

    offsetsarr := penv^.NewIntArray(penv, r.offset_count);
    offsets := penv^.GetIntArrayElements(penv, offsetsarr, iscopy);

    for i := 0 to r.offset_count - 1 do
      PIntegerArray(offsets)[i] := r.offsets[i].offset;

    penv^.ReleaseIntArrayElements(penv, offsetsarr, offsets, 0);

    penv^.SetObjectField(penv, Result, offsets_fieldid, offsetsarr);

    if r.vartype = vtString then
    begin
      penv^.SetIntField(penv, Result, size_fieldid, r.Extra.stringData.length);
      penv^.SetBooleanField(penv, Result, is_unicode_fieldid,
        ifthen(r.extra.stringData.unicode, 1, 0));
    end;

    if r.vartype = vt_byte_array then
      penv^.SetIntField(penv, Result, size_fieldid, r.Extra.byteData.bytelength);

  end;
end;

procedure addresslist_set_entry(PEnv: PJNIEnv; Obj: JObject; index: jint; entry: JObject) cdecl;
type
  TJintArray = array[0..1000] of jint;
type
  PJintArray = ^TJintArray;
var
  r: t_memory_record;
  descriptionstring, addressString: jstring;

  l: jint;
  offsetlist: PJintArray;
  offsets: jintArray;
  iscopy: jboolean;

  i: integer;
begin

  if (index < 0) or (index >= addresslist.Count) then
  begin
    log('index (' + IntToStr(index) + ') is outside bounds');
    exit;
  end;

  r := t_memory_record(addresslist[index]);

  descriptionstring := penv^.GetObjectField(penv, entry, description_fieldid);
  if (descriptionstring <> nil) then
  begin

    r.Description := jniGetString(penv, descriptionstring);

  end
  else
    log('description=null');

  i := penv^.GetIntField(penv, entry, vartype_fieldid);

  r.VarType := t_variable_type(i);

  addressString := penv^.GetObjectField(penv, entry, address_string_fieldid);
  if (addressString <> nil) then
  begin

    r.interpretableaddress := jniGetString(penv, addressString);
  end
  else
    log('addressString=null');

  offsets := penv^.GetObjectField(penv, entry, offsets_fieldid);
  if (offsets <> nil) then
  begin

    l := penv^.GetArrayLength(penv, offsets);

    iscopy := 0;
    offsetlist := PJintArray(penv^.GetIntArrayElements(penv, offsets, iscopy));
    if offsetlist <> nil then
    begin
      r.offset_count := l;
      for i := 0 to l - 1 do
        r.offsets[i].offset := offsetlist[i];

      penv^.ReleaseIntArrayElements(penv, offsets, PJint(offsetlist), JNI_ABORT);
    end
    else
      log('offsetlist=nil');
  end;

  if r.vartype = vtString then
  begin
    Log('set address: string');
    r.extra.stringData.length := penv^.GetIntField(penv, entry, size_fieldid);
    r.Extra.stringData.unicode := penv^.GetBooleanField(penv, entry, is_unicode_fieldid) <> 0;

    Log('Length=' + IntToStr(r.extra.stringData.length));
    Log('isUnicode=' + BoolToStr(r.extra.stringData.unicode));
  end;

  if r.vartype = vt_byte_array then
    r.Extra.byteData.bytelength := penv^.GetIntField(penv, entry, size_fieldid);

  r.reinterpret_address;
end;

function addresslist_add_entry(PEnv: PJNIEnv; Obj: JObject; entry: JObject): jint; cdecl;
var
  r: t_memory_record;
begin

  r := t_memory_record.Create(nil);
  address_list_cs.enter;
  try
    addresslist.Add(r);
    Result := addresslist.Count;

    addresslist_set_entry(penv, obj, Result - 1, entry);

  finally
    address_list_cs.leave;
  end;

end;

procedure addresslist_delete_entry(PEnv: PJNIEnv; Obj: JObject; index: jint); cdecl;
begin
  log('Delete entry');

  if (index >= 0) and (index < addresslist.Count) then
  begin
    address_list_cs.enter;
    try
      t_memory_record(addresslist[index]).Free;
      addresslist.Delete(index);
    finally
      address_list_cs.leave;
    end;
  end;

end;

procedure addresslist_clear(PEnv: PJNIEnv; Obj: JObject); cdecl;
var
  i: integer;
begin
  log('addresslist.Clear');
  address_list_cs.enter;
  try
    for i := 0 to addresslist.Count - 1 do
      t_memory_record(addresslist[i]).Free;

    addresslist.Clear;
  finally
    address_list_cs.leave;
  end;
end;

const
  methodcount = 10;

var
  jnimethods: array [0..methodcount - 1] of JNINativeMethod = ((Name: 'GetCount';
    signature: '()I'; fnPtr: @addresslist_get_count), (Name: 'GetEntry';
    signature: '(I)Lorg/debloatengine/AddressListEntry;';
    fnPtr: @addresslist_get_entry), (Name: 'SetEntry';
    signature: '(ILorg/debloatengine/AddressListEntry;)V';
    fnPtr: @addresslist_set_entry), (Name: 'AddEntry';
    signature: '(Lorg/debloatengine/AddressListEntry;)I';
    fnPtr: @addresslist_add_entry), (Name: 'SetEntryActive'; signature: '(IZ)Z';
    fnPtr: @addresslist_set_active), (Name: 'SetFreezeTimer'; signature: '(I)V';
    fnPtr: @addresslist_set_freeze_timer), (Name: 'DeleteEntry'; signature: '(I)V';
    fnPtr: @addresslist_delete_entry), (Name: 'Clear'; signature: '()V';
    fnPtr: @addresslist_clear), (Name: 'SetEntryValue'; signature: '(ILjava/lang/String;)V';
    fnPtr: @addresslist_set_entry_value), (Name: 'GetEntryValue';
    signature: '(I)Ljava/lang/String;'; fnPtr: @addresslist_get_entry_value));

procedure initialize_jni_address_list(env: PJNIEnv);
var
  c: jclass;
begin
  if addresslist = nil then
  begin
    addresslist := TList.Create;
    address_list_cs := TCriticalSection.Create;
  end;

  c := env^.FindClass(env, 'org/debloatengine/AddressList');
  env^.RegisterNatives(env, c, @jnimethods[0], methodcount);

  c := env^.FindClass(env, 'org/debloatengine/AddressListEntry');
  address_list_entry_class := env^.NewGlobalRef(env, c);

  address_list_entry_init_method := env^.GetMethodID(env, c, '<init>', '()V');
  description_fieldid := env^.GetFieldID(env, address_list_entry_class,
    'description', 'Ljava/lang/String;');
  vartype_fieldid := env^.GetFieldID(env, address_list_entry_class, 'vartype', 'I');
  address_string_fieldid := env^.GetFieldID(env, address_list_entry_class,
    'addressString', 'Ljava/lang/String;');
  address_fieldid := env^.GetFieldID(env, address_list_entry_class, 'address', 'J');
  offsets_fieldid := env^.GetFieldID(env, address_list_entry_class, 'offsets', '[I');
  active_fieldid := env^.GetFieldID(env, address_list_entry_class, 'active', 'Z');

  index_fieldid := env^.GetFieldID(env, address_list_entry_class, 'index', 'I');

  is_unicode_fieldid := env^.GetFieldID(env, address_list_entry_class, 'isUnicode', 'Z');
  size_fieldid := env^.GetFieldID(env, address_list_entry_class, 'size', 'I');

  log('description_fieldid=' + inttohex(ptruint(description_fieldid), 8));
  log('vartype_fieldid=' + inttohex(ptruint(vartype_fieldid), 8));
end;

end.
