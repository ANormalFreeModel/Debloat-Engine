unit bCrypt;

{$mode objfpc}{$H+}

interface

{$ifdef windows}

uses
  windows, Classes, SysUtils;

type
  NTSTATUS = ULONG;
  BCRYPT_ALG_HANDLE = handle;
  BCRYPT_KEY_HANDLE = handle;
  BCRYPT_HASH_HANDLE = handle;
  BCRYPT_HANDLE = handle;
  PBCRYPT_KEY_HANDLE = ^BCRYPT_KEY_HANDLE;

const
  BCRYPT_ALG_HANDLE_HMAC_FLAG = 8;
  BCRYPT_PROV_DISPATCH = 1;

  BCRYPT_RSAFULLPRIVATE_BLOB = 'RSAFULLPRIVATEBLOB';
  BCRYPT_RSAPUBLIC_BLOB      = 'RSAPUBLICBLOB';
  BCRYPT_RSAPRIVATE_BLOB     = 'RSAPRIVATEBLOB';

  BCRYPT_DSA_PUBLIC_BLOB     = 'DSAPUBLICBLOB';
  BCRYPT_DSA_PRIVATE_BLOB    = 'DSAPRIVATEBLOB';

  BCRYPT_ECCPUBLIC_BLOB           ='ECCPUBLICBLOB';
  BCRYPT_ECCPRIVATE_BLOB          ='ECCPRIVATEBLOB';

  BCRYPT_OBJECT_LENGTH        = 'ObjectLength';
  BCRYPT_ALGORITHM_NAME       = 'AlgorithmName';
  BCRYPT_PROVIDER_HANDLE      = 'ProviderHandle';
  BCRYPT_CHAINING_MODE        = 'ChainingMode';
  BCRYPT_BLOCK_LENGTH         = 'BlockLength';
  BCRYPT_KEY_LENGTH           = 'KeyLength';
  BCRYPT_KEY_OBJECT_LENGTH    = 'KeyObjectLength';
  BCRYPT_KEY_STRENGTH         = 'KeyStrength';
  BCRYPT_KEY_LENGTHS          = 'KeyLengths';
  BCRYPT_BLOCK_SIZE_LIST      = 'BlockSizeList';
  BCRYPT_EFFECTIVE_KEY_LENGTH = 'EffectiveKeyLength';
  BCRYPT_HASH_LENGTH          = 'HashDigestLength';
  BCRYPT_HASH_OID_LIST        = 'HashOIDList';
  BCRYPT_PADDING_SCHEMES      = 'PaddingSchemes';
  BCRYPT_SIGNATURE_LENGTH     = 'SignatureLength';
  BCRYPT_HASH_BLOCK_LENGTH    = 'HashBlockLength';
  BCRYPT_AUTH_TAG_LENGTH      = 'AuthTagLength';
  BCRYPT_PRIMITIVE_TYPE       = 'PrimitiveType';
  BCRYPT_IS_KEYED_HASH        = 'IsKeyedHash';

function initialize_b_crypt: boolean;

var b_crypt_open_algorithm_provider: function(out ph_algoritm: BCRYPT_ALG_HANDLE; psz_alg_id: PWCHAR; psz_implementation: PWCHAR; dwFlags: DWORD): NTSTATUS; stdcall;
var b_crypt_close_algorithm_provider: function(h_algoritm: BCRYPT_ALG_HANDLE; dwFlags: ULONG): NTSTATUS; stdcall;
var b_crypt_generate_key_pair : function(h_algoritm: BCRYPT_ALG_HANDLE; out phKey: BCRYPT_KEY_HANDLE; dwLength: ULONG; dwFlags: ULONG):NTSTATUS; stdcall;
var b_crypt_destroy_key: function(hKey: BCRYPT_KEY_HANDLE):NTSTATUS; stdcall;

var b_crypt_set_property: function(hObject: BCRYPT_HANDLE; psz_property: pwidechar; pb_input: pointer; cbInput: ULONG; dwFlags: ULONG):NTSTATUS; stdcall;
var b_crypt_get_property: function(hObject: BCRYPT_HANDLE; psz_property: pwidechar; pb_output: pointer; cbOutput: ULONG; out pcb_result: ULONG; dwFlags: ULONG):NTSTATUS; stdcall;

var b_crypt_finalize_key_pair: function(hKey: BCRYPT_KEY_HANDLE; dwFlags: ULONG): NTSTATUS; stdcall;
var b_crypt_export_key: function(hKey: BCRYPT_KEY_HANDLE; h_export_key: BCRYPT_KEY_HANDLE; psz_blob_type: pwchar; pb_output: pointer; cbOutput: ULONG; out pcb_result: ULONG; dwFlags: ULONG): NTSTATUS; stdcall;
var b_crypt_import_key_pair: function(h_algorithm: BCRYPT_HANDLE; h_import_key: BCRYPT_KEY_HANDLE; psz_blob_type: pwchar; out phKey: BCRYPT_KEY_HANDLE; pb_input: pointer; cbInput: ULONG; dwFlags: ULONG): NTSTATUS; stdcall;
var b_crypt_import_key: function(h_algorithm: BCRYPT_ALG_HANDLE; h_import_key: BCRYPT_KEY_HANDLE; psz_blob_type: pwchar; out phKey: BCRYPT_KEY_HANDLE; pb_key_object: pointer; cb_key_object: ULONG; pb_input: pointer; cbInput: ULONG; dwFlags: ULONG): NTSTATUS; stdcall;

var b_crypt_create_hash: function(h_algorithm: BCRYPT_HANDLE; out phHash: BCRYPT_HASH_HANDLE; pb_hash_object: pointer; cb_hash_object: ULONG; pb_secret: pointer; cb_secret: ULONG; dwFlags: ULONG): NTSTATUS; stdcall;
var b_crypt_hash_data: function(hHash: BCRYPT_HASH_HANDLE; pb_input: pointer; cbInput: ULONG; dwFlags: ULONG): NTSTATUS; stdcall;
var b_crypt_finish_hash: function(hHash: BCRYPT_HASH_HANDLE; pb_output: pointer; cbOutput: ULONG; dwFlags: ULONG): NTSTATUS; stdcall;

var b_crypt_sign_hash: function(hKey: BCRYPT_KEY_HANDLE; p_padding_info: pointer; pb_input: pointer; cbInput: DWORD; pb_output: pointer; cbOutput: DWORD; pcb_result: PDWORD; dwFlags: ULONG): NTSTATUS; stdcall;
var b_crypt_verify_signature: function(hKey: BCRYPT_KEY_HANDLE; p_padding_info: pointer; pbHash: pointer; cbHash: DWORD; pbSignature: pointer; cb_signature: DWORD; dwFlags: ULONG): NTSTATUS; stdcall;

var b_crypt_destroy_hash: function(hKey: BCRYPT_HASH_HANDLE):NTSTATUS; stdcall;

var b_crypt_encrypt: function(hKey: BCRYPT_KEY_HANDLE; pb_input: pointer; cbInput: ULONG; p_padding_info: PVOID; pb_iv: PUCHAR; cb_iv: ULONG; pb_output: PUCHAR; cbOutput: ULONG; pcb_result: PULONG; dwflags: DWORD): NTSTATUS; stdcall;
var b_crypt_decrypt: function(hKey: BCRYPT_KEY_HANDLE; pb_input: pointer; cbInput: ULONG; p_padding_info: PVOID; pb_iv: PUCHAR; cb_iv: ULONG; pb_output: PUCHAR; cbOutput: ULONG; pcb_result: PULONG; dwflags: DWORD): NTSTATUS; stdcall;

{$endif}

implementation

var
  bcryptlib: HModule = 0;

  {$ifdef windows}

function initialize_b_crypt: boolean;
begin
  if bcryptlib=0 then
  begin
    bcryptlib:=LoadLibrary('bcrypt.dll');
    if bcryptlib<>0 then
    begin
      pointer(b_crypt_open_algorithm_provider):=GetProcAddress(bcryptlib,'BCryptOpenAlgorithmProvider');
      pointer(b_crypt_close_algorithm_provider):=GetProcAddress(bcryptlib,'BCryptCloseAlgorithmProvider');
      pointer(b_crypt_generate_key_pair):=GetProcAddress(bcryptlib,'BCryptGenerateKeyPair');
      pointer(b_crypt_destroy_key):=GetProcAddress(bcryptlib,'BCryptDestroyKey');
      pointer(b_crypt_set_property):=GetProcAddress(bcryptlib,'BCryptSetProperty');
      pointer(b_crypt_get_property):=GetProcAddress(bcryptlib,'BCryptGetProperty');
      pointer(b_crypt_finalize_key_pair):=GetProcAddress(bcryptlib,'BCryptFinalizeKeyPair');
      pointer(b_crypt_export_key):=GetProcAddress(bcryptlib,'BCryptExportKey');
      pointer(b_crypt_import_key_pair):=GetProcAddress(bcryptlib,'BCryptImportKeyPair');
      pointer(b_crypt_import_key):=GetProcAddress(bcryptlib,'BCryptImportKey');
      pointer(b_crypt_create_hash):=GetProcAddress(bcryptlib,'BCryptCreateHash');
      pointer(b_crypt_hash_data):=GetProcAddress(bcryptlib,'BCryptHashData');
      pointer(b_crypt_finish_hash):=GetProcAddress(bcryptlib,'BCryptFinishHash');
      pointer(b_crypt_sign_hash):=GetProcAddress(bcryptlib,'BCryptSignHash');
      pointer(b_crypt_verify_signature):=GetProcAddress(bcryptlib,'BCryptVerifySignature');
      pointer(b_crypt_destroy_hash):=GetProcAddress(bcryptlib,'BCryptDestroyHash');
      pointer(b_crypt_encrypt):=GetProcAddress(bcryptlib,'BCryptEncrypt');
      pointer(b_crypt_decrypt):=GetProcAddress(bcryptlib,'BCryptDecrypt');
    end;
  end;

  result:=(bcryptlib<>0) and assigned(b_crypt_open_algorithm_provider) and assigned(b_crypt_verify_signature) and assigned(b_crypt_sign_hash) and assigned(b_crypt_import_key_pair);

end;
{$endif}

end.
