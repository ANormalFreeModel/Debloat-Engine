unit LuaPageControl;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, ComCtrls, lua, lualib, lauxlib, betterControls;

procedure initialize_lua_page_control;

implementation

uses luahandler, LuaWinControl, luaclass;

function create_page_control(L: Plua_State): integer; cdecl;
var
  PageControl: TPageControl;
  owner: TWincontrol;
begin
  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  PageControl := TPageControl.Create(owner);
  PageControl.Parent := owner;

  luaclass_new_class(L, PageControl);
  Result := 1;
end;

function pagecontrol_add_tab(L: Plua_State): integer; cdecl;
var
  pc: TPageControl;
  ts: TTabSheet;
begin
  pc := luaclass_get_class_object(L);
  luaclass_new_class(L, pc.AddTabSheet);
  Result := 1;
end;

function pagecontrol_tab_rect(L: Plua_State): integer; cdecl;
var
  pc: TPageControl;
  index: integer;
begin
  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, 1);
    lua_pushrect(L, TPageControl(luaclass_get_class_object(L)).TabRect(index));
    Result := 1;
  end
  else
    Result := 0;
end;

function pagecontrol_get_page_count(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, TPageControl(luaclass_get_class_object(L)).PageCount);
  Result := 1;
end;

function pagecontrol_get_page(L: Plua_State): integer; cdecl;
var
  pc: TPageControl;
  index: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    pc := luaclass_get_class_object(L);
    index := lua_tointeger(L, 1);
    if index < pc.PageCount then
    begin
      luaclass_new_class(L, pc.Pages[index]);
      Result := 1;
    end;
  end;
end;

procedure pagecontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addTab', pagecontrol_add_tab);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'tabRect', pagecontrol_tab_rect);
  luaclass_add_property_to_table(L, metatable, userdata, 'PageCount',
    pagecontrol_get_page_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Page', pagecontrol_get_page);
end;

function tabsheet_get_tab_index(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, TTabSheet(luaclass_get_class_object(L)).TabIndex);
  Result := 1;
end;

procedure tabsheet_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'TabIndex', tabsheet_get_tab_index, nil);
end;

procedure initialize_lua_page_control;
begin
  lua_register(lua_vm, 'createPageControl', create_page_control);
end;

initialization
  luaclass_register(TPageControl, pagecontrol_add_meta_data);
  luaclass_register(TTabSheet, tabsheet_add_meta_data);

end.
