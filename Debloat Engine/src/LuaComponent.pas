unit LuaComponent;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib;

procedure initialize_lua_component;
function component_find_component_by_name(L: PLua_state): integer; cdecl;
procedure component_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses LuaHandler, LuaObject, LuaClass;

function component_get_component_count(L: PLua_state): integer; cdecl;
var
  c: TComponent;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.ComponentCount);
  Result := 1;
end;

function component_find_component_by_name(L: PLua_state): integer; cdecl;
var
  c: TComponent;
  n: string;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    n := Lua_ToString(L, -1);
    luaclass_new_class(L, c.FindComponent(n));
    Result := 1;
  end;
end;

function component_get_component(L: PLua_state): integer; cdecl;
var
  c: TComponent;
  i: integer;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    i := lua_tointeger(L, -1);
    luaclass_new_class(L, c.Components[i]);
    Result := 1;
  end;
end;

function component_get_name(L: PLua_state): integer; cdecl;
var
  c: TComponent;
begin
  c := luaclass_get_class_object(L);
  lua_pushstring(L, c.Name);
  Result := 1;
end;

function component_set_name(L: PLua_state): integer; cdecl;
var
  c: TComponent;
begin
  Result := 0;
  c := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    c.Name := lua_tostring(L, -1);
end;

function component_get_tag(L: PLua_state): integer; cdecl;
var
  c: TComponent;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.Tag);
  Result := 1;
end;

function component_set_tag(L: PLua_state): integer; cdecl;
var
  c: TComponent;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.Tag := lua_tointeger(L, -1);
end;

function component_get_owner(L: PLua_state): integer; cdecl;
var
  c: TComponent;
begin
  c := luaclass_get_class_object(L);
  luaclass_new_class(L, c.owner);
  Result := 1;
end;

procedure component_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getComponentCount',
    component_get_component_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getComponent',
    component_get_component);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'findComponentByName',
    component_find_component_by_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getName', component_get_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setName', component_set_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTag', component_get_tag);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setTag', component_set_tag);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOwner', component_get_owner);

  luaclass_add_property_to_table(L, metatable, userdata, 'ComponentCount',
    component_get_component_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Component',
    component_get_component);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'ComponentByName',
    component_find_component_by_name);
  luaclass_add_property_to_table(L, metatable, userdata, 'Name', component_get_name,
    component_set_name);
  luaclass_add_property_to_table(L, metatable, userdata, 'Tag', component_get_tag,
    component_set_tag);
  luaclass_add_property_to_table(L, metatable, userdata, 'Owner', component_get_owner, nil);

end;

procedure initialize_lua_component;
begin
  lua_register(lua_vm, 'component_getComponentCount', component_get_component_count);
  lua_register(lua_vm, 'component_getComponent', component_get_component);
  lua_register(lua_vm, 'component_findComponentByName', component_find_component_by_name);
  lua_register(lua_vm, 'component_getName', component_get_name);
  lua_register(lua_vm, 'component_setName', component_set_name);
  lua_register(lua_vm, 'component_getTag', component_get_tag);
  lua_register(lua_vm, 'component_setTag', component_set_tag);
  lua_register(lua_vm, 'component_getOwner', component_get_owner);
end;

initialization
  luaclass_register(TComponent, component_add_meta_data);

end.
