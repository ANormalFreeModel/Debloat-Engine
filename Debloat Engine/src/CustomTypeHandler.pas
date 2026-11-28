unit CustomTypeHandler;

{$mode delphi}

interface

{$ifdef jni}
uses
  Classes, SysUtils, math;

type PLua_state=pointer;
{$else}

uses
  Dialogs, Classes, SysUtils, cefuncproc, lua, lauxlib, lualib,
  Math, commonTypeDefs;
{$endif}

type
  t_conversion_routine = function(Data: pointer): integer; stdcall;
  t_reverse_conversion_routine = procedure(i: integer; output: pointer); stdcall;

  t_conversion_routine2 = function(Data: pointer; address: ptruint): integer; cdecl;
  t_reverse_conversion_routine2 = procedure(i: integer; address: ptruint; output: pointer); cdecl;

  t_conversion_routine_string = procedure(Data: pointer; address: ptruint; output: pchar); cdecl;
  t_reverse_conversion_routine_string = procedure(s: pchar; address: ptruint;
    output: pointer); cdecl;

  t_custom_type_exception = class(Exception);

  t_custom_type_type = (ctt_auto_assembler, ctt_lua_script, ctt_plugin);

  t_custom_type = class
  private
    fname: string;
    ffunctiontypename: string;

    lua_bytestovaluefunctionid: integer;
    lua_valuetobytesfunctionid: integer;
    lua_bytestovalue: string;
    lua_valuetobytes: string;

    routine: pointer;
    reverseroutine: pointer;

    currentscript: TStringList;
    f_custom_type_type: t_custom_type_type;
    f_script_uses_float: boolean;
    f_script_uses_c_decl: boolean;
    f_script_uses_string: boolean;

    disableinfo: TObject;

    textbuffersize: integer;

    procedure unloadscript;
    procedure setName(n: string);
    procedure setfunctiontypename(n: string);
  public

    bytesize: integer;
    prefered_alignment: integer;

    procedure convert_to_data(f: single; output: pointer; address: ptruint); overload;
    procedure convert_to_data(i: integer; output: pointer; address: ptruint); overload;
    procedure convert_to_data(s: pchar; output: pointer; address: ptruint); overload;

    function convert_data_to_integer(Data: pointer; address: ptruint): integer;
    function convert_data_to_integer_lua(Data: pbytearray; address: ptruint): integer;
    procedure convert_integer_to_data(i: integer; output: pointer; address: ptruint);
    procedure convert_integer_to_data_lua(i: integer; output: pbytearray; address: ptruint);

    function convert_data_to_float(Data: pointer; address: ptruint): single;
    function convert_data_to_float_lua(Data: pbytearray; address: ptruint): single;
    procedure convert_float_to_data(f: single; output: pointer; address: ptruint);
    procedure convert_float_to_data_lua(f: single; output: pbytearray; address: ptruint);

    function convert_data_to_string(Data: pointer; address: ptruint): string;
    function convert_data_to_string_lua(Data: pbytearray; address: ptruint): string;
    procedure convert_string_to_data(s: pchar; output: pointer; address: ptruint);
    procedure convert_string_to_data_lua(s: pchar; output: pbytearray; address: ptruint);

    function getScript: string;
    procedure setScript(script: string; luascript: boolean = False);
    constructor create_type_from_auto_assembler_script(script: string);
    constructor create_type_from_lua_script(script: string);
    destructor Destroy; override;

    procedure remove;
    procedure showDebugInfo;
  published
    property Name: string read fName write setName;
    property functiontypename: string read ffunctiontypename write setfunctiontypename;
    property custom_type_type: t_custom_type_type read f_custom_type_type;
    property script: string read getScript write setScript;
    property script_uses_float: boolean read f_script_uses_float write f_script_uses_float;
    property script_uses_string: boolean read f_script_uses_string write f_script_uses_string;
  end;

  p_custom_type = ^t_custom_type;

function get_custom_type_from_name(Name: string): t_custom_type;

function register_custom_type_lua(L: PLua_State): integer; cdecl;
function register_custom_type_auto_assembler(L: PLua_State): integer; cdecl;

var
  custom_types: TList;

  max_custom_type_size: integer;

implementation

{$ifndef jni}
uses mainunit, LuaHandler, LuaClass, autoassembler, LuaByteTable;
{$endif}

resourcestring
  rs_a_custom_type_with_name_already_exists = 'A custom type with name %s already ' + 'exists';
  rs_a_custom_function_type_with_name_already_exists =
    'A custom function type with ' + 'name %s already exists';
  rs_failure_creating_lua_object = 'Failure creating lua object';
  rs_only_return_typename_bytecount_and_functiontypename =
    'Only return typename, ' + 'bytecount and functiontypename';
  rs_bytesize_is0 = 'bytesize is 0';
  rs_invalid_functiontypename = 'invalid functiontypename';
  rs_invalid_typename = 'invalid typename';
  rs_undefined_error = 'Undefined error';
  rs_cth_parameter3_is_not_a_valid_function = 'Parameter 3 is not a valid function';
  rs_cth_parameter4_is_not_a_valid_function = 'Parameter 4 is not a valid function';
  rs_cth_invalid_number_of_parameters = 'Invalid number of parameters';

function get_custom_type_from_name(Name: string): t_custom_type;
var
  i: integer;
begin
  Result := nil;

  for i := 0 to custom_types.Count - 1 do
  begin
    if uppercase(t_custom_type(custom_types.Items[i]).Name) = uppercase(Name) then
    begin
      Result := t_custom_type(custom_types.Items[i]);
      break;
    end;
  end;
end;

procedure t_custom_type.setName(n: string);
var
  i: integer;
begin

  for i := 0 to custom_types.Count - 1 do
    if uppercase(t_custom_type(custom_types[i]).Name) = uppercase(n) then
    begin
      if t_custom_type(custom_types[i]) <> self then
        raise t_custom_type_exception.Create(
          Format(rs_a_custom_type_with_name_already_exists, [n]));
    end;

  fname := n;
end;

procedure t_custom_type.setfunctiontypename(n: string);
var
  i: integer;
begin

  for i := 0 to custom_types.Count - 1 do
    if uppercase(t_custom_type(custom_types[i]).functiontypename) = uppercase(n) then
    begin
      if t_custom_type(custom_types[i]) <> self then
        raise t_custom_type_exception.Create(
          Format(rs_a_custom_function_type_with_name_already_exists, [n]));
    end;

  ffunctiontypename := n;

  lua_bytestovalue := n + '_bytestovalue';
  lua_valuetobytes := n + '_valuetobytes';
end;

function t_custom_type.getScript: string;
begin
  if ((f_custom_type_type = ctt_auto_assembler) or (f_custom_type_type = ctt_lua_script)) and
    (currentscript <> nil) then
    Result := currentscript.Text
  else
    Result := '';
end;

procedure t_custom_type.convert_integer_to_data_lua(i: integer; output: pbytearray;
  address: ptruint);
var
  L: PLua_State;
  r: integer;
  c, b: integer;
begin
  {$ifndef jni}
  l := lua_vm;

  if lua_valuetobytesfunctionid = -1 then
  begin
    lua_getglobal(lua_vm, PChar(lua_valuetobytes));
    lua_valuetobytesfunctionid := luaL_ref(lua_vm, LUA_REGISTRYINDEX);
  end;
  lua_settop(L, 0);
  lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, lua_valuetobytesfunctionid);
  lua_pushinteger(L, i);
  lua_pushinteger(L, address);
  if lua_pcall(l, 2, min(16, bytesize), 0) = 0 then
  begin
    r := lua_gettop(L);
    if r > 0 then
    begin
      if lua_istable(L, 1) then
        read_bytes_from_table(L, 1, @output[0], bytesize)
      else
      begin
        b := 0;
        for c := -r to -1 do
        begin
          output[b] := lua_tointeger(L, c);
          Inc(b);
        end;
      end;

      lua_pop(L, r);
    end;
  end;

  {$endif}

end;

procedure t_custom_type.convert_integer_to_data(i: integer; output: pointer; address: ptruint);
var
  f: single;
begin
  if f_script_uses_string then exit;

  if script_uses_float then
  begin
    f := i;
    i := pdword(@f)^;
  end;

  if assigned(reverseroutine) then
  begin
    if f_script_uses_c_decl then
      t_reverse_conversion_routine2(reverseroutine)(i, address, output)
    else
      t_reverse_conversion_routine(reverseroutine)(i, output);
  end
  else
  begin

    if f_custom_type_type = ctt_lua_script then
      convert_integer_to_data_lua(i, output, address);
  end;
end;

function t_custom_type.convert_data_to_integer_lua(Data: pbytearray; address: ptruint): integer;
var
  L: PLua_State;
  i: integer;
begin
  {$IFNDEF jni}
  l := lua_vm;

  Result := 0;

  if lua_bytestovaluefunctionid = -1 then
  begin
    lua_getglobal(lua_vm, PChar(lua_bytestovalue));
    lua_bytestovaluefunctionid := luaL_ref(lua_vm, LUA_REGISTRYINDEX);
  end;

  lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, lua_bytestovaluefunctionid);

  for i := 0 to bytesize - 1 do
    lua_pushinteger(L, Data[i]);

  lua_pushinteger(L, address);

  lua_call(L, bytesize + 1, 1);
  Result := lua_tointeger(L, -1);

  lua_pop(L, lua_gettop(l));

  {$ENDIF}

end;

function t_custom_type.convert_data_to_integer(Data: pointer; address: ptruint): integer;
var
  i: dword;
  f: single absolute i;
begin
  if f_script_uses_string then exit(0);
  if assigned(routine) then
  begin
    if f_script_uses_c_decl then
      Result := t_conversion_routine2(routine)(Data, address)
    else
      Result := t_conversion_routine(routine)(Data);
  end
  else
  begin

    if f_custom_type_type = ctt_lua_script then
      Result := convert_data_to_integer_lua(Data, address)
    else
      Result := 0;
  end;

  if f_script_uses_float then
  begin
    i := Result;
    Result := trunc(f);
  end;
end;

procedure t_custom_type.convert_float_to_data_lua(f: single; output: pbytearray; address: ptruint);
var
  L: PLua_State;
  r: integer;
  c, b: integer;
begin
  {$IFNDEF jni}
  l := lua_vm;

  if lua_valuetobytesfunctionid = -1 then
  begin
    lua_getglobal(L, PChar(lua_valuetobytes));
    lua_valuetobytesfunctionid := luaL_ref(lua_vm, LUA_REGISTRYINDEX);
  end;

  lua_settop(L, 0);
  lua_rawgeti(L, LUA_REGISTRYINDEX, lua_valuetobytesfunctionid);
  lua_pushnumber(L, f);
  lua_pushinteger(L, address);
  if lua_pcall(l, 2, min(16, bytesize), 0) = 0 then
  begin
    r := lua_gettop(L);
    if r > 0 then
    begin
      if lua_istable(L, 1) then
        read_bytes_from_table(L, 1, @output[0], bytesize)
      else
      begin
        b := 0;
        for c := -r to -1 do
        begin
          output[b] := lua_tointeger(L, c);
          Inc(b);
        end;
      end;

      lua_pop(L, r);
    end;
  end;

  {$ENDIF}
end;

procedure t_custom_type.convert_float_to_data(f: single; output: pointer; address: ptruint);
var
  i: integer;
begin
  if f_script_uses_string then exit;

  i := pdword(@f)^;

  if not script_uses_float then
    i := trunc(f);

  if assigned(reverseroutine) then
  begin
    if f_script_uses_c_decl then
      t_reverse_conversion_routine2(reverseroutine)(i, address, output)
    else
      t_reverse_conversion_routine(reverseroutine)(i, output);
  end
  else
  begin

    if f_custom_type_type = ctt_lua_script then
      convert_float_to_data_lua(f, output, address);
  end;
end;

function t_custom_type.convert_data_to_float_lua(Data: PByteArray; address: ptruint): single;
var
  L: PLua_State;
  i: integer;
begin
  {$IFNDEF jni}
  l := lua_vm;

  if lua_bytestovaluefunctionid = -1 then
  begin
    lua_getglobal(L, PChar(lua_bytestovalue));
    lua_bytestovaluefunctionid := luaL_ref(L, LUA_REGISTRYINDEX);
  end;

  lua_rawgeti(L, LUA_REGISTRYINDEX, lua_bytestovaluefunctionid);

  for i := 0 to bytesize - 1 do
    lua_pushinteger(L, Data[i]);

  lua_pushinteger(L, address);

  lua_call(L, bytesize + 1, 1);
  Result := lua_tonumber(L, -1);

  lua_pop(L, lua_gettop(l));

  {$ENDIF}

end;

function t_custom_type.convert_data_to_float(Data: pointer; address: ptruint): single;
var
  i: dword;
  f: single absolute i;
begin
  if f_script_uses_string then exit(0);

  if assigned(routine) then
  begin
    if f_script_uses_c_decl then
      i := t_conversion_routine2(routine)(Data, address)
    else
      i := t_conversion_routine(routine)(Data);

    if not f_script_uses_float then
      f := i;
  end
  else
  begin

    if f_custom_type_type = ctt_lua_script then
      f := convert_data_to_float_lua(Data, address)
    else
      f := 0;
  end;

  Result := f;
end;

function t_custom_type.convert_data_to_string(Data: pointer; address: ptruint): string;
var
  output: pchar;
begin
  Result := '';
  if assigned(routine) then
  begin
    try
      getmem(output, textbuffersize);
      t_conversion_routine_string(routine)(Data, address, output);
      Result := output;
    finally
      freemem(output);
    end;
  end
  else
  begin

    if f_custom_type_type = ctt_lua_script then
      exit(convert_data_to_string_lua(Data, address))
    else
      exit('');
  end;
end;

function t_custom_type.convert_data_to_string_lua(Data: PByteArray; address: ptruint): string;
var
  L: PLua_State;
  i: integer;
begin
  {$IFNDEF jni}
  l := lua_vm;

  if lua_bytestovaluefunctionid = -1 then
  begin
    lua_getglobal(L, PChar(lua_bytestovalue));
    lua_bytestovaluefunctionid := luaL_ref(L, LUA_REGISTRYINDEX);
  end;

  lua_rawgeti(L, LUA_REGISTRYINDEX, lua_bytestovaluefunctionid);

  for i := 0 to bytesize - 1 do
    lua_pushinteger(L, Data[i]);

  lua_pushinteger(L, address);

  lua_call(L, bytesize + 1, 1);
  Result := Lua_ToString(L, -1);

  lua_pop(L, lua_gettop(l));

  {$ENDIF}

end;

procedure t_custom_type.convert_string_to_data(s: pchar; output: pointer; address: ptruint);
var
  i: integer;
begin
  if assigned(reverseroutine) then
    t_reverse_conversion_routine_string(reverseroutine)(s, address, output)
  else
  begin

    if f_custom_type_type = ctt_lua_script then
      convert_string_to_data_lua(s, output, address);
  end;
end;

procedure t_custom_type.convert_string_to_data_lua(s: pchar; output: pbytearray; address: ptruint);
var
  L: PLua_State;
  r: integer;
  c, b: integer;
begin
  {$IFNDEF jni}
  l := lua_vm;

  if lua_valuetobytesfunctionid = -1 then
  begin
    lua_getglobal(L, PChar(lua_valuetobytes));
    lua_valuetobytesfunctionid := luaL_ref(lua_vm, LUA_REGISTRYINDEX);
  end;
  lua_settop(L, 0);
  lua_rawgeti(L, LUA_REGISTRYINDEX, lua_valuetobytesfunctionid);
  lua_pushstring(L, s);
  lua_pushinteger(L, address);

  if lua_pcall(l, 2, min(16, bytesize), 0) = 0 then
  begin
    r := lua_gettop(L);
    if r > 0 then
    begin
      if lua_istable(L, 1) then
        read_bytes_from_table(L, 1, @output[0], bytesize)
      else
      begin
        b := 0;
        for c := -r to -1 do
        begin
          output[b] := lua_tointeger(L, c);
          Inc(b);
        end;
      end;

      lua_pop(L, r);
    end;
  end;

  {$ENDIF}
end;

procedure t_custom_type.convert_to_data(s: pchar; output: pointer; address: ptruint);
begin
  convert_string_to_data(s, output, address);
end;

procedure t_custom_type.convert_to_data(f: single; output: pointer; address: ptruint);
begin
  convert_float_to_data(f, output, address);
end;

procedure t_custom_type.convert_to_data(i: integer; output: pointer; address: ptruint);
begin
  convert_integer_to_data(i, output, address);
end;

procedure t_custom_type.unloadscript;
var
  enablepos, disablepos: integer;
begin
  {$IFNDEF jni}
  if f_custom_type_type = ctt_auto_assembler then
  begin
    routine := nil;
    reverseroutine := nil;

    if currentscript <> nil then
    begin
      getenableanddisablepos(currentscript, enablepos, disablepos);
      if disablepos >= 0 then
        auto_assemble(currentscript, False, False, False, True, t_disable_info(disableinfo));

      FreeAndNil(currentscript);
    end;
  end;
  {$ENDIF}

end;

procedure t_custom_type.setScript(script: string; luascript: boolean = False);
var
  i: integer;
  s: TStringList;
  error: pchar;

  returncount: integer;

  ftn, tn: pchar;

  oldname: string;
  oldfunctiontypename: string;
  newpreferedalignment, oldpreferedalignment: integer;
  old_script_uses_float, new_script_uses_float: boolean;
  old_script_uses_c_decl, new_script_uses_c_decl: boolean;
  old_script_uses_string, new_script_uses_string: boolean;
  newroutine, oldroutine: pointer;
  newreverseroutine, oldreverseroutine: pointer;
  new_byte_size, oldbytesize: integer;
  newstringsize, oldstringsize: integer;

  newdisableinfo: t_disable_info;
begin

  {$IFNDEF jni}
  oldname := fname;
  oldfunctiontypename := ffunctiontypename;
  oldroutine := routine;
  oldreverseroutine := reverseroutine;
  oldbytesize := bytesize;
  oldpreferedalignment := prefered_alignment;
  old_script_uses_float := f_script_uses_float;
  old_script_uses_c_decl := f_script_uses_c_decl;
  old_script_uses_string := f_script_uses_string;
  oldstringsize := textbuffersize;
  ;

  try

    if not luascript then
    begin
      s := TStringList.Create;
      try
        s.Text := script;

        newdisableinfo := t_disable_info.Create;

        if auto_assemble(s, False, True, False, True, newdisableinfo) then
        begin
          newpreferedalignment := -1;
          new_script_uses_float := False;
          new_script_uses_c_decl := False;
          new_script_uses_string := False;

          for i := 0 to length(newdisableinfo.allocs) - 1 do
          begin
            if uppercase(newdisableinfo.allocs[i].varname) = 'TYPENAME' then
              Name := PChar(newdisableinfo.allocs[i].address);

            if uppercase(newdisableinfo.allocs[i].varname) = 'CONVERTROUTINE' then
              newroutine := pointer(newdisableinfo.allocs[i].address);

            if uppercase(newdisableinfo.allocs[i].varname) = 'BYTESIZE' then
              new_byte_size := pinteger(newdisableinfo.allocs[i].address)^;

            if uppercase(newdisableinfo.allocs[i].varname) = 'PREFEREDALIGNMENT' then
              newpreferedalignment := pinteger(newdisableinfo.allocs[i].address)^;

            if uppercase(newdisableinfo.allocs[i].varname) = 'USESFLOAT' then
              new_script_uses_float := pbyte(newdisableinfo.allocs[i].address)^ <> 0;

            if uppercase(newdisableinfo.allocs[i].varname) = 'USESSTRING' then
              new_script_uses_string := pbyte(newdisableinfo.allocs[i].address)^ <> 0;

            if new_script_uses_string and
              (uppercase(newdisableinfo.allocs[i].varname) = 'MAXSTRINGSIZE') then
              newstringsize := pinteger(newdisableinfo.allocs[i].address)^;

            if uppercase(newdisableinfo.allocs[i].varname) = 'CALLMETHOD' then
              new_script_uses_c_decl := pbyte(newdisableinfo.allocs[i].address)^ <> 0;

            if uppercase(newdisableinfo.allocs[i].varname) = 'CONVERTBACKROUTINE' then
              newreverseroutine := pointer(newdisableinfo.allocs[i].address);
          end;

          if newpreferedalignment = -1 then
            newpreferedalignment := new_byte_size;

          unloadscript;

          bytesize := new_byte_size;
          textbuffersize := newstringsize;

          routine := newroutine;
          reverseroutine := newreverseroutine;

          prefered_alignment := newpreferedalignment;
          f_script_uses_float := new_script_uses_float;
          f_script_uses_c_decl := new_script_uses_c_decl;
          f_script_uses_string := new_script_uses_string;

          f_custom_type_type := ctt_auto_assembler;
          if currentscript <> nil then
            FreeAndNil(currentscript);

          currentscript := TStringList.Create;
          currentscript.Text := script;

          if disableinfo <> nil then
            FreeAndNil(disableinfo);

          disableinfo := newdisableinfo;
        end;

      finally
        s.Free;
      end;

    end
    else
    begin
      try
        lua_pop(lua_vm, lua_gettop(lua_vm));
        if lua_dostring(lua_vm, PChar(script)) = 0 then
        begin
          returncount := lua_gettop(lua_vm);
          if returncount < 3 then
            raise t_custom_type_exception.Create(
              rs_only_return_typename_bytecount_and_functiontypename);

          tn := lua.lua_tostring(lua_vm, 1);
          bytesize := lua_tointeger(lua_vm, 2);
          ftn := lua.lua_tostring(lua_vm, 3);

          if returncount >= 4 then
            f_script_uses_float := lua.lua_toboolean(lua_vm, 4);

          if returncount >= 5 then
            f_script_uses_string := lua.lua_toboolean(lua_vm, 5);

          if bytesize = 0 then raise t_custom_type_exception.Create(rs_bytesize_is0);
          if ftn = nil then raise t_custom_type_exception.Create(rs_invalid_functiontypename);
          if tn = nil then raise t_custom_type_exception.Create(rs_invalid_typename);

          Name := tn;
          functiontypename := ftn;

        end
        else
        begin

          if lua_gettop(lua_vm) > 0 then
          begin
            error := lua.lua_tostring(lua_vm, -1);
            raise t_custom_type_exception.Create(error);
          end else
            raise t_custom_type_exception.Create(rs_undefined_error);
        end;

      finally
        lua_pop(lua_vm, lua_gettop(lua_vm));
      end;

      f_custom_type_type := ctt_lua_script;
      if currentscript = nil then
        currentscript := TStringList.Create;

      currentscript.Text := script;

      lua_getglobal(lua_vm, PChar(lua_bytestovalue));
      lua_bytestovaluefunctionid := luaL_ref(lua_vm, LUA_REGISTRYINDEX);

      lua_getglobal(lua_vm, PChar(lua_valuetobytes));
      lua_valuetobytesfunctionid := luaL_ref(lua_vm, LUA_REGISTRYINDEX);

      lua_pop(lua_vm, lua_getTop(lua_vm));

    end;

  except
    on e: Exception do
    begin

      fname := oldname;
      ffunctiontypename := oldfunctiontypename;
      routine := oldroutine;
      reverseroutine := oldreverseroutine;
      bytesize := oldbytesize;
      textbuffersize := oldstringsize;
      prefered_alignment := oldpreferedalignment;
      f_script_uses_float := old_script_uses_float;
      f_script_uses_c_decl := old_script_uses_c_decl;
      f_script_uses_string := old_script_uses_string;

      raise t_custom_type_exception.Create(e.Message);
    end;
  end;
  {$ENDIF}
end;

constructor t_custom_type.create_type_from_lua_script(script: string);
begin
  inherited Create;
  lua_bytestovaluefunctionid := -1;
  lua_valuetobytesfunctionid := -1;

  setScript(script, True);

  custom_types.Add(self);
  max_custom_type_size := max(max_custom_type_size, bytesize);
end;

constructor t_custom_type.create_type_from_auto_assembler_script(script: string);
begin
  inherited Create;
  lua_bytestovaluefunctionid := -1;
  lua_valuetobytesfunctionid := -1;

  setScript(script);

  custom_types.Add(self);

  max_custom_type_size := max(max_custom_type_size, bytesize);
end;

procedure t_custom_type.remove;
var
  i: integer;
begin
  unloadscript;

  i := custom_types.IndexOf(self);
  if i <> -1 then
    custom_types.Delete(i);

  max_custom_type_size := 0;
  for i := 0 to custom_types.Count - 1 do
    max_custom_type_size := max(max_custom_type_size, t_custom_type(custom_types[i]).bytesize);

  mainform.refresh_custom_types;
end;

procedure t_custom_type.showDebugInfo;
var
  x, y: pointer;
begin

  {$IFNDEF jni}
  x := @routine;
  y := @reverseroutine;
  ShowMessage(format('routine=%p reverseroutine=%p', [x, y]));
  {$ENDIF}
end;

destructor t_custom_type.Destroy;
begin
  remove;

  inherited Destroy;
end;

function register_custom_type_lua(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  typename: string;
  bytecount: integer;
  f_bytestovalue: integer;
  bytestovalue: string;
  f_valuetobytes: integer;
  valuetobytes: string;

  isfloat: boolean;

  ct: t_custom_type;
begin
  {$IFNDEF jni}
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 4 then
  begin
    typename := Lua_ToString(L, 1);
    bytecount := lua_tointeger(L, 2);

    f_bytestovalue := 0;
    f_valuetobytes := 0;

    if lua_isfunction(L, 3) then
    begin
      lua_pushvalue(L, 3);
      f_bytestovalue := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
    if lua_isstring(L, 3) then
    begin
      bytestovalue := Lua_ToString(L, 3);
      lua_getglobal(L, PChar(bytestovalue));
      f_valuetobytes := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
    begin
      lua_pop(L, lua_gettop(L));
      lua_pushstring(L, rs_cth_parameter3_is_not_a_valid_function);
      lua_error(L);
      exit;
    end;

    if lua_isfunction(L, 4) then
    begin
      lua_pushvalue(L, 4);
      f_valuetobytes := luaL_ref(L, LUA_REGISTRYINDEX);

    end
    else
    if lua_isstring(L, 4) then
    begin
      valuetobytes := Lua_ToString(L, 4);
      lua_getglobal(lua_vm, PChar(valuetobytes));
      f_valuetobytes := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
    begin
      lua_pop(L, parameters);
      lua_pushstring(L, rs_cth_parameter4_is_not_a_valid_function);
      lua_error(L);
      exit;
    end;

    if parameters >= 5 then
      isfloat := lua_toboolean(L, 5)
    else
      isFloat := False;

    lua_pop(L, parameters);

    ct := get_custom_type_from_name(typename);
    if ct = nil then
      ct := t_custom_type.Create;

    ct.f_custom_type_type := ctt_lua_script;
    ct.lua_bytestovaluefunctionid := f_bytestovalue;
    ct.lua_valuetobytesfunctionid := f_valuetobytes;
    ct.Name := typename;
    ct.bytesize := bytecount;
    ct.script_uses_float := isfloat;

    custom_types.Add(ct);
    mainform.refresh_custom_types;

    luaclass_new_class(L, ct);
    Result := 1;
  end
  else
    lua_pop(L, parameters);
  {$ENDIF}
end;

function register_custom_type_auto_assembler(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  typename: string = '';
  bytecount: integer;
  script: string;
  ct: t_custom_type;

  s: TStringList;
  i: integer;
begin
  {$IFNDEF jni}
  Result := 0;
  bytecount := 1;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    typename := Lua_ToString(L, 1);
    bytecount := lua_tointeger(L, 2);
    script := Lua_ToString(L, 3);
  end
  else
  if parameters = 1 then
    script := Lua_ToString(L, 1)
  else
  begin
    lua_pop(L, parameters);
    lua_pushstring(L, rs_cth_invalid_number_of_parameters);
    lua_error(L);
    exit;
  end;

  lua_pop(L, parameters);

  try
    ct := t_custom_type.create_type_from_auto_assembler_script(script);
  except
    on e: Exception do
    begin
      lua_pushnil(L);
      lua_pushstring(L, e.message);
      exit(2);
    end;
  end;

  if parameters = 3 then
  begin
    ct.Name := typename;
    ct.bytesize := bytecount;
  end;

  mainform.refresh_custom_types;
  luaclass_new_class(L, ct);
  Result := 1;

  {$ENDIF}

end;

initialization
  custom_types := TList.Create;

finalization
  if custom_types <> nil then
    custom_types.Free;

end.
