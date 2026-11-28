unit LuaObject;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, Math, typinfo, Controls,
  ComCtrls, StdCtrls, Forms;

procedure initialize_lua_object;
procedure object_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

function lua_get_property(L: PLua_state): integer; cdecl;
function lua_set_property(L: PLua_state): integer; cdecl;

implementation

uses LuaClass, LuaHandler, pluginexports, LuaCaller, symbolhandler, LCLClasses, globals;

resourcestring
  rs_this_is_an_invalid_class_or_method_property = 'This is an invalid class or method property';
  rs_this_type_of_method = 'This type of method:';
  rs_is_not_yet_supported = ' is not yet supported';

function object_destroy(L: PLua_State): integer; cdecl;
var
  c: TObject;
  metatable: integer;
  i, Count: integer;
  proplist: PPropList;
  m: TMethod;
  ma: array of TMethod;
begin
  Result := 0;

  i := ifthen(lua_type(L, lua_upvalueindex(1)) = LUA_TUSERDATA, lua_upvalueindex(1), 1);
  c := lua_to_ce_user_data(L, i);
  lua_getmetatable(L, i);
  metatable := lua_gettop(L);

  try

    if (c is TCustomForm) and assigned(TCustomForm(c).OnDestroy) then
    begin
      try
        TCustomForm(c).OnDestroy(c);
      except

      end;
      TCustomForm(c) := nil;
    end;

    Count := GetPropList(c, proplist);
    for i := 0 to Count - 1 do
    begin
      if proplist[i]^.PropType.Kind = tkMethod then
      begin
        m := GetMethodProp(c, proplist[i]);

        if (proplist[i]^.Name = 'OnDestroy') then
        begin
          if (m.Code <> nil) and (m.Data <> nil) then
            TNotifyEvent(m)(c);
        end;

        cleanup_lua_call(m);
        m.Code := nil;
        m.Data := nil;
        SetMethodProp(c, proplist[i], m);
      end;
    end;

    c.Free;
  except
  end;

  if lua_type(L, metatable) = LUA_TTABLE then
  begin
    lua_pushstring(L, '__autodestroy');
    lua_pushboolean(L, False);
    lua_settable(L, metatable);

    lua_pushstring(L, '__destroyed');
    lua_pushboolean(L, True);
    lua_settable(L, metatable);
  end;
end;

function object_getClassName(L: PLua_state): integer; cdecl;
var
  c: TObject;
begin
  c := luaclass_get_class_object(L);
  lua_pushstring(L, c.ClassName);
  Result := 1;
end;

function object_field_address(L: PLua_state): integer; cdecl;
var
  c: TObject;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, ptruint(c.FieldAddress(lua_tostring(L, 1))));
  Result := 1;
end;

function object_method_address(L: PLua_state): integer; cdecl;
var
  c: TObject;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, ptruint(c.MethodAddress(lua_tostring(L, 1))));
  Result := 1;
end;

function object_method_name(L: PLua_state): integer; cdecl;
var
  c: TObject;
begin
  c := luaclass_get_class_object(L);
  lua_pushstring(L, c.MethodName(pointer(lua_tointeger(L, 1))));
  Result := 1;
end;

procedure object_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getClassName',
    object_getClassName);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'fieldAddress',
    object_field_address);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'methodAddress',
    object_method_address);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'methodName', object_method_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'destroy', object_destroy);
  luaclass_add_property_to_table(L, metatable, userdata, 'ClassName', object_getClassName, nil);

end;

function getPropertyList(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  c: TObject;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    c := lua_to_ce_user_data(L, -1);

    lua_pop(L, lua_gettop(l));

    luaclass_new_class(L, ce_get_propertylist(c));

    Result := 1;
  end else
    lua_pop(L, lua_gettop(l));
end;

function lua_get_property(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  c, c2: TObject;
  t: ptruint;
  p, v: string;

  svalue: string;

  size: integer;

  pinfo: PPropInfo;
  m: tmethod;
  kind: TTypeKind;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    if lua_isuserdata(L, 1) then
      c := lua_to_ce_user_data(L, 1)
    else
    if lua_isnumber(L, 1) then
      c := pointer(lua_tointeger(L, 1))
    else
    begin
      p := Lua_ToString(L, 1);
      if p <> '' then
        c := pointer(StrToInt64(p))
      else
        exit;
    end;

    p := Lua_ToString(L, 2);

    lua_pop(L, lua_gettop(l));

    pinfo := GetPropInfo(c, p);
    if pinfo <> nil then
    begin
      Result := 1;
      kind := pinfo^.PropType.Kind;
      case kind of
        tkInteger, tkInt64, tkQWord: lua_pushinteger(L, GetPropValue(c, p, False));
        tkBool: lua_pushboolean(L, GetPropValue(c, p, False));
        tkFloat: lua_pushnumber(L, GetPropValue(c, p, False));
        tkClass, tkObject: luaclass_new_class(L, GetObjectProp(c, p));
        tkMethod: lua_caller_push_method_property(L, GetMethodProp(c, p), pinfo.PropType.Name);
        tkSet: lua_pushstring(L, GetSetProp(c, pinfo, True));
        else
        begin
          v := GetPropValue(c, p, True);
          lua_pushstring(L, v);
        end;
      end;
    end
    else
    begin
      lua_pushnil(L);
      Result := 1;
    end;
  end;
end;

function lua_set_property(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  c, c2: TObject;
  p, v: string;
  pinfo: PPropInfo;
  f: integer;

  metatable: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    if lua_isuserdata(L, 1) then
      c := lua_to_ce_user_data(L, 1)
    else
    if lua_isnumber(L, 1) then
      c := pointer(lua_tointeger(L, 1))
    else
    begin
      p := Lua_ToString(L, 1);
      if p <> '' then
        c := pointer(StrToInt64(p));
    end;

    if threadsafetycheck and (c is TLCLComponent) then
    begin
      if GetCurrentThreadId <> MainThreadID then
      begin
        p := '';
        v := '';
        lua_pushstring(L, 'Error: GUI Control access outside of main thread (' +
          TComponent(c).Name + ':' + c.ClassName + ')');
        lua_error(L);
      end;
    end;

    p := Lua_ToString(L, 2);
    v := Lua_ToString(L, 3);

    try

      pinfo := GetPropInfo(c, p);
      if pinfo <> nil then
      begin

        case pinfo.PropType.Kind of
          tkInteger, tkInt64, tkQWord:
          begin

            try
              SetPropValue(c, p, v);
            except
              SetPropValue(c, p, lua_toInteger(L, 3));
            end;
          end;

          tkBool: SetPropValue(c, p, lua_toboolean(L, 3));
          tkFloat: SetPropValue(c, p, lua_tonumber(L, 3));
          tkClass, tkObject:
          begin
            c2 := lua_to_ce_user_data(L, 3);
            SetObjectProp(c, p, c2);
          end;
          tkset: SetSetProp(c, pinfo, v);
          tkMethod: lua_caller_set_method_property(L, c, p, pinfo.PropType.Name, 3);

          tkEnumeration:
          begin
            if lua_isnumber(L, 3) then
            begin
              v := GetEnumName(pinfo.PropType, lua_tointeger(L, 3));
              SetEnumProp(c, p, v);
            end
            else
              SetPropValue(c, p, v);
          end

          else
            SetPropValue(c, p, v)
        end;
      end
      else
      begin

        lua_getmetatable(L, 1);
        metatable := lua_gettop(L);

        lua_pushvalue(L, 2);
        lua_pushvalue(L, 3);
        lua_settable(L, metatable);

      end;
    except
    end;
  end;

  lua_pop(L, lua_gettop(l));
end;

function get_method_property(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  c: TObject;
  p: string;
  pi: ppropinfo;
  m: TMethod;

  c2: TObject;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 2 then
  begin
    if lua_isuserdata(L, 1) then
      c := lua_to_ce_user_data(L, 1)
    else
    if lua_isnumber(L, 1) then
      c := pointer(lua_tointeger(L, 1))
    else
    begin
      p := Lua_ToString(L, 1);
      if p <> '' then
        c := pointer(StrToInt64(p))
      else
        exit;
    end;

    p := Lua_ToString(L, 2);

    lua_pop(L, lua_gettop(L));

    m := GetMethodProp(c, p);

    pi := GetPropInfo(c, p);

    if (pi = nil) or (pi.proptype = nil) or (pi.PropType.Kind <> tkMethod) then
    begin
      raise Exception.Create(rs_this_is_an_invalid_class_or_method_property);
    end;

    if m.Data <> nil then
    begin
      lua_caller_push_method_property(L, m, pi.PropType.Name);
      Result := 1;
    end
    else
    begin
      lua_pushnil(L);
      Result := 1;
    end;
  end
  else
    lua_pop(L, lua_gettop(L));

end;

function set_method_property(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  c: TObject;
  p: string;

  pi: ppropinfo;

  lc: t_lua_caller;
  m: TMethod;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    if lua_isuserdata(L, 1) then
      c := lua_to_ce_user_data(L, 1)
    else
    if lua_isnumber(L, 1) then
      c := pointer(lua_tointeger(L, 1))
    else
    begin
      p := Lua_ToString(L, 1);
      if p <> '' then
        c := pointer(StrToInt64(p))
      else
        exit;
    end;

    p := Lua_ToString(L, 2);

    lc := t_lua_caller.Create;

    if lua_isfunction(L, 3) then
    begin
      lua_pushvalue(L, 3);
      lc.luaroutineindex := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
    if lua_isnil(L, 3) then
    begin

      lua_pop(L, lua_gettop(L));
      m.code := nil;
      m.Data := nil;
      luacaller.set_method_property(c, p, m);
      exit;
    end
    else
      lc.luaroutine := lua_tostring(L, 3);

    lua_pop(L, lua_gettop(L));

    pi := GetPropInfo(c, p);
    if (pi <> nil) and (pi.proptype <> nil) and (pi.PropType.Kind = tkMethod) then
    begin

      if pi.PropType.Name = 'TNotifyEvent' then
        m := tmethod(TNotifyEvent(lc.notify_event))
      else
      if pi.PropType.Name = 'TSelectionChangeEvent' then
        m := tmethod(TSelectionChangeEvent(lc.selection_change_event))
      else
      if pi.PropType.Name = 'TCloseEvent' then
        m := tmethod(TCloseEvent(lc.close_event))
      else
      if pi.PropType.Name = 'TMouseEvent' then
        m := tmethod(TMouseEvent(lc.MouseEvent()))
      else
      if pi.PropType.Name = 'TMouseMoveEvent' then
        m := tmethod(TMouseMoveEvent(lc.mouse_move_event))
      else
      if pi.PropType.Name = 'TMouseWheelUpDownEvent' then
        m := tmethod(TMouseWheelUpDownEvent(lc.mouse_wheel_up_down_event))
      else
      if pi.PropType.Name = 'TKeyPressEvent' then
        m := tmethod(TKeyPressEvent(lc.KeyPressEvent))
      else
      if pi.PropType.Name = 'TLVCheckedItemEvent' then
        m := tmethod(TLVCheckedItemEvent(lc.lv_checked_item_event))
      else
      begin
        lc.Free;
        raise Exception.Create(rs_this_type_of_method + pi.PropType.Name + rs_is_not_yet_supported);
      end;

      luacaller.set_method_property(c, p, m);

    end
    else
    begin
      lc.Free;
      raise Exception.Create(rs_this_is_an_invalid_class_or_method_property);
    end;

  end
  else
    lua_pop(L, lua_gettop(L));
end;

procedure initialize_lua_object;
begin
  lua_register(lua_vm, 'getPropertyList', getPropertyList);
  lua_register(lua_vm, 'setProperty', lua_set_property);
  lua_register(lua_vm, 'getProperty', lua_get_property);
  lua_register(lua_vm, 'setMethodProperty', set_method_property);
  lua_register(lua_vm, 'getMethodProperty', get_method_property);

  lua_register(lua_vm, 'object_getClassName', object_getClassName);
  lua_register(lua_vm, 'object_destroy', object_destroy);
end;

initialization
  luaclass_register(TObject, object_add_meta_data);

end.
