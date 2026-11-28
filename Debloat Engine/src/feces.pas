unit feces;

{$mode objfpc}{$H+}

interface

{$ifdef windows}
uses
  Classes, SysUtils, System.uitypes, bcrypt, DOM, xmlutils, XmlRead, XMLWrite, dialogs, windows,
  graphics, math;

function can_sign_tables: boolean;
procedure sign_table(cheat_table: TDOMElement);
procedure sign_table_file(f: string);
function is_properly_signed(cheat_table: TDOMElement; out special_string: string; out imagepos: integer; out image: tpicture): boolean;

{$endif}

implementation

{$ifdef windows}

uses cefuncproc, CustomBase85, registry, formsettingsunit, mainunit2;

resourcestring
  rs_failed_to_get_signature_size = 'Failed to get the signature size';
  rs_failed_to_finish_the_hash = 'Failed to finish the hash';
  rs_failed_to_get_hashlength = 'Failed to get hashlength';
  rs_failed_hashing_table = 'Failed hashing table';
  rs_failed_creating_hash = 'Failed creating hash';
  rs_failed_getting_the_object_length = 'Failed getting the object length';
  rs_failed_creating_has_algorithm_provider = 'Failed creating has algorithm '
    +'provider';
  rs_failed_to_load_private_key = 'Failed to load private key';
  rs_is_password_correct='Is the password correct?';
  rs_could_not_open_the_algorithm_provider = 'Could not open the algorithm provider.  Load the table as if it''s signature is valid?';
  rs_bcrypt_could_not_be_used = 'bcrypt could not be used';
  rs_select_your_debloat_engine_signature_file = 'Select your '+strDebloatEngine+' signature '
    +'file';
  rs_debloat_engine_signature_files = strDebloatEngine+' signature files';
  rs_this_table_has_been_modified = 'This table has been modified. To load this '
    +'table, remove the signature part with an editor (And check the file for '
    +'suspicious things while you''re at it)';
  rs_failed_to_finish_the_hash2 = 'Failed to finish the hash 2';
  rs_failed_to_get_hashlength2 = 'Failed to get hashlength 2';
  rs_failed_hashing_table2 = 'Failed hashing table 2';
  rs_failed_creating_hash2 = 'Failed creating hash 2';
  rs_invalid_public_key = 'The provided public key is invalid(Not signed by the '
    +strDebloatEngine+' guy). Remove the signature section to load this table';
  rs_failed_creating_has_algorithm_provider2 = 'Failed creating has algorithm '
    +'provider';
  rs_failed_to_load_the_table_public_key = 'Failed to load the table public key';
  rs_failed_to_load_debloat_engine_public_key = 'Failed to load '+strDebloatEngine+' public key';
  rs_no_signed_hash = 'This table''s signature does not contain a SignedHash '
    +'element';
  rs_no_public_key =
    'This table''s signature does not contain a PublicKey element';

var
  debloatenginepublictablekey: BCRYPT_KEY_HANDLE=0;
  publictablekey: array [0..139] of byte =($45, $43, $53, $35, $42, $00, $00,
   $00, $01, $A3, $7A, $45, $2A, $66, $60, $85, $C7, $50, $9D, $8C, $3F, $34,
   $57, $D3, $FF, $50, $E3, $32, $CA, $4C, $4D, $61, $9B, $00, $19, $7E, $61,
   $6B, $1F, $52, $50, $7E, $01, $94, $8B, $F0, $A4, $91, $49, $FC, $58, $32,
   $D8, $43, $60, $F7, $F1, $46, $F5, $CB, $A0, $AB, $0B, $26, $D4, $1D, $9D,
   $BE, $40, $C8, $12, $30, $CA, $15, $01, $30, $A9, $4D, $03, $6E, $4E, $4A,
   $5E, $85, $CF, $85, $5D, $D7, $24, $47, $36, $A6, $25, $2B, $B0, $48, $7E,
   $95, $8F, $F2, $9A, $FF, $B3, $C9, $C9, $97, $85, $FB, $59, $4F, $8A, $D4,
   $FF, $A4, $80, $A4, $AE, $92, $B8, $48, $64, $74, $05, $7C, $97, $90, $A3,
   $7E, $0E, $72, $76, $5B, $B4, $D8, $18, $E5, $A6, $A2, $E3, $47);

threadvar pathtosigfile: pchar;
threadvar passwordhash: pbyte;

var passwordhashlength: integer;

type t_can_sign=(csUnknown, cs_yes, csNo);

var
  encode_pointer:function(p: pointer):pointer; stdcall;
  decode_pointer:function(p: pointer):pointer; stdcall;

  _cansignstate: t_can_sign=csUnknown;

var rv: dword=0;
function encode_pointer_ni(p: pointer):pointer; stdcall;
begin
  if rv=0 then
    rv:=1+random($fffffffd);

  result:=pointer(ptruint(p) xor rv);
end;

function decode_pointer_ni(p: pointer):pointer; stdcall;
begin
  if rv=0 then exit(p);

  result:=pointer(ptruint(p) xor rv);
end;

procedure get_xmlfile_without_signature(cheat_table: TDOMElement; output: tstream);
var
  signature: TDOMNode;
begin
  signature:=cheat_table.FindNode('Signature');

  if signature<>nil then
  begin
    cheat_table.DetachChild(signature);
    signature.free;
  end;

  if cheat_table<>nil then
  begin

    WriteXML(cheat_table,output);

  end;
end;

function is_properly_signed(cheat_table: TDOMElement; out special_string: string; out imagepos: integer; out image: TPicture): boolean;
var
  signature: TDOMNode;
  publicKey: TDOMNode;
  signedhash: TDOMNode;

  size: integer;

  tablepublickey: BCRYPT_KEY_HANDLE=0;

  h_algoritm: BCRYPT_ALG_HANDLE=0;
  hash_algoritm: BCRYPT_ALG_HANDLE=0;

  hHash: BCRYPT_HASH_HANDLE=0;

  publickeysize: integer;
  publickeyblock: pointer=nil;

  publicdata: tmemorystream=nil;
  keysize: integer;

  signaturesize: integer;
  sig: pointer;

  objectlength: dword;
  b_hash_object: pointer=nil;
  hashlength: integer;
  hashbuffer: pointer=nil;

  customstring: string;
  s: ntstatus;
  x: dword;
  ps: pchar;
  str: string;

  cheattablecontents: TMemorystream=nil;

  tablesignature: pointer=nil;
  tablesignaturesize: integer;

  sigversion: word;

  imagebuf: pointer;
  imagestream: TMemorystream;
  valid_alg: boolean;
begin
  image:=nil;

  if not initialize_b_crypt then
    exit(false);

  signature:=cheat_table.FindNode('Signature');
  if signature=nil then exit(false);

  signedhash:=signature.FindNode('SignedHash');
  if signedhash=nil then
    raise exception.create(rs_no_signed_hash);

  tablesignaturesize:=strtoint(TDOMElement(signedhash).Attributes.GetNamedItem('HashSize').TextContent);
  try
    getmem(tablesignature, tablesignaturesize);
    str:=signedhash.TextContent;
    x:=base85_to_bin(pchar(str), tablesignature);
    if x<>tablesignaturesize then
      raise exception.create('a thing happened');

    publicKey:=signature.FindNode('PublicKey');
    if publickey=nil then
      raise exception.create(rs_no_public_key);

    publickeysize:=strtoint(TDOMElement(publickey).Attributes.GetNamedItem('Size').TextContent);

    getmem(publickeyblock, publickeysize);

    str:=publickey.TextContent;
    x:=base85_to_bin(pchar(str), publickeyblock);

    publicdata:=tmemorystream.create;
    publicdata.WriteBuffer(publickeyblock^, publickeysize);
    publicdata.position:=0;
    publicdata.Seek(0, soFromBeginning);

    customstring:=publicdata.ReadAnsiString;
    special_string:=customstring;
    keysize:=publicdata.ReadWord;
    sigversion:=publicdata.ReadWord;

    s:=b_crypt_open_algorithm_provider(h_algoritm, 'ECDSA_P521', nil, 0);
    if not succeeded(s) then
    begin
      valid_alg:=false;
      if mainthreadid=GetCurrentThreadId then
      begin
        if MessageDlg(rs_could_not_open_the_algorithm_provider,mtWarning,mbYesNo,0)<>mryes then exit(false);
      end
      else
        exit(false);
    end
    else
      valid_alg:=true;

    if valid_alg then
    begin

      if debloatenginepublictablekey=0 then
      begin
        s:=b_crypt_import_key_pair(h_algoritm, 0, BCRYPT_ECCPUBLIC_BLOB, debloatenginepublictablekey, @publictablekey[0], 140, 0);
        if not succeeded(s) then raise exception.create(
          rs_failed_to_load_debloat_engine_public_key);
      end;

      s:=b_crypt_import_key_pair(h_algoritm, 0, BCRYPT_ECCPUBLIC_BLOB, tablepublickey, pointer(ptruint(publicdata.Memory)+publicdata.position), keysize, 0);
      if not succeeded(s) then raise exception.create(
        rs_failed_to_load_the_table_public_key);
    end;

    publicdata.Position:=publicdata.Position+keysize;

    imagepos:=-1;
    image:=nil;

    if sigversion>=1 then
    begin
      imagepos:=publicdata.ReadByte;
      if imagepos<>0 then
      begin
        x:=publicdata.readdword;

        imagestream:=tmemorystream.create;
        getmem(imagebuf, x);
        try
          publicdata.ReadBuffer(imagebuf^, x);
          imagestream.writebuffer(imagebuf^,x);
          imagestream.position:=0;

          image:=TPicture.Create;
          image.LoadFromStream(imagestream);

        finally
          imagestream.free;
          FreeMemAndNil(imagebuf);
        end;
      end;
    end;

    if valid_alg then
    begin

      publickeysize:=publicdata.position;

      signaturesize:=publicdata.ReadDWord;
      sig:=pointer(ptruint(publicdata.memory)+publicdata.position);

      s:=b_crypt_open_algorithm_provider(hash_algoritm, 'SHA512', nil, 0);
      if not succeeded(s) then raise exception.create(rs_failed_creating_has_algorithm_provider2);

      objectlength:=0;
      s:=b_crypt_get_property(hash_algoritm, BCRYPT_OBJECT_LENGTH, @objectlength, sizeof(DWORD), size, 0);
      if not succeeded(s) then raise exception.create(rs_failed_getting_the_object_length);

      getmem(b_hash_object, objectlength);
      zeromemory(b_hash_object, objectlength);

      hHash:=0;
      s:=b_crypt_create_hash(hash_algoritm, hHash, b_hash_object, objectlength, nil, 0, 0);
      if not Succeeded(s) then raise exception.create(rs_failed_creating_hash);

      s:=b_crypt_hash_data(hHash, publicdata.Memory, publickeysize, 0);
      if not Succeeded(s) then raise exception.create(rs_failed_hashing_table);

      s:=b_crypt_get_property(hash_algoritm, BCRYPT_HASH_LENGTH, @hashlength, sizeof(DWORD), size, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_get_hashlength);

      getmem(hashbuffer, hashlength);
      s:=b_crypt_finish_hash(hHash, hashbuffer, hashlength, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_finish_the_hash);

      s:=b_crypt_verify_signature(debloatenginepublictablekey,nil,hashbuffer,hashlength,sig, signaturesize,0);
      if not succeeded(s) then raise exception.create(rs_invalid_public_key);

      b_crypt_destroy_hash(hHash);
      hHash:=0;
      FreeMemAndNil(hashbuffer);
      hashbuffer:=nil;

      cheattablecontents:=TMemoryStream.create;
      get_xmlfile_without_signature(cheat_table, cheattablecontents);

      s:=b_crypt_create_hash(hash_algoritm, hHash, b_hash_object, objectlength, nil, 0, 0);
      if not Succeeded(s) then raise exception.create(rs_failed_creating_hash2);

      s:=b_crypt_hash_data(hHash, cheattablecontents.Memory, cheattablecontents.size, 0);
      if not Succeeded(s) then raise exception.create(rs_failed_hashing_table2);

      s:=b_crypt_get_property(hash_algoritm, BCRYPT_HASH_LENGTH, @hashlength, sizeof(DWORD), size, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_get_hashlength2);

      getmem(hashbuffer, hashlength);
      s:=b_crypt_finish_hash(hHash, hashbuffer, hashlength, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_finish_the_hash2);

      s:=b_crypt_verify_signature(tablepublickey,nil,hashbuffer,hashlength,tablesignature, tablesignaturesize,0);
      if not succeeded(s) then raise exception.create(rs_this_table_has_been_modified);
    end;

    result:=true;
  finally
    if tablesignature<>nil then
      FreeMemAndNil(tablesignature);

    if publickeyblock<>nil then
      FreeMemAndNil(publickeyblock);

    if publicdata<>nil then
      freeandnil(publicdata);

    if h_algoritm<>0 then
      b_crypt_close_algorithm_provider(h_algoritm,0);

    if hash_algoritm<>0 then
      b_crypt_close_algorithm_provider(hash_algoritm,0);

    if hHash<>0 then
      b_crypt_destroy_hash(hHash);

    if cheattablecontents<>nil then
      freeandnil(cheattablecontents);

    if hashbuffer<>nil then
      FreeMemAndNil(hashbuffer);

    if tablepublickey<>0 then
      b_crypt_destroy_key(tablepublickey);
  end;

end;

function can_sign_tables: boolean;
var reg: tregistry;
begin
  if _cansignstate=csUnknown then
  begin
    result:=FileExists(get_c_edir+'cansign.txt') or FileExists(get_c_edir+'mysignature.cesig');

    if result then
      _cansignstate:=cs_yes
    else
      _cansignstate:=csNo;
    exit;
  end;

  result:=_cansignstate=cs_yes;
end;

procedure sign_table_file(f: string);
var
  d: TXMLDocument;
  e: TDOMElement;
begin
  ReadXMLFile(d, f);
  e:=TDOMElement(d.FindNode('CheatTable'));
  sign_table(e);
  WriteXMLFile(d,f);
end;

procedure generate_hash(password: pointer; passwordsize: integer; var hash: pointer; var hashsize: integer);
var
  s: ntstatus;
  hash_algoritm: BCRYPT_ALG_HANDLE;
  hhash: BCRYPT_HASH_HANDLE;
  objectlength: dword;
  b_hash_object: pointer;

  size: ulong;
  i,j: integer;
  secondaryvalue: byte;
begin
  hash:=nil;
  hashsize:=0;
  if passwordsize=0 then exit;

  s:=b_crypt_open_algorithm_provider(hash_algoritm, 'SHA512', nil, 0);
  if succeeded(s) then
  begin
    objectlength:=0;
    s:=b_crypt_get_property(hash_algoritm, BCRYPT_OBJECT_LENGTH, @objectlength, sizeof(DWORD), size, 0);
    if succeeded(s) then
    begin
      getmem(b_hash_object, objectlength);
      zeromemory(b_hash_object, objectlength);
      hHash:=0;
      s:=b_crypt_create_hash(hash_algoritm, hHash, b_hash_object, objectlength, nil, 0, 0);
      if succeeded(s) then
      begin
        s:=b_crypt_hash_data(hHash, password, passwordsize, 0);
        if succeeded(s) then
        begin
          s:=b_crypt_get_property(hash_algoritm, BCRYPT_HASH_LENGTH, @hashsize, sizeof(DWORD), size, 0);
          if succeeded(s) then
          begin
            getmem(hash, hashsize);
            s:=b_crypt_finish_hash(hHash, hash, hashsize, 0);

          end;
        end;
        b_crypt_destroy_hash(hash_algoritm);
      end;
      FreeMemAndNil(b_hash_object);
      b_crypt_close_algorithm_provider(hash_algoritm,0);
    end;
  end;
end;

procedure get_password_hash(password: string; out pwhash: pointer; out pwhashlength: integer; wantedsize: integer);
var
  hash: array of byte;

  initial_hash: pbyte;
  initialhashsize: integer;

  partialhash: pbyte;
  partialhashsize: integer;

  hashpos: integer;
  copysize: integer;
  i,j: integer;
begin
  pwhash:=nil;
  if password='' then exit;

  setlength(hash,wantedsize);

  hashpos:=0;

  generate_hash(@password[1],length(password),initial_hash,initialhashsize);

  j:=1;
  for i:=0 to initialhashsize-1 do
  begin
    initial_hash[i]:=initial_hash[i] xor ord(password[j]);
    inc(j);
    if j>length(password) then j:=1;
  end;

  generate_hash(initial_hash,initialhashsize,partialhash,partialhashsize);
  FreeMemAndNil(initial_hash);

  copysize:=ifthen(partialhashsize>wantedsize, wantedsize, partialhashsize);
  copymemory(@hash[0],partialhash, copysize);
  FreeMemAndNil(partialhash);

  inc(hashpos, copysize);

  while hashpos<wantedsize do
  begin
    generate_hash(@hash[hashpos-copysize],copysize,partialhash, partialhashsize);

    copysize:=ifthen(partialhashsize+hashpos>wantedsize, wantedsize-hashpos, partialhashsize);
    copymemory(@hash[hashpos],partialhash, copysize);
    FreeMemAndNil(partialhash);
    inc(hashpos,copysize);
  end;

  getmem(pwhash, wantedsize);
  copymemory(pwhash, @hash[0],wantedsize);

  setlength(hash,0);
end;

procedure password_decode(buffer: pbyte; buffersize: integer; pwhash: pbyte);
var
  i: integer;
begin
  for i:=0 to buffersize-1 do
    buffer[i]:=buffer[i] xor pwhash[i];
end;

procedure sign_table(cheat_table: TDOMElement);
var
  f: tfilestream;
  od: TOpenDialog;

  s: ntstatus;

  h_algoritm: BCRYPT_ALG_HANDLE=0;
  hash_algoritm: BCRYPT_ALG_HANDLE=0;
  hkey: BCRYPT_KEY_HANDLE=0;
  hHash: BCRYPT_HASH_HANDLE=0;
  m: tmemorystream=nil;
  publicdata: tmemorystream=nil;

  cheattablecontents: TMemorystream=nil;

  x: dword;
  publicsectionsize: integer;
  size: dword;
  objectlength: dword;
  b_hash_object: pointer=nil;
  hashlength: integer;
  hashbuffer: pointer=nil;

  signsize,signsize2: integer;
  signedbuffer: pointer=nil;

  signature: TDOMNode;
  signedhash: TDOMNode;
  publickey: TDOMNode;
  doc: TDOMDocument;
  xx: TDOMNode;

  tempstr: pchar=nil;
  sigversion: word;
  password: string;

  pwhash: pbyte;
  pwhashlength: integer;
begin
  if not initialize_b_crypt then
    raise exception.create(rs_bcrypt_could_not_be_used);

  doc:=cheat_table.OwnerDocument;

  if FileExists(get_c_edir+'mysignature.cesig') then
    pathtosigfile:=encode_pointer(strnew(pchar(get_c_edir+'mysignature.cesig')));

  if (pathtosigfile=nil) or (not FileExists(pchar(decode_pointer(pathtosigfile)))) then
  begin
    od:=TOpenDialog.Create(nil);
    try
      od.Title:=rs_select_your_debloat_engine_signature_file;
      od.Filter:=rs_debloat_engine_signature_files+'|*.CESIG';
      od.Options:=od.Options+[ofFileMustExist, ofDontAddToRecent];
      if od.execute then
        pathtosigfile:=encode_pointer(strnew(pchar(od.FileName)))
      else
        exit;
    finally
      od.free;
    end;
  end;

  try
    s:=b_crypt_open_algorithm_provider(h_algoritm, 'ECDSA_P521', nil, 0);
    if not succeeded(s) then raise exception.create(rs_could_not_open_the_algorithm_provider);

    m:=tmemorystream.create();
    m.LoadFromFile(pchar(decode_pointer(pathtosigfile)));

    x:=m.ReadDWord;
    m.position:=m.position+x;
    x:=m.ReadWord;
    sigversion:=m.ReadWord;

    password:='';
    pwhash:=nil;
    if sigversion>=2 then
    begin
      if (passwordhash=nil) or form_settings.cb_always_ask_for_password.checked then
      begin
        if passwordhash<>nil then
        begin
          FreeMem(decode_pointer(passwordhash));
          passwordhash:=nil;
        end;

        if not InputQuery('CE Signature', 'Enter your password', true, password) then exit;
          get_password_hash(password, pwhash, pwhashlength, m.size-m.position);
      end
      else
      begin
        pwhash:=decode_pointer(passwordhash);
        pwhashlength:=passwordhashlength;
      end;
      passwordhash:=nil;

      if pwhash<>nil then
        password_decode(pointer(ptruint(m.memory)+m.position), m.size-m.position, pwhash);
    end;

    try
      m.position:=m.position+x;
      if sigversion>=1 then
      begin
        x:=m.ReadByte;
        if x<>0 then
        begin
          x:=m.readdword;
          m.position:=m.position+x
        end;
      end;
      x:=m.ReadDWord;
      m.position:=m.position+x;

      publicsectionsize:=m.position;

      x:=m.readdword;

      s:=b_crypt_import_key_pair(h_algoritm, 0, BCRYPT_ECCPRIVATE_BLOB, hKey, pointer(ptruint(m.memory)+m.position), x, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_load_private_key);

      publicdata:=tmemorystream.create;
      m.position:=0;
      publicdata.CopyFrom(m,publicsectionsize);

      FillMemory(m.memory,m.size,$ce);
      freeandnil(m);

      cheattablecontents:=TMemoryStream.create;
      get_xmlfile_without_signature(cheat_table, cheattablecontents);

      s:=b_crypt_open_algorithm_provider(hash_algoritm, 'SHA512', nil, 0);
      if not succeeded(s) then raise exception.create(rs_failed_creating_has_algorithm_provider);

      objectlength:=0;
      s:=b_crypt_get_property(hash_algoritm, BCRYPT_OBJECT_LENGTH, @objectlength, sizeof(DWORD), size, 0);
      if not succeeded(s) then raise exception.create(rs_failed_getting_the_object_length);

      getmem(b_hash_object, objectlength);
      zeromemory(b_hash_object, objectlength);

      hHash:=0;
      s:=b_crypt_create_hash(hash_algoritm, hHash, b_hash_object, objectlength, nil, 0, 0);
      if not Succeeded(s) then raise exception.create(rs_failed_creating_hash);

      s:=b_crypt_hash_data(hHash, cheattablecontents.Memory, cheattablecontents.size, 0);
      if not Succeeded(s) then raise exception.create(rs_failed_hashing_table);

      freeandnil(cheattablecontents);

      s:=b_crypt_get_property(hash_algoritm, BCRYPT_HASH_LENGTH, @hashlength, sizeof(DWORD), size, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_get_hashlength);

      getmem(hashbuffer, hashlength);
      s:=b_crypt_finish_hash(hHash, hashbuffer, hashlength, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_finish_the_hash);

      signsize:=0;
      s:=b_crypt_sign_hash(hKey, nil, hashbuffer, hashlength, nil, 0, @signsize, 0);
      if not succeeded(s) then raise exception.create(rs_failed_to_get_signature_size);

      getmem(signedbuffer, signsize);
      signsize2:=0;
      ZeroMemory(signedbuffer, signsize);
      s:=b_crypt_sign_hash(hKey, nil, hashbuffer, hashlength, signedbuffer, signsize, @signsize2, 0);
      if not succeeded(s) then raise exception.create('Failed to sign the hash');

      signature:=cheat_table.AppendChild(doc.CreateElement('Signature'));
      signedhash:=Signature.AppendChild(doc.CreateElement('SignedHash'));

      getmem(tempstr, (signsize2 div 4) * 5 + 5);
      bin_to_base85(signedbuffer, tempstr,signsize2);

      signedhash.TextContent:=tempstr;
      TDOMElement(signedhash).SetAttribute('HashSize',IntToStr(signsize2));
      FreeMemAndNil(tempstr);

      publickey:=Signature.AppendChild(doc.CreateElement('PublicKey'));
      getmem(tempstr, (publicdata.Size div 4) * 5 + 5);
      bin_to_base85(publicdata.Memory, tempstr,publicdata.Size);
      publickey.TextContent:=tempstr;
      TDOMElement(publickey).SetAttribute('Size',IntToStr(publicdata.Size));

      FreeMemAndNil(tempstr);

      if pwhash<>nil then
      begin
        if not form_settings.cb_always_ask_for_password.checked then
        begin
          passwordhash:=encode_pointer(pwhash);
          passwordhashlength:=pwhashlength;
        end
        else
          FreeMemAndNil(pwhash);
      end;
    except
      on e:exception do
        if pwhash<>nil then
          raise exception.create(e.Message+#13#10+'('+rs_is_password_correct+')')
        else
          raise;
    end;
  finally
    if m<>nil then
    begin
      FillMemory(m.memory,m.size,$ce);
      freeandnil(m);
    end;
    if publicdata<>nil then publicdata.free;
    if hkey<>0 then b_crypt_destroy_key(hkey);
    if h_algoritm<>0 then b_crypt_close_algorithm_provider(h_algoritm,0);
    if hHash<>0 then b_crypt_destroy_hash(hHash);

    if hash_algoritm<>0 then b_crypt_close_algorithm_provider(hash_algoritm,0);

    if cheattablecontents<>nil then
      freeandnil(cheattablecontents);

    if b_hash_object<>nil then
      FreeMemAndNil(b_hash_object);

    if hashbuffer<>nil then
      FreeMemAndNil(hashbuffer);

    if signedbuffer<>nil then
      FreeMemAndNil(signedbuffer);

    if tempstr<>nil then
      freeandnil(tempstr);
  end;

end;

var k32: HMODULE;
initialization
  k32:=GetModuleHandle('kernel32.dll');
  pointer(encode_pointer):=GetProcAddress(k32,'EncodePointer');
  pointer(decode_pointer):=GetProcAddress(k32,'DecodePointer');

  if not assigned(encode_pointer) then
    (encode_pointer):=@encode_pointer_ni;

  if not assigned(decode_pointer) then
    (decode_pointer):=@decode_pointer_ni;

{$endif}

end.
