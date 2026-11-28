unit LuaClass;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, lua, lauxlib, lualib, Math, AvgLvlTree, syncobjs;

type
  t_add_meta_data_function = procedure(L: PLua_state; metatable: integer; userdata: integer);

type
  t_record_entry = record
    Name: string;
    getf: lua_CFunction;
    setf: lua_CFunction;
  end;

  t_record_entries = class
  private
    list: array of t_record_entry;
    function getEntry(index: integer): t_record_entry;
    procedure setEntry(index: integer; e: t_record_entry);
    function getCount: integer;
  public
    procedure add(r: t_record_entry);
    procedure Clear;
    property Items[Index: integer]: t_record_entry read getEntry write setEntry; default;
    property Count: integer read getCount;
  end;

function luaclass_create_meta_table(L: Plua_State; garbagecollectable: boolean = False): integer;

procedure luaclass_add_class_function_to_table(L: PLua_State; metatable: integer;
  userdata: integer; functionname: string; f: lua_CFunction);
procedure luaclass_add_property_to_table(L: PLua_State; metatable: integer;
  userdata: integer; propertyname: string; getfunction: lua_CFunction; setfunction: lua_CFunction);
procedure luaclass_set_default_array_property(L: PLua_State; metatable: integer;
  userdata: integer; getf, setf: lua_CFunction);
procedure luaclass_set_default_string_array_property(L: PLua_State;
  metatable: integer; userdata: integer; getf, setf: lua_CFunction);

procedure luaclass_add_array_property_to_table(L: PLua_State; metatable: integer;
  userdata: integer; propertyname: string; getf: lua_CFunction; setf: lua_CFunction = nil);
procedure luaclass_add_record_property_to_table(L: PLua_State; metatable: integer;
  userdata: integer; propertyname: string; record_entries: t_record_entries);

procedure luaclass_set_auto_destroy(L: PLua_State; metatable: integer; state: boolean);

function luaclass_get_class_object(L: PLua_state; param_start: pinteger = nil;
  paramcount: pinteger = nil): pointer;

procedure luaclass_new_class(L: PLua_State; o: TObject; garbagecollectable: boolean = False);
  overload;
procedure luaclass_new_class(L: PLua_State; o: pointer;
  initial_add_meta_data_function: t_add_meta_data_function; garbagecollectable: boolean = False);
  overload;
procedure luaclass_new_class(L: PLua_State; o: TObject;
  initial_add_meta_data_function: t_add_meta_data_function; garbagecollectable: boolean = False);
  overload;
procedure luaclass_new_class_function(L: PLua_State;
  initial_add_meta_data_function: t_add_meta_data_function; garbagecollectable: boolean = False);

procedure luaclass_register(c: TClass; initial_add_meta_data_function: t_add_meta_data_function);

procedure luaclass_push_class(L: PLua_State; o: TObject); stdcall;

implementation

uses LuaClassArray, LuaObject, LuaComponent, luahandler;

var
  lookuphelp: TPointerToPointerTree;
  lookuphelp2: TPointerToPointerTree;
  lookuphelp2MREW: TMultiReadExclusiveWriteSynchronizer;
  objectcomparefunctionref: integer = 0;

type
  t_classlistentry = record
    c: TClass;
    f: t_add_meta_data_function;
  end;
  p_class_list_entry = ^t_classlistentry;

resourcestring
  rs_invalid_class_object = 'Invalid class object';

function t_record_entries.getEntry(index: integer): t_record_entry;
begin
  if index < length(list) then
    Result := list[index]
  else
  begin
    Result.Name := '';
    Result.getf := nil;
    Result.setf := nil;
  end;
end;

procedure t_record_entries.setEntry(index: integer; e: t_record_entry);
begin
  if index < length(list) then
    list[index] := e;
end;

procedure t_record_entries.add(r: t_record_entry);
begin
  setlength(list, length(list) + 1);
  list[length(list) - 1] := r;
end;

procedure t_record_entries.Clear;
begin
  setlength(list, 0);
end;

function t_record_entries.getCount: integer;
begin
  Result := length(list);
end;

procedure luaclass_register(c: TClass; initial_add_meta_data_function: t_add_meta_data_function);
var
  cle: p_class_list_entry;
  t: TClass;
begin
  if lookuphelp = nil then
  begin
    lookuphelp := TPointerToPointerTree.Create;
    lookuphelp2 := TPointerToPointerTree.Create;
    lookuphelp2MREW := TMultiReadExclusiveWriteSynchronizer.Create;
  end;

  getmem(cle, sizeof(t_classlistentry));

  cle.c := c;
  cle.f := initial_add_meta_data_function;

  lookuphelp.Values[c] := cle;
end;

function find_best_class_for_object(O: TObject): t_add_meta_data_function;
var
  best: p_class_list_entry;
  oclass: Tclass;
begin
  Result := nil;
  if o = nil then exit;

  oclass := o.ClassType;

  best := lookuphelp.Values[oclass];
  if best <> nil then exit(best^.f);

  lookuphelp2MREW.beginread;
  best := lookuphelp2.values[oclass];
  lookuphelp2MREW.endread;
  if best <> nil then exit(best^.f);

  oclass := oclass.ClassParent;
  while oclass <> nil do
  begin
    best := lookuphelp.Values[oclass];
    if best <> nil then
    begin

      lookuphelp2MREW.Beginwrite;
      lookuphelp2.values[o.classtype] := best;
      lookuphelp2MREW.endwrite;
      exit(best^.f);
    end;
    oclass := oclass.ClassParent;
  end;
end;

procedure luaclass_new_class_function(L: PLua_State;
  initial_add_meta_data_function: t_add_meta_data_function; garbagecollectable: boolean = False);
var
  userdata, metatable: integer;
begin

  if Assigned(initial_add_meta_data_function) then
  begin
    userdata := lua_gettop(L);

    metatable := luaclass_create_meta_table(L, garbagecollectable);
    initial_add_meta_data_function(L, metatable, userdata);

    lua_setmetatable(L, userdata);
  end;
end;

procedure luaclass_new_class(L: PLua_State; o: pointer;
  initial_add_meta_data_function: t_add_meta_data_function; garbagecollectable: boolean = False);
begin
  if (o <> nil) and (Assigned(initial_add_meta_data_function)) then
  begin
    lua_newuserdata(L, o);
    luaclass_new_class_function(L, initial_add_meta_data_function);
  end
  else
    lua_pushnil(L);
end;

procedure luaclass_new_class(L: PLua_State; o: TObject;
  initial_add_meta_data_function: t_add_meta_data_function; garbagecollectable: boolean = False);
begin
  luaclass_new_class(L, pointer(o), initial_add_meta_data_function, garbagecollectable);
end;

procedure luaclass_new_class(L: PLua_State; o: TObject; garbagecollectable: boolean = False);
  overload;
var
  initial_add_meta_data_function: t_add_meta_data_function;
begin
  if o <> nil then
  begin
    initial_add_meta_data_function := find_best_class_for_object(o);
    luaclass_new_class(L, o, initial_add_meta_data_function, garbagecollectable);
  end
  else
    lua_pushnil(L);
end;

procedure luaclass_push_class(L: PLua_State; o: TObject); stdcall;
begin
  luaclass_new_class(L, o);
end;

function luaclass_get_class_object(L: PLua_state; param_start: pinteger = nil;
  paramcount: pinteger = nil): pointer;
var
  t: integer;
  u: pointer;
begin
  Result := nil;
  if lua_type(L, lua_upvalueindex(1)) = LUA_TUSERDATA then
  begin
    u := lua_touserdata(L, lua_upvalueindex(1));
    Result := ppointer(u)^;
    if assigned(param_start) then
      param_start^ := 1;

    if assigned(paramcount) then
      paramcount^ := lua_gettop(L);
  end
  else
  if lua_gettop(L) >= 1 then
  begin
    t := lua_type(L, 1);
    if t in [LUA_TUSERDATA, LUA_TLIGHTUSERDATA] then
    begin
      u := lua_touserdata(L, 1);
      if t = LUA_TUSERDATA then
        Result := ppointer(u)^
      else
        Result := u;

      if assigned(param_start) then
        param_start^ := 2;

      if assigned(paramcount) then
        paramcount^ := lua_gettop(L) - 1;
    end;
  end;

  if Result = nil then
    raise Exception.Create(rs_invalid_class_object);
end;

procedure luaclass_set_default_string_array_property(L: PLua_State;
  metatable: integer; userdata: integer; getf, setf: lua_CFunction);
begin
  lua_pushstring(L, '__defaultstringgetindexhandler');
  if assigned(getf) then
  begin
    lua_pushvalue(L, userdata);
    lua_pushcclosure(L, getf, 1);
  end
  else
    lua_pushnil(L);

  lua_settable(L, metatable);

  lua_pushstring(L, '__defaultstringsetindexhandler');
  if assigned(setf) then
  begin
    lua_pushvalue(L, userdata);
    lua_pushcclosure(L, setf, 1);
  end
  else
    lua_pushnil(L);

  lua_settable(L, metatable);

end;

procedure luaclass_set_default_array_property(L: PLua_State; metatable: integer;
  userdata: integer; getf, setf: lua_CFunction);
begin
  lua_pushstring(L, '__defaultintegergetindexhandler');
  if assigned(getf) then
  begin
    lua_pushvalue(L, userdata);
    lua_pushcclosure(L, getf, 1);
  end
  else
    lua_pushnil(L);

  lua_settable(L, metatable);

  lua_pushstring(L, '__defaultintegersetindexhandler');
  if assigned(setf) then
  begin
    lua_pushvalue(L, userdata);
    lua_pushcclosure(L, setf, 1);
  end
  else
    lua_pushnil(L);

  lua_settable(L, metatable);

end;

procedure luaclass_add_record_property_to_table(L: PLua_State; metatable: integer;
  userdata: integer; propertyname: string; record_entries: t_record_entries);
var
  t, metatable2: integer;
  i: integer;
begin
  lua_pushstring(L, propertyname);
  lua_newtable(L);
  t := lua_gettop(L);

  metatable2 := luaclass_create_meta_table(L);

  lua_pushstring(L, '__norealclass');
  lua_pushboolean(L, True);
  lua_settable(L, metatable2);

  for i := 0 to record_entries.Count - 1 do
    luaclass_add_property_to_table(L, metatable2, userdata, record_entries[i].Name,
      record_entries[i].getf, record_entries[i].setf);

  lua_setmetatable(L, t);

  lua_settable(L, metatable);
end;

procedure luaclass_add_array_property_to_table(L: PLua_State; metatable: integer;
  userdata: integer; propertyname: string; getf: lua_CFunction; setf: lua_CFunction = nil);
var
  t: integer;
begin
  lua_pushstring(L, propertyname);
  lua_newtable(L);

  t := lua_gettop(L);

  luaclassarray_create_meta_table(L, userdata, getf, setf);
  lua_setmetatable(L, t);

  lua_settable(L, metatable);
end;

procedure luaclass_add_property_to_table(L: PLua_State; metatable: integer;
  userdata: integer; propertyname: string; getfunction: lua_CFunction; setfunction: lua_CFunction);
var
  t: integer;
begin
  lua_pushstring(L, propertyname);
  lua_newtable(L);
  t := lua_gettop(L);

  if assigned(getfunction) then
  begin
    lua_pushstring(L, '__get');
    lua_pushvalue(L, userdata);
    lua_pushcclosure(L, getfunction, 1);
    lua_settable(L, t);
  end;

  if assigned(setfunction) then
  begin
    lua_pushstring(L, '__set');
    lua_pushvalue(L, userdata);
    lua_pushcclosure(L, setfunction, 1);
    lua_settable(L, t);
  end;

  lua_settable(L, metatable);

  if propertyname[1] in ['A'..'Z'] then
  begin
    propertyname[1] := lowercase(propertyname[1]);
    luaclass_add_property_to_table(L, metatable, userdata, propertyname, getfunction, setfunction);
  end;
end;

procedure luaclass_add_class_function_to_table(L: PLua_State; metatable: integer;
  userdata: integer; functionname: string; f: lua_CFunction);
begin
  lua_pushstring(L, functionname);
  lua_pushvalue(L, userdata);
  lua_pushcclosure(L, f, 1);
  lua_settable(L, metatable);

  if functionname <> '' then
  begin

    functionname[1] := uppercase(functionname[1])[1];
    lua_pushstring(L, functionname);
    lua_pushvalue(L, userdata);
    lua_pushcclosure(L, f, 1);
    lua_settable(L, metatable);
  end;
end;

function luaclass_compare(L: PLua_State): integer; cdecl;
var
  o1, o2: TObject;
begin

  o1 := lua_to_ce_user_data(L, 1);
  o2 := lua_to_ce_user_data(L, 2);

  lua_pushboolean(L, o1 = o2);
  Result := 1;
end;

function luaclass_newindex(L: PLua_State): integer; cdecl;
var
  metatable: integer;
begin
  Result := 0;
  lua_getmetatable(L, 1);
  metatable := lua_gettop(L);

  lua_pushvalue(L, 2);

  lua_gettable(L, -2);
  if lua_istable(L, -1) then
  begin
    lua_pushstring(L, '__set');
    lua_gettable(L, -2);

    if lua_isfunction(L, -1) then
    begin
      lua_pushvalue(L, 3);
      lua_call(L, 1, 0);
      exit;
    end;
  end;

  if lua_isnil(L, -1) then
  begin

    lua_pop(L, 1);

    if lua_isnumber(L, 2) then
    begin

      lua_pushstring(L, '__defaultintegersetindexhandler');
      lua_gettable(L, metatable);
      if lua_isfunction(L, -1) then
      begin

        lua_pushvalue(L, 2);
        lua_pushvalue(L, 3);
        lua_call(L, 2, 0);
        exit;
      end
      else
        lua_pop(L, 1);
    end;

    if lua_type(L, 2) = LUA_TSTRING then
    begin

      lua_pushstring(L, '__defaultstringsetindexhandler');
      lua_gettable(L, metatable);
      if lua_isfunction(L, -1) then
      begin
        lua_pushvalue(L, 2);
        lua_pushvalue(L, 3);
        lua_call(L, 2, 0);
        exit;
      end
      else
        lua_pop(L, 1);
    end;
  end;

  lua_pushcfunction(L, lua_set_property);
  lua_pushvalue(L, 1);
  lua_pushvalue(L, 2);
  lua_pushvalue(L, 3);
  lua_call(L, 3, 0);

end;

function luaclass_index(L: PLua_State): integer; cdecl;
var
  i: integer;

  metatable, metatable2: integer;

  s: string;
  o: TObject;
begin

  i := lua_gettop(L);

  Result := 0;

  if i = 2 then
  begin
    lua_getmetatable(L, 1);
    metatable := lua_gettop(L);

    lua_pushvalue(L, 2);

    lua_gettable(L, metatable);

    if lua_istable(L, -1) then
    begin

      lua_pushstring(L, '__get');
      lua_gettable(L, -2);

      if lua_isfunction(L, -1) then
        lua_call(L, 0, 1)
      else
        lua_pop(L, 1);
    end
    else
    begin
      if lua_isnil(L, -1) then
      begin

        lua_pop(L, 1);

        if lua_isnumber(L, 2) then
        begin

          lua_pushstring(L, '__defaultintegergetindexhandler');
          lua_gettable(L, metatable);
          if lua_isfunction(L, -1) then
          begin
            lua_pushvalue(L, 2);
            lua_call(L, 1, 1);
            Result := 1;
            exit;
          end;
        end;

        lua_pushstring(L, '__norealclass');
        lua_gettable(L, metatable);
        if lua_isboolean(L, -1) and lua_toboolean(L, -1) then
        begin
          lua_pop(L, 1);
          lua_pushnil(L);
          Result := 1;
          exit;
        end;

        lua_pushcfunction(L, lua_get_property);
        lua_pushvalue(L, 1);
        lua_pushvalue(L, 2);
        lua_call(L, 2, 1);
        Result := 1;

        if lua_isnil(L, -1) then
        begin

          lua_pop(L, 1);

          o := TObject(lua_touserdata(L, 1)^);
          if o is TComponent then
          begin
            lua_pushcfunction(L, component_find_component_by_name);
            lua_pushvalue(L, 1);
            lua_pushvalue(L, 2);
            lua_call(L, 2, 1);

            if not lua_isnil(L, -1) then exit(1);

            lua_pop(L, 1);
          end;

          if lua_type(L, 2) = LUA_TSTRING then
          begin

            lua_pushstring(L, '__defaultstringgetindexhandler');
            lua_gettable(L, metatable);
            if lua_isfunction(L, -1) then
            begin
              lua_pushvalue(L, 2);
              lua_call(L, 1, 1);
              exit(1);
            end
            else
              lua_pop(L, 1);
          end;

        end;

      end;
    end;
    Result := 1;
  end;

end;

function luaclass_garbagecollect(L: PLua_State): integer; cdecl;
var
  auto_destroy: boolean;
  o: TObject;
  mt: integer;
begin
  lua_getmetatable(L, 1);
  mt := lua_gettop(L);
  lua_pushstring(L, '__autodestroy');
  lua_gettable(L, mt);
  auto_destroy := lua_toboolean(L, -1);
  if auto_destroy then
  begin

    lua_pushstring(L, 'destroy');
    lua_gettable(L, mt);
    if lua_isfunction(L, -1) then
      lua_call(L, 0, 0);

  end;

  Result := 0;
end;

procedure luaclass_set_auto_destroy(L: PLua_State; metatable: integer; state: boolean);
begin
  lua_pushstring(L, '__autodestroy');
  lua_pushboolean(L, state);
  lua_settable(L, metatable);
end;

function luaclass_create_meta_table(L: Plua_State; garbagecollectable: boolean = False): integer;
begin
  lua_newtable(L);
  Result := lua_gettop(L);

  luaclass_set_auto_destroy(L, Result, garbagecollectable);

  lua_pushstring(L, '__index');
  lua_pushcfunction(L, luaclass_index);
  lua_settable(L, Result);

  lua_pushstring(L, '__newindex');
  lua_pushcfunction(L, luaclass_newindex);
  lua_settable(L, Result);

  lua_pushstring(L, '__gc');
  lua_pushcfunction(L, luaclass_garbagecollect);
  lua_settable(L, Result);

  lua_pushstring(L, '__eq');
  if objectcomparefunctionref = 0 then
  begin
    lua_pushcfunction(L, luaclass_compare);
    objectcomparefunctionref := luaL_ref(L, LUA_REGISTRYINDEX);
  end;

  lua_rawgeti(L, LUA_REGISTRYINDEX, objectcomparefunctionref);
  lua_settable(L, Result);

end;

end.
