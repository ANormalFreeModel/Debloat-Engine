unit LuaInternet;

{$mode delphi}

interface

uses
  Classes, SysUtils
  {$ifdef windows}, wininet
  {$else}
  , fphttpclient, opensslsockets, openssl, StringHashList

  {$endif}
  ;

{$ifndef standalone}
procedure initialize_lua_internet;
{$endif}

type
  t_win_internet = class
  private
    {$ifdef windows}
    internet: HINTERNET;
    fheader: string;
    {$else}
    fname: string;
    internet: TFPHTTPClient;

    procedure setHeader(s: string);
    function getHeader: string;
    procedure recreate_fphttp_client;
    procedure store_cookies(urlstring: string);
    procedure load_cookies(urlstring: string);
    {$endif}
  public
    function getURL(urlstring: string; results: tstream): boolean;
    function postURL(urlstring: string; urlencodedpostdata: string; results: tstream): boolean;
    constructor Create(Name: string);
    destructor Destroy; override;
  published
    {$ifdef windows}
    property Header: string read fheader write fheader;
    {$else}
    property Header: string read getHeader write setHeader;
    {$endif}
  end;

implementation

uses {$ifdef darwin}macport, registry,{$endif}{$ifndef standalone}MainUnit2, lua, LuaClass, LuaObject, LuaHandler,{$endif} URIParser, Dialogs;

  {$ifndef windows}
var
  cookies: tstringhashlist;
  {$endif}

{$ifndef windows}
procedure t_win_internet.setHeader(s: string);
begin
  internet.RequestHeaders.Text := s;
end;

function t_win_internet.getHeader: string;
begin
  Result := internet.RequestHeaders.Text;
end;

procedure t_win_internet.store_cookies(urlstring: string);
var
  uri: TURI;
  c: TStringList;
  i, j: integer;
  s: string;
  cname, cname2: string;
  cvalue, cvalue2: string;
  found: boolean;

  p: integer;
begin
  if internet.Cookies.Text = '' then exit;

  uri := ParseURI(urlstring);
  c := cookies[uri.Host];
  if c = nil then
  begin
    c := TStringList.Create;
    cookies[uri.Host] := c;
  end;

  for i := 0 to internet.ResponseHeaders.Count - 1 do
  begin
    s := internet.ResponseHeaders[i];
    if (LowerCase(Copy(S, 1, 10)) = 'set-cookie') then
    begin
      Delete(s, 1, Pos(':', S));

      cname := trim(copy(s, 1, pos('=', s) - 1));

      cvalue := trim(copy(s, pos('=', s) + 1));
      cvalue := copy(cvalue, 1, pos(';', cvalue) - 1);

      found := False;
      for j := 0 to c.Count - 1 do
      begin
        s := c[j];
        cname2 := trim(copy(s, 1, pos('=', s) - 1));
        if cname = cname2 then
        begin
          c[j] := cname + '=' + cvalue;
          found := True;
          break;
        end;
      end;

      if not found then
        c.add(cname + '=' + cvalue);
    end;
  end;

end;

procedure t_win_internet.load_cookies(urlstring: string);
var
  uri: TURI;
  c: TStringList;
begin
  uri := ParseURI(urlstring);

  c := cookies[uri.Host];
  if c <> nil then
  begin
    internet.Cookies.Text := c.Text;
  end;
end;

function t_win_internet.postURL(urlstring: string; urlencodedpostdata: string;
  results: tstream): boolean;
begin
  Result := False;
  try
    recreate_fphttp_client;
    load_cookies(urlstring);

    internet.FormPost(urlstring, urlencodedpostdata, results);

    store_cookies(urlstring);

    Result := True;
  except
    Result := False;
  end;
end;

function t_win_internet.getURL(urlstring: string; results: tstream): boolean;
begin
  Result := False;
  try
    load_cookies(urlstring);
    internet.Get(urlstring, results);

    store_cookies(urlstring);
    Result := True;
  except

  end;

end;

procedure t_win_internet.recreate_fphttp_client;
begin
  if internet <> nil then
    FreeAndNil(internet);

  internet := TFPHTTPClient.Create(nil);
  internet.AddHeader('User-Agent', fname);
  internet.AllowRedirect := True;
end;

{$else}

function t_win_internet.postURL(urlstring: string; urlencodedpostdata: string; results: tstream): boolean;
var
  url: HINTERNET;

  c,r: HInternet;
  available,actualread: dword;

  buf: PByteArray;

  u: TURI;

  port: dword;

  username, password: pchar;

  h: string;
  requestflags: dword;
  err: integer;
begin
  h:='Content-Type: application/x-www-form-urlencoded';

  result:=false;
  if internet<>nil then
  begin

    requestflags:=INTERNET_FLAG_PRAGMA_NOCACHE;

    u:=ParseURI(urlstring);

    port:=INTERNET_DEFAULT_HTTP_PORT;
    if lowercase(u.Protocol)='https' then
    begin
      port:=INTERNET_DEFAULT_HTTPS_PORT;
      requestflags:=requestflags or INTERNET_FLAG_SECURE;
    end
    else
    begin

    end;

    if u.Port<>0 then
      port:=u.port;

    if u.Username<>'' then
      username:=pchar(u.Username)
    else
      username:=nil;

    if u.Password<>'' then
      password:=pchar(u.Password)
    else
      password:=nil;

    if u.params<>'' then u.params:='?'+u.params;

    c:=InternetConnect(internet, pchar(u.Host), port, username, password, INTERNET_SERVICE_HTTP, 0,0);
    if c<>nil then
    begin
      r:=HttpOpenRequest(c, PChar('POST'), pchar(u.path+u.Document+u.Params), nil, nil, nil, requestflags, 0);
      if r<>nil then
      begin
        if HttpSendRequest(r,pchar(h),length(h),pchar(urlencodedpostdata), length(urlencodedpostdata)) then
        begin

          while InternetQueryDataAvailable(r, available, 0, 0) do
          begin
            if available=0 then break;

            getmem(buf, available+32);
            try
              if not InternetReadFile(r, buf, available,actualread) then break;
              if actualread>0 then
              begin
                results.WriteBuffer(buf[0], actualread);
                result:=true;
              end;
            finally
              FreeMemAndNil(buf);
            end;
          end;
        end
        else
        begin
          err:=getLastOSError;

          if err=0 then beep;

        end;

        InternetCloseHandle(r);
      end;

      InternetCloseHandle(c);
    end;

  end;

end;

function t_win_internet.getURL(urlstring: string; results: tstream): boolean;
var url: HINTERNET;
  available,actualread: dword;

  buf: PByteArray;
begin
  result:=false;
  if internet<>nil then
  begin
    if header='' then
      url:=InternetOpenUrl(internet, pchar(urlstring),nil,0,INTERNET_FLAG_PRAGMA_NOCACHE or INTERNET_FLAG_RESYNCHRONIZE or INTERNET_FLAG_DONT_CACHE, 0)
    else
      url:=InternetOpenUrl(internet, pchar(urlstring), @fheader[1], length(fheader), INTERNET_FLAG_PRAGMA_NOCACHE or INTERNET_FLAG_RESYNCHRONIZE or INTERNET_FLAG_DONT_CACHE,0);

    if url=nil then exit;

    while InternetQueryDataAvailable(url, available, 0, 0) do
    begin
      if available=0 then break;

      getmem(buf, available+32);
      try
        if not InternetReadFile(url, buf, available+32,actualread) then break;
        if actualread>0 then
        begin
          results.WriteBuffer(buf[0], actualread);
          result:=true;
        end;
      finally
        FreeMemAndNil(buf);
      end;
    end;

    InternetCloseHandle(url);
  end;
end;

{$endif}

constructor t_win_internet.Create(Name: string);
begin

  {$ifdef windows}
  internet:=InternetOpen(pchar(name),0, nil, nil,0);
  {$else}

  fname := Name;
  openssl.DLLVersions[1] := openssl.DLLVersions[2];
  openssl.DLLVersions[1] := '.46';
  openssl.DLLVersions[2] := '.44';
  InitSSLInterface;
  openssl.ErrClearError;

  recreate_fphttp_client;

  {$endif}
end;

destructor t_win_internet.Destroy;
begin
  if internet <> nil then
  {$ifdef windows}
    InternetCloseHandle(internet);
    {$else}
    FreeAndNil(internet);
  {$endif}

  inherited Destroy;
end;

{$ifndef standalone}

function get_internet(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(l) > 0 then
    luaclass_new_class(L, t_win_internet.Create(
      {$ifdef altname}
'Debloat Engine'
      {$else}
      cename
      {$endif}
      + ' : luascript-' + Lua_ToString(L, 1)))
  else
    luaclass_new_class(L, t_win_internet.Create(
      {$ifdef altname}
'Debloat Engine'
      {$else}
      cename
      {$endif}
      + ' : luascript'));

  Result := 1;
end;

function wininternet_get_url(L: Plua_State): integer; cdecl;
var
  i: t_win_internet;
  s: TMemoryStream;
begin
  Result := 0;
  i := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    s := TMemoryStream.Create;
    try
      if i.getURL(Lua_ToString(L, -1), s) then
      begin
        lua_pushlstring(L, s.Memory, s.Size);
        Result := 1;
      end;
    finally
      s.Free;
    end;
  end;
end;

function wininternet_post_url(L: Plua_State): integer; cdecl;
var
  i: t_win_internet;
  s: TMemoryStream;
  param: string;
begin
  Result := 0;
  i := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    s := TMemoryStream.Create;
    try
      if lua_gettop(L) >= 2 then
        param := Lua_ToString(L, 2)
      else
        param := '';

      if i.postURL(Lua_ToString(L, 1), param, s) then
      begin
        lua_pushlstring(L, s.Memory, s.Size);
        Result := 1;
      end;
    finally
      s.Free;
    end;
  end;
end;

procedure wininternet_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getURL', wininternet_get_url);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'postURL', wininternet_post_url);

end;

procedure initialize_lua_internet;
begin
  lua_register(lua_vm, 'getInternet', get_internet);
end;

{$ifndef windows}
procedure load_cookies_from_registry;
var
  r: TRegistry;
  names: TStringList;
  i: integer;
  c: TStringList;
begin
  macPortFixRegPath;
  r := tregistry.Create;
  r.RootKey := HKEY_CURRENT_USER;
  try
    if r.OpenKey('Cookies', False) then
    begin
      names := TStringList.Create;

      try
        r.GetValueNames(names);
        for i := 0 to names.Count - 1 do
        begin
          c := TStringList.Create;
          r.ReadStringList(names[i], c);
          cookies[names[i]] := c;
        end;
      finally
        names.Free;
      end;
    end;

  except
  end;

  r.Free;
end;

procedure save_cookies_to_registry;
var
  r: TRegistry;
  i: integer;

  e: PStringHashItem;
  host: string;
begin
  r := TRegistry.Create;
  r.RootKey := HKEY_CURRENT_USER;

  if r.OpenKey('Cookies', True) then
  begin
    for i := 0 to cookies.Count - 1 do
    begin
      e := cookies.List[i];
      if e <> nil then
      begin
        host := e^.Key;
        r.WriteStringList(host, TStringList(e^.Data));
      end;

    end;

  end;
  r.Free;
end;
{$endif}

initialization
  {$ifndef windows}
  cookies := TStringHashList.Create(False);
  load_cookies_from_registry;
  {$endif}

  luaclass_register(t_win_internet, wininternet_add_meta_data);

  {$ifndef windows}
finalization

  save_cookies_to_registry;
  {$endif}
  {$endif}

end.
