unit jniTObject;

{$mode delphi}

interface

uses
  Classes, SysUtils, jni, unixporthelper;

procedure initialize_jni_t_object(env: PJNIEnv);
function j_object_to_t_object(PEnv: PJNIEnv; Obj: JObject): TObject;

implementation

var
  field_object: JFieldID;

function j_object_to_t_object(PEnv: PJNIEnv; Obj: JObject): TObject;
begin
  Result := TObject(penv^.GetLongField(penv, obj, field_object));
end;

procedure t_object_destroy(PEnv: PJNIEnv; Obj: JObject); cdecl;
var
  o: TObject;
begin

  log('TObject_destroy');

  o := j_object_to_t_object(PEnv, Obj);
  if o <> nil then
    TObject(o).Free
  else
    log('Tried to call TObject_destroy on an already destroyed object');

  log('TObject_destroy returned');
end;

const
  methodcount = 1;

var
  jnimethods: array [0..methodcount - 1] of JNINativeMethod = ((Name: 'destroy';
    signature: '()V'; fnPtr: @t_object_destroy));

procedure initialize_jni_t_object(env: PJNIEnv);
var
  c: jclass;
begin
  log('InitializeJniObject entry');
  c := env^.FindClass(env, 'org/debloatengine/TObject');

  log('Getting the required fields');
  field_object := env^.GetFieldID(env, c, 'object', 'J');
  log('After getting the fields (' + IntToHex(ptruint(field_object), 8) + ')');

  env^.RegisterNatives(env, c, @jnimethods[0], methodcount);
  env^.DeleteLocalRef(env, c);
  log('InitializeJniObject exit');
end;

end.
