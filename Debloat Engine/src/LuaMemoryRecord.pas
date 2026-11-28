unit LuaMemoryRecord;

{$mode delphi}

interface

uses
  Classes, SysUtils, MemoryRecordUnit, plugin, pluginexports, lua, lualib,
  lauxlib, LuaHandler, LuaCaller, CEFuncProc, ComCtrls, Graphics, commonTypeDefs;

procedure initialize_lua_memory_record;

implementation

uses luaclass, LuaObject;

function memoryrecord_get_offset_count(L: PLUA_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushinteger(L, memrec.offset_count);
  Result := 1;
end;

function memoryrecord_set_offset_count(L: PLUA_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    memrec.offset_count := lua_tointeger(L, 1);
end;

function memoryrecord_get_offset(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
  index: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_toInteger(L, 1);
    lua_pushinteger(L, memrec.offsets[index].offset);
    Result := 1;
  end;
end;

function memoryrecord_set_offset(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
  index: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    index := lua_toInteger(L, 1);
    memrec.offsets[index].offset := lua_tointeger(L, 2);
  end;
end;

function memoryrecord_get_offset_text(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
  index: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_toInteger(L, 1);
    lua_pushstring(L, memrec.offsets[index].offset_text);
    Result := 1;
  end;
end;

function memoryrecord_set_offset_text(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
  index: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    index := lua_toInteger(L, 1);
    memrec.offsets[index].offset_text := Lua_ToString(L, 2);
  end;
end;

function memoryrecord_get_drop_down_value(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
  index: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_toInteger(L, 1);
    lua_pushstring(L, memrec.drop_down_value[index]);
    Result := 1;
  end;
end;

function memoryrecord_get_drop_down_description(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
  index: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_toInteger(L, 1);
    lua_pushstring(L, memrec.drop_down_description[index]);
    Result := 1;
  end;
end;

function memoryrecord_getchild(L: PLUA_State): integer; cdecl;
var
  memrec: t_memory_record;
  index: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_toInteger(L, 1);
    luaclass_new_class(L, memrec.Child[index]);
    Result := 1;
  end;
end;

function memoryrecord_set_description(L: PLUA_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    memrec.Description := lua_tostring(L, -1);
end;

function memoryrecord_get_description(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushstring(L, memrec.Description);
  Result := 1;
end;

function memoryrecord_get_current_address(L: PLua_state): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushinteger(L, memrec.get_real_address);
  Result := 1;
end;

function memoryrecord_get_address(L: PLua_state): integer; cdecl;
var
  memrec: t_memory_record;
  i: integer;
  tabletop: integer;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushstring(L, memrec.interpretableaddress);
  Result := 1;
  if memrec.is_pointer then
  begin
    lua_newtable(L);
    tabletop := lua_gettop(L);

    for i := 0 to memrec.offset_count - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_pushinteger(L, memrec.offsets[i].offset);
      lua_settable(L, tabletop);
    end;
    Result := 2;
  end;
end;

function memoryrecord_set_address(L: PLua_state): integer; cdecl;
var
  memrec: t_memory_record;
  i: integer;
  tabletop: integer;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin

    if lua_type(L, 1) = LUA_TNUMBER then
      memrec.interpretableaddress := inttohex(lua_tointeger(L, 1), 8)
    else
      memrec.interpretableaddress := Lua_ToString(L, 1);

    memrec.reinterpret_address(True);
    memrec.offset_count := 0;

    if lua_gettop(L) >= 2 then
    begin

      if lua_istable(L, 2) then
      begin
        i := lua_objlen(L, 2);
        if i > 512 then exit;

        memrec.offset_count := i;
        for i := 0 to memrec.offset_count - 1 do
        begin
          lua_pushinteger(L, i + 1);
          lua_gettable(L, 2);
          memrec.offsets[i].offset := lua_tointeger(L, -1);
          lua_pop(L, 1);
        end;
      end;
    end;
  end;
end;

function memoryrecord_get_address_old(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  memrec: pointer;
  address: ptruint;
  offsets: array of dword;
  offset_count: integer;
  i: integer;
  tabletop: integer;
begin
  Result := 0;

  offset_count := 0;
  setlength(offsets, 0);

  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    memrec := lua_to_ce_user_data(L, -1);
    lua_pop(L, parameters);

    if ce_memrec_get_address(memrec, @address, nil, 0, @offset_count) then
    begin
      lua_pushinteger(L, address);
      Result := 1;

      if offset_count > 0 then
      begin

        setlength(offsets, offset_count);
        ce_memrec_get_address(memrec, @address, @offsets[0], length(offsets), @offset_count);

        lua_newtable(L);
        tabletop := lua_gettop(L);

        lua_pushinteger(L, 1);
        lua_pushinteger(L, t_memory_record(memrec).get_base_address);
        lua_settable(L, tabletop);

        for i := 0 to offset_count - 1 do
        begin
          lua_pushinteger(L, i + 2);
          lua_pushinteger(L, offsets[i]);
          lua_settable(L, tabletop);
        end;

        Inc(Result, 1);
      end;

    end;

  end else
    lua_pop(L, parameters);
end;

function memoryrecord_set_address_old(L: PLua_State): integer; cdecl;
var
  memrec: pointer;
  parameters: integer;
  address: pchar;

  s: string;
  offsets: array of dword;
  i, j: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 2 then
  begin
    memrec := lua_to_ce_user_data(L, (-parameters));

    if lua_isstring(L, (-parameters) + 1) then
      address := lua.lua_tostring(L, (-parameters) + 1)
    else
    begin
      s := inttohex(lua_tointeger(L, (-parameters) + 1), 8);
      address := PChar(s);
    end;

    setlength(offsets, parameters - 2);
    j := 0;
    for i := (-parameters) + 2 to -1 do
    begin
      offsets[j] := lua_tointeger(L, i);
      Inc(j);
    end;

    lua_pop(L, parameters);

    ce_memrec_set_address(memrec, address, @offsets[0], length(offsets));
  end else
    lua_pop(L, parameters);
end;

function memoryrecord_get_type(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(memrec.VarType));
  Result := 1;
end;

function memoryrecord_set_type(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memrec.VarType := t_variable_type(lua_tointeger(L, -1));
end;

function memoryrecord_get_value(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushstring(L, memrec.Value);
  Result := 1;
end;

function memoryrecord_set_value(L: PLUA_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    memrec.Value := lua_tostring(L, -1);
end;

function memoryrecord_get_numerical_value(L: PLua_State): integer; cdecl;
var
  r: string;
  memrec: t_memory_record;

  vi64: qword;
  vd: double;

  validinteger: boolean;
  validdouble: boolean;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);
  r := memrec.Value;
  if memrec.show_as_hex then
    r := r + '$';

  try
    vi64 := strtoint64(r);
    validinteger := True;
  except
    validinteger := False;
  end;

  if memrec.show_as_hex then
  begin
    if validinteger then
    begin

      case memrec.VarType of
        vt_single:
        begin
          vd := psingle(@vi64)^;
          lua_pushnumber(L, vd);
          exit(1);
        end;

        vt_double:
        begin
          vd := pdouble(@vi64)^;
          lua_pushnumber(L, vd);
          exit(1);
        end;

        vt_custom:
        begin
          if memrec.CustomType.script_uses_float then
          begin
            vd := psingle(@vi64)^;
            lua_pushnumber(L, vd);
            exit(1);
          end
          else
          begin
            lua_pushnumber(L, vi64);
            exit(1);
          end;
        end;

        else
        begin
          lua_pushnumber(L, vi64);
          exit(1);
        end;
      end;
    end
    else
      exit(0);
  end
  else
  begin

    if (memrec.VarType in [vt_single, vt_double, vt_custom]) and
      ((memrec.vartype <> vt_custom) or memrec.CustomType.script_uses_float) then
    begin
      try
        vd := StrToFloat(r);
        lua_pushnumber(L, vd);
        exit(1);
      except
        exit(0);
      end;
    end;

    if validinteger then
    begin
      lua_pushinteger(L, vi64);
      exit(1);
    end;
  end;
end;

function memoryrecord_set_numerical_value(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
  vs: string;
  vd: double;
  vi64: qword absolute vd;
  vsi64: int64 absolute vd;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    if (memrec.VarType in [vt_single, vt_double, vt_custom]) and
      ((memrec.vartype <> vt_custom) or memrec.CustomType.script_uses_float) then
      vd := lua_tonumber(L, 1)
    else
      vi64 := lua_tointeger(L, 1);

    if memrec.show_as_hex then
      memrec.Value := IntToHex(vi64, 1)
    else
    begin
      if (memrec.VarType in [vt_single, vt_double, vt_custom]) and
        ((memrec.vartype <> vt_custom) or memrec.CustomType.script_uses_float) then
        memrec.Value := FloatToStr(vd)
      else
      begin
        if memrec.show_as_signed then
          memrec.Value := IntToStr(vsi64)
        else
          memrec.Value := IntToStr(vi64);
      end;
    end;

  end;
end;

function memoryrecord_get_script(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  if memrec.auto_assembler_data.script <> nil then
  begin
    lua_pushstring(L, memrec.auto_assembler_data.script.Text);
    Result := 1;
  end
  else
    Result := 0;
end;

function memoryrecord_set_script(L: PLUA_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);

  if (lua_gettop(L) >= 1) and (memrec.auto_assembler_data.script <> nil) then
    memrec.auto_assembler_data.script.Text := lua_tostring(L, -1);
end;

function memoryrecord_is_selected(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushboolean(L, memrec.isSelected);
  Result := 1;
end;

function memoryrecord_disable_without_execute(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  t_memory_record(luaclass_get_class_object(L)).disablewithoutexecute;
end;

function memoryrecord_set_active(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  Result := 0;
  memrec := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    memrec.active := lua_toboolean(L, 1);
end;

function memoryrecord_get_active(L: PLua_State): integer; cdecl;
var
  memrec: t_memory_record;
begin
  memrec := luaclass_get_class_object(L);
  lua_pushboolean(L, memrec.Active);
  Result := 1;
end;

function memoryrecord_freeze(L: PLua_State): integer; cdecl;
var
  memrec: pointer;
  parameters: integer;
  direction: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    memrec := lua_to_ce_user_data(L, -parameters);

    if parameters = 2 then
      direction := lua_tointeger(L, -1)
    else
      direction := 0;

    ce_memrec_freeze(memrec, direction);
  end;

  lua_pop(L, parameters);
end;

function memoryrecord_unfreeze(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
  direction: integer;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  memory_record.Active := False;
end;

function memoryrecord_set_color(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
  color: integer;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    color := lua_tointeger(L, -1);
    memory_record.Color := tcolor(color);
  end;
end;

function memoryrecord_append_to_entry(L: PLua_State): integer; cdecl;
var
  memrec1, memrec2: t_memory_record;
  parameters: integer;
begin
  Result := 0;

  memrec1 := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    memrec2 := lua_to_ce_user_data(L, -1);
    memrec1.treenode.MoveTo(memrec2.treenode, naAddChild);
    memrec2.set_visible_children_state;
  end;
end;

function memoryrecord_delete(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  memory_record.Free;
end;

function memoryrecord_reinterpret_address(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  memory_record.reinterpret_address(True);
end;

function memoryrecord_get_id(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushinteger(L, memory_record.id);
  Result := 1;
end;

function memoryrecord_create_hotkey(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
  hk: t_memory_record_hotkey;
  keys: t_key_combo;
  action: t_memrec_hotkey_action;
  Value, description: string;
  i: integer;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    if (not lua_istable(L, 1)) or (not lua_isnumber(L, 2)) then exit(0);

    for i := 0 to 4 do
    begin

      lua_pushinteger(L, i + 1);
      lua_gettable(L, 1);
      if lua_isnil(L, -1) then
      begin
        keys[i] := 0;
        lua_pop(L, 1);
        break;
      end
      else
      begin
        keys[i] := lua_tointeger(L, -1);
        lua_pop(L, 1);
      end;
    end;

    action := t_memrec_hotkey_action(lua_tointeger(L, 2));

    if lua_gettop(L) >= 3 then
      Value := Lua_ToString(L, 3)
    else
      Value := '';

    if lua_gettop(L) >= 4 then
      description := Lua_ToString(L, 4)
    else
      description := '';

    hk := memory_record.add_hotkey(keys, action, Value, description);
    Result := 1;
    luaclass_new_class(L, hk);
  end;

end;

function memoryrecord_get_hotkey_count(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushinteger(L, memory_record.hotkey_count);
  Result := 1;
end;

function memoryrecord_get_hotkey(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
  index: integer;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    luaclass_new_class(L, memory_record.Hotkey[index]);
    Result := 1;
  end;
end;

function memoryrecord_get_hotkey_by_id(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  memory_record: t_memory_record;
  id: integer;
  i: integer;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    id := lua_tointeger(L, -1);

    for i := 0 to memory_record.hotkey_count - 1 do
      if memory_record.Hotkey[i].id = id then
      begin
        luaclass_new_class(L, memory_record.Hotkey[i]);
        Result := 1;
        exit;
      end;
  end;
end;

function memoryrecord_string_get_size(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushinteger(L, memory_record.Extra.stringData.length);
  Result := 1;
end;

function memoryrecord_string_set_size(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memory_record.Extra.stringData.length := lua_tointeger(L, -1);

end;

function memoryrecord_string_get_unicode(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushboolean(L, memory_record.Extra.stringData.unicode);
  Result := 1;
end;

function memoryrecord_string_set_unicode(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memory_record.Extra.stringData.unicode := lua_toboolean(L, -1);

  if memory_record.Extra.stringData.Unicode then
    memory_record.Extra.stringData.codepage := False;
end;

function memoryrecord_string_get_code_page(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushboolean(L, memory_record.Extra.stringData.CodePage);
  Result := 1;
end;

function memoryrecord_string_set_code_page(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memory_record.Extra.stringData.CodePage := lua_toboolean(L, -1);

  if memory_record.Extra.stringData.CodePage then
    memory_record.Extra.stringData.unicode := False;
end;

function memoryrecord_binary_get_startbit(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushinteger(L, memory_record.Extra.bit_data.bit);
  Result := 1;
end;

function memoryrecord_binary_set_startbit(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memory_record.Extra.bit_data.bit := lua_tointeger(L, -1);
end;

function memoryrecord_binary_get_size(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushinteger(L, memory_record.Extra.bit_data.bitlength);
  Result := 1;
end;

function memoryrecord_binary_set_size(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memory_record.Extra.bit_data.bitlength := lua_tointeger(L, -1);
end;

function memoryrecord_aob_get_size(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  memory_record := luaclass_get_class_object(L);
  lua_pushinteger(L, memory_record.Extra.byteData.bytelength);
  Result := 1;
end;

function memoryrecord_aob_set_size(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memory_record.Extra.byteData.bytelength := lua_tointeger(L, -1);
end;

function memoryrecord_on_activate(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin

    cleanup_lua_call(tmethod(memory_record.onActivate));
    memory_record.onActivate := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      memory_record.onActivate := lc.memory_record_activate_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      memory_record.onActivate := lc.memory_record_activate_event;
    end;

  end;
end;

function memoryrecord_on_deactivate(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(memory_record.onDeactivate));
    memory_record.onDeactivate := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      memory_record.onDeactivate := lc.memory_record_activate_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      memory_record.onDeactivate := lc.memory_record_activate_event;
    end;

  end;
end;

function memoryrecord_on_destroy(L: PLua_State): integer; cdecl;
var
  memory_record: t_memory_record;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  memory_record := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(memory_record.onDestroy));
    memory_record.onDestroy := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      memory_record.onDestroy := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      memory_record.onDestroy := lc.notify_event;
    end;
  end;
end;

function memoryrecord_begin_edit(L: PLua_State): integer; cdecl;
begin
  t_memory_record(luaclass_get_class_object(L)).beginEdit;
  exit(0);
end;

function memoryrecord_end_edit(L: PLua_State): integer; cdecl;
begin
  t_memory_record(luaclass_get_class_object(L)).endEdit;
  exit(0);
end;

procedure memoryrecord_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
var
  record_entry: t_record_entry;
  record_entries: t_record_entries;
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setDescription',
    memoryrecord_set_description);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getDescription',
    memoryrecord_get_description);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAddress',
    memoryrecord_get_address);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setAddress',
    memoryrecord_set_address);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOffsetCount',
    memoryrecord_get_offset_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOffsetCount',
    memoryrecord_set_offset_count);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOffset',
    memoryrecord_get_offset);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOffset',
    memoryrecord_set_offset);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCurrentAddress',
    memoryrecord_get_current_address);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getType', memoryrecord_get_type);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setType', memoryrecord_set_type);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getValue', memoryrecord_get_value);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setValue', memoryrecord_set_value);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getScript',
    memoryrecord_get_script);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setScript',
    memoryrecord_set_script);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getActive',
    memoryrecord_get_active);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setActive',
    memoryrecord_set_active);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'disableWithoutExecute',
    memoryrecord_disable_without_execute);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getChild', memoryrecord_getChild);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'isSelected',
    memoryrecord_is_selected);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'appendToEntry',
    memoryrecord_append_to_entry);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', memoryrecord_delete);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'reinterpret',
    memoryrecord_reinterpret_address);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getHotkeyCount',
    memoryrecord_get_hotkey_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getHotkey',
    memoryrecord_get_hotkey);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getHotkeyByID',
    memoryrecord_get_hotkey_by_id);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'createHotkey',
    memoryrecord_create_hotkey);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginEdit',
    memoryrecord_begin_edit);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endEdit', memoryrecord_end_edit);

  luaclass_add_property_to_table(L, metatable, userdata, 'Description',
    memoryrecord_get_description, memoryrecord_set_description);
  luaclass_add_property_to_table(L, metatable, userdata, 'Address',
    memoryrecord_get_address, memoryrecord_set_address);
  luaclass_add_property_to_table(L, metatable, userdata, 'CurrentAddress',
    memoryrecord_get_current_address, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Type', memoryrecord_get_type,
    memoryrecord_set_type);
  luaclass_add_property_to_table(L, metatable, userdata, 'Value',
    memoryrecord_get_value, memoryrecord_set_value);
  luaclass_add_property_to_table(L, metatable, userdata, 'NumericalValue',
    memoryrecord_get_numerical_value, memoryrecord_set_numerical_value);
  luaclass_add_property_to_table(L, metatable, userdata, 'Script', memoryrecord_get_script,
    memoryrecord_set_script);
  luaclass_add_property_to_table(L, metatable, userdata, 'Active', memoryrecord_get_active,
    memoryrecord_set_active);
  luaclass_add_property_to_table(L, metatable, userdata, 'Selected',
    memoryrecord_is_selected, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'HotkeyCount',
    memoryrecord_get_hotkey_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Hotkey', memoryrecord_get_hotkey);

  luaclass_add_property_to_table(L, metatable, userdata, 'OffsetCount',
    memoryrecord_get_offset_count, memoryrecord_set_offset_count);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Offset',
    memoryrecord_get_offset, memoryrecord_set_offset);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'OffsetText',
    memoryrecord_get_offset_text, memoryrecord_set_offset_text);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'DropDownValue',
    memoryrecord_get_drop_down_value, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'DropDownDescription',
    memoryrecord_get_drop_down_description, nil);

  luaclass_add_property_to_table(L, metatable, userdata, 'Active', memoryrecord_get_active,
    memoryrecord_set_active);

  record_entries := t_record_entries.Create;

  record_entry.Name := 'Size';
  record_entry.getf := memoryrecord_string_get_size;
  record_entry.setf := memoryrecord_string_set_size;
  record_entries.add(record_entry);

  record_entry.Name := 'Unicode';
  record_entry.getf := memoryrecord_string_get_unicode;
  record_entry.setf := memoryrecord_string_set_unicode;
  record_entries.add(record_entry);

  record_entry.Name := 'Codepage';
  record_entry.getf := memoryrecord_string_get_code_page;
  record_entry.setf := memoryrecord_string_set_code_page;
  record_entries.add(record_entry);

  luaclass_add_record_property_to_table(L, metatable, userdata, 'String', record_entries);

  record_entries.Clear;
  record_entry.Name := 'Startbit';
  record_entry.getf := memoryrecord_binary_get_startbit;
  record_entry.setf := memoryrecord_binary_set_startbit;
  record_entries.add(record_entry);

  record_entry.Name := 'Size';
  record_entry.getf := memoryrecord_binary_get_size;
  record_entry.setf := memoryrecord_binary_set_size;
  record_entries.add(record_entry);
  luaclass_add_record_property_to_table(L, metatable, userdata, 'Binary', record_entries);

  record_entries.Clear;
  record_entry.Name := 'Size';
  record_entry.getf := memoryrecord_aob_get_size;
  record_entry.setf := memoryrecord_aob_set_size;
  record_entries.add(record_entry);
  luaclass_add_record_property_to_table(L, metatable, userdata, 'Aob', record_entries);
  record_entries.Free;

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Child',
    memoryrecord_getchild, nil);
  luaclass_set_default_array_property(L, metatable, userdata, memoryrecord_getchild, nil);

end;

procedure initialize_lua_memory_record;
begin
  lua_register(lua_vm, 'memoryrecord_setDescription', memoryrecord_set_description);
  lua_register(lua_vm, 'memoryrecord_getDescription', memoryrecord_get_description);
  lua_register(lua_vm, 'memoryrecord_getAddress', memoryrecord_get_address_old);
  lua_register(lua_vm, 'memoryrecord_setAddress', memoryrecord_set_address_old);
  lua_register(lua_vm, 'memoryrecord_getType', memoryrecord_get_type);
  lua_register(lua_vm, 'memoryrecord_setType', memoryrecord_set_type);
  lua_register(lua_vm, 'memoryrecord_getValue', memoryrecord_get_value);
  lua_register(lua_vm, 'memoryrecord_setValue', memoryrecord_set_value);
  lua_register(lua_vm, 'memoryrecord_getScript', memoryrecord_get_script);
  lua_register(lua_vm, 'memoryrecord_setScript', memoryrecord_set_script);
  lua_register(lua_vm, 'memoryrecord_isActive', memoryrecord_get_active);
  lua_register(lua_vm, 'memoryrecord_isSelected', memoryrecord_is_selected);
  lua_register(lua_vm, 'memoryrecord_freeze', memoryrecord_freeze);
  lua_register(lua_vm, 'memoryrecord_unfreeze', memoryrecord_unfreeze);
  lua_register(lua_vm, 'memoryrecord_setColor', memoryrecord_set_color);
  lua_register(lua_vm, 'memoryrecord_appendToEntry', memoryrecord_append_to_entry);
  lua_register(lua_vm, 'memoryrecord_delete', memoryrecord_delete);

  lua_register(lua_vm, 'memoryrecord_string_getSize', memoryrecord_string_get_size);
  lua_register(lua_vm, 'memoryrecord_string_setSize', memoryrecord_string_set_size);
  lua_register(lua_vm, 'memoryrecord_string_getUnicode', memoryrecord_string_get_unicode);
  lua_register(lua_vm, 'memoryrecord_string_setUnicode', memoryrecord_string_set_unicode);
  lua_register(lua_vm, 'memoryrecord_binary_getStartbit', memoryrecord_binary_get_startbit);
  lua_register(lua_vm, 'memoryrecord_binary_setStartbit', memoryrecord_binary_set_startbit);
  lua_register(lua_vm, 'memoryrecord_binary_getSize', memoryrecord_binary_get_size);
  lua_register(lua_vm, 'memoryrecord_binary_setSize', memoryrecord_binary_set_size);
  lua_register(lua_vm, 'memoryrecord_aob_getSize', memoryrecord_aob_get_size);
  lua_register(lua_vm, 'memoryrecord_aob_setSize', memoryrecord_aob_set_size);

  lua_register(lua_vm, 'memoryrecord_getID', memoryrecord_get_id);
  lua_register(lua_vm, 'memoryrecord_getHotkeyCount', memoryrecord_get_hotkey_count);
  lua_register(lua_vm, 'memoryrecord_getHotkey', memoryrecord_get_hotkey);
  lua_register(lua_vm, 'memoryrecord_getHotkeyByID', memoryrecord_get_hotkey_by_id);
  lua_register(lua_vm, 'memoryrecord_onActivate', memoryrecord_on_activate);
  lua_register(lua_vm, 'memoryrecord_onDeactivate', memoryrecord_on_deactivate);
  lua_register(lua_vm, 'memoryrecord_onDestroy', memoryrecord_on_destroy);

end;

initialization
  luaclass_register(t_memory_record, memoryrecord_add_meta_data);

end.
