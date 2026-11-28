unit LuaTreeNodes;

{$mode delphi}

interface

uses
  Classes, SysUtils, ComCtrls, lua, lualib, lauxlib;

implementation

uses luaclass, luahandler, LuaObject;

function treenodes_clear(L: Plua_State): integer; cdecl;
var
  treenodes: TTreeNodes;
  i: integer;
begin
  Result := 0;
  treenodes := luaclass_get_class_object(L);

  {$ifdef cpu32}

  for i:=0 to treenodes.count-1 do
  begin
    if treenodes[i].Data<>nil then
      freemem(treenodes[i].data)
  end;
  {$endif}
  treenodes.Clear;
end;

function treenodes_get_item(L: PLua_State): integer; cdecl;
var
  treenodes: Ttreenodes;
  index: integer;
begin
  Result := 0;
  treenodes := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    luaclass_new_class(L, treenodes.Item[index]);
    Result := 1;
  end;
end;

function treenodes_get_count(L: PLua_State): integer; cdecl;
var
  treenodes: Ttreenodes;
begin
  treenodes := luaclass_get_class_object(L);
  lua_pushvariant(L, treenodes.Count);
  Result := 1;
end;

function treenodes_add(L: PLua_State): integer; cdecl;
var
  treenodes: Ttreenodes;
  paramcount: integer;
  s: string;
begin
  treenodes := luaclass_get_class_object(L);

  paramcount := lua_gettop(L);
  if paramcount >= 1 then
    s := Lua_ToString(L, 1)
  else
    s := '';

  luaclass_new_class(L, treenodes.add(nil, s));
  Result := 1;
end;

function treenodes_insert_behind(L: PLua_State): integer; cdecl;
var
  treenodes: Ttreenodes;
  treenode: ttreenode;
  paramcount: integer;
  s: string;
begin
  treenodes := luaclass_get_class_object(L);

  paramcount := lua_gettop(L);
  if paramcount >= 1 then
    treenode := lua_to_ce_user_data(L, 1)
  else
    treenode := nil;

  if paramcount >= 2 then
    s := Lua_ToString(L, 2)
  else
    s := '';

  luaclass_new_class(L, treenodes.InsertBehind(treenode, s));
  Result := 1;
end;

function treenodes_insert(L: PLua_State): integer; cdecl;
var
  treenodes: Ttreenodes;
  treenode: ttreenode;
  paramcount: integer;
  s: string;
begin
  treenodes := luaclass_get_class_object(L);

  paramcount := lua_gettop(L);
  if paramcount >= 1 then
    treenode := lua_to_ce_user_data(L, 1)
  else
    treenode := nil;

  if paramcount >= 2 then
    s := Lua_ToString(L, 2)
  else
    s := '';

  luaclass_new_class(L, treenodes.insert(treenode, s));
  Result := 1;
end;

procedure treenodes_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', treenodes_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCount', treenodes_get_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItem', treenodes_get_item);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', treenodes_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'insert', treenodes_insert);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'insertBehind',
    treenodes_insert_behind);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', treenodes_get_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Item', treenodes_get_item);
  luaclass_set_default_array_property(L, metatable, userdata, treenodes_get_item, nil);

end;

initialization
  luaclass_register(TTreeNodes, treenodes_add_meta_data);

end.
