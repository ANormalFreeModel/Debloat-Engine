unit LuaCheckListBox;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, CheckLst, betterControls;

procedure initialize_lua_check_listbox;

implementation

uses LuaListbox, luahandler, luaclass, lua;

function create_check_list_box(L: Plua_State): integer; cdecl;
var
  CheckListBox: TCheckListBox;
  parameters: integer;
  owner: TWincontrol;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    owner := lua_to_ce_user_data(L, -parameters)
  else
    owner := nil;

  lua_pop(L, lua_gettop(L));

  CheckListBox := TCheckListBox.Create(owner);
  if owner <> nil then
    CheckListBox.Parent := owner;

  luaclass_new_class(L, CheckListBox);
  Result := 1;
end;

function checklistbox_get_checked(L: PLua_State): integer; cdecl;
var
  checklistbox: TCustomCheckListBox;
  index: integer;
begin
  Result := 0;
  checklistbox := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_toInteger(L, 1);
    lua_pushboolean(L, checklistbox.Checked[index]);
    Result := 1;
  end;
end;

function checklistbox_set_checked(L: PLua_State): integer; cdecl;
var
  checklistbox: TCustomCheckListBox;
  index: integer;
begin
  Result := 0;
  checklistbox := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    index := lua_toInteger(L, 1);
    checklistbox.Checked[index] := lua_toboolean(L, 2);
  end;
end;

procedure checklistbox_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  listbox_add_meta_data(L, metatable, userdata);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Checked',
    checklistbox_get_checked, checklistbox_set_checked);
end;

procedure initialize_lua_check_listbox;
begin
  lua_register(lua_vm, 'createCheckListBox', create_check_list_box);
end;

initialization
  luaclass_register(TCustomCheckListBox, checklistbox_add_meta_data);

end.
