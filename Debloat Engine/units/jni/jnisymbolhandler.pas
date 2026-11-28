unit jniSymbolHandler;

{$mode delphi}

interface

uses
  Classes, SysUtils, jni;

procedure initialize_jni_symbol_handler(env: PJNIEnv);

implementation

uses symbolhandler;

function symbolhandler_get_address_from_name(PEnv: PJNIEnv; Obj: JObject;
  Name: jstring): jlong; cdecl;
var
  _name: string;
begin
  Result := 0;
  _name := jniGetString(PEnv, Name);
  try
    Result := symhandler.get_address_from_name(_name, False);
  except
  end;
end;

function symbolhandler_get_address_from_name2(PEnv: PJNIEnv; Obj: JObject;
  Name: jstring; waitforsymbols: jboolean): jlong; cdecl;
var
  _name: string;
begin
  Result := 0;
  _name := jniGetString(PEnv, Name);
  try
    Result := symhandler.get_address_from_name(_name, waitforsymbols <> 0);
  except
  end;
end;

function symbolhandler_in_module(PEnv: PJNIEnv; Obj: JObject; address: jlong): jboolean; cdecl;
begin
  if symhandler.in_module(address) then
    Result := 1
  else
    Result := 0;

end;

const
  methodcount = 3;

var
  jnimethods: array [0..methodcount - 1] of
  JNINativeMethod = ((Name: 'getAddressFromName'; signature: '(Ljava/lang/String;)J';
    fnPtr: @symbolhandler_get_address_from_name), (Name: 'getAddressFromName';
    signature: '(Ljava/lang/String;Z)J';
    fnPtr: @symbolhandler_get_address_from_name2), (Name: 'inModule'; signature: '(J)Z';
    fnPtr: @symbolhandler_in_module));

procedure initialize_jni_symbol_handler(env: PJNIEnv);
var
  c: jclass;
begin
  c := env^.FindClass(env, 'org/debloatengine/SymbolHandler');
  env^.RegisterNatives(env, c, @jnimethods[0], methodcount);
end;

end.
