unit LuaHeaderSections;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, cefuncproc, commonTypeDefs;

implementation

uses luaclass, LuaCollection, ComCtrls;

function headersections_add(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, THeaderSections(luaclass_get_class_object(L)).add);
  Result := 1;
end;

function headersections_insert(L: PLua_State): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
  begin
    luaclass_new_class(L, THeaderSections(luaclass_get_class_object(L)).insert(
      lua_tointeger(L, 1)));
    Result := 1;
  end
  else
    Result := 0;
end;

function headersections_delete(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    THeaderSections(luaclass_get_class_object(L)).Delete(lua_tointeger(L, 1));
end;

function headersections_get_item(L: PLua_State): integer; cdecl;
var
  hs: THeaderSections;
  index: integer;
begin
  Result := 0;
  hs := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, 1);
    luaclass_new_class(L, hs.Items[index]);
    Result := 1;
  end;
end;

function headersections_set_item(L: PLua_State): integer; cdecl;
var
  hs: THeaderSections;
  s: THeaderSection;
  index: integer;
begin
  Result := 0;
  hs := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    index := lua_tointeger(L, 1);
    s := lua_to_ce_user_data(L, 2);

    hs.Items[index] := s;
  end;
end;

procedure headersections_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  collection_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', headersections_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'insert', headersections_insert);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', headersections_delete);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Items',
    headersections_get_item, headersections_set_item);
  luaclass_set_default_array_property(L, metatable, userdata, headersections_get_item,
    headersections_set_item);
end;

initialization
  luaclass_register(THeaderSections, headersections_add_meta_data);

end.
