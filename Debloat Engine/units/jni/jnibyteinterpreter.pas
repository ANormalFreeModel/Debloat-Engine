unit jniByteInterpreter;

{$mode delphi}

interface

uses
  Classes, SysUtils, jni;

procedure initialize_jni_byte_interpreter(env: PJNIEnv);

implementation

uses byteinterpreter, commonTypeDefs, unixporthelper;

function byte_interpreter_read_and_parse_address_ji(PEnv: PJNIEnv; Obj: JObject;
  address: jlong; vtype: jint): jstring; cdecl;
begin
  Result := PEnv^.NewStringUTF(PEnv, PChar(read_and_parse_address(address, t_variable_type(vtype))));
end;

function byte_interpreter_read_and_parse_address_jiz(PEnv: PJNIEnv; Obj: JObject;
  address: jlong; vtype: jint; show_as_hexadecimal: jboolean): jstring; cdecl;
begin
  Result := PEnv^.NewStringUTF(PEnv, PChar(read_and_parse_address(address,
    t_variable_type(vtype), nil, show_as_hexadecimal <> 0)));
end;

function byte_interpreter_read_and_parse_address_jizz(PEnv: PJNIEnv; Obj: JObject;
  address: jlong; vtype: jint; show_as_hexadecimal: jboolean;
  show_as_signed: jboolean): jstring; cdecl;
begin
  Result := PEnv^.NewStringUTF(PEnv, PChar(read_and_parse_address(address,
    t_variable_type(vtype), nil, show_as_hexadecimal <> 0, show_as_signed <> 0)));
end;

function byte_interpreter_read_and_parse_address_jizzi(PEnv: PJNIEnv; Obj: JObject;
  address: jlong; vtype: jint; show_as_hexadecimal: jboolean; show_as_signed: jboolean;
  bytesize: jint): jstring; cdecl;
begin
  Result := PEnv^.NewStringUTF(PEnv, PChar(read_and_parse_address(address,
    t_variable_type(vtype), nil, show_as_hexadecimal <> 0, show_as_signed <> 0, bytesize)));
end;

function byte_interpreter_parse_string_and_write_to_address(PEnv: PJNIEnv;
  Obj: JObject; Value: jstring; address: jlong; variabletype: integer;
  hexadecimal: jboolean): jboolean;
var
  v: string;
begin
  Result := 0;
  try
    v := jniGetString(penv, Value);
    parse_string_and_write_to_address(v, address, t_variable_type(variabletype), hexadecimal <> 0);
    Result := 1;
  except
    on e: Exception do
    begin
      log('byteInterpreter_parseStringAndWriteToAddress:' + e.message);
    end;
  end;
end;

const
  methodcount = 5;

var
  jnimethods: array [0..methodcount - 1] of
  JNINativeMethod = ((Name: 'readAndParseAddress'; signature: '(JI)Ljava/lang/String;';
    fnPtr: @byte_interpreter_read_and_parse_address_ji), (Name: 'readAndParseAddress';
    signature: '(JIZ)Ljava/lang/String;';
    fnPtr: @byte_interpreter_read_and_parse_address_jiz), (Name: 'readAndParseAddress';
    signature: '(JIZZ)Ljava/lang/String;';
    fnPtr: @byte_interpreter_read_and_parse_address_jizz), (Name: 'readAndParseAddress';
    signature: '(JIZZI)Ljava/lang/String;';
    fnPtr: @byte_interpreter_read_and_parse_address_jizzi), (Name: 'parseStringAndWriteToAddress';
    signature: '(Ljava/lang/String;JIZ)Z';
    fnPtr: @byte_interpreter_parse_string_and_write_to_address));

procedure initialize_jni_byte_interpreter(env: PJNIEnv);
var
  c: jclass;
begin
  c := env^.FindClass(env, 'org/debloatengine/ByteInterpreter');
  env^.RegisterNatives(env, c, @jnimethods[0], methodcount);

end;

end.
