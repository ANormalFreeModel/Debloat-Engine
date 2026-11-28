unit LuaMenu;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, Menus, LCLProc;

procedure initialize_lua_menu;

implementation

uses LuaCaller, LuaClass, LuaComponent, betterControls;

function menu_get_items(L: PLua_State): integer; cdecl;
var
  menu: TMenu;
begin
  menu := luaclass_get_class_object(L);
  luaclass_new_class(L, menu.Items);
  Result := 1;
end;

function create_main_menu(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f: TComponent;
  m: TMainMenu;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    f := lua_to_ce_user_data(L, 1);
    m := TMainMenu.Create(f);
    luaclass_new_class(L, m);
    Result := 1;
  end else
    lua_pop(L, lua_gettop(L));
end;

function createPopupMenu(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f: TComponent;
  m: TPopupMenu;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    f := lua_to_ce_user_data(L, -1);
    lua_pop(L, lua_gettop(L));

    m := TPopupMenu.Create(f);
    luaclass_new_class(L, m);
    Result := 1;
  end else
    lua_pop(L, lua_gettop(L));
end;

function createMenuItem(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  o: TMenu;
  mi: TMenuitem;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    o := lua_to_ce_user_data(L, -1);
    lua_pop(L, lua_gettop(L));

    mi := TMenuItem.Create(o);
    luaclass_new_class(L, mi);
    Result := 1;
  end else
    lua_pop(L, lua_gettop(L));
end;

function menu_item_get_menu_index(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
begin
  menuitem := luaclass_get_class_object(L);
  lua_pushinteger(L, menuItem.MenuIndex);
  Result := 1;
end;

function menu_item_set_menu_index(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
  i: integer;
begin
  menuitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    i := lua_tointeger(L, -1);
    menuItem.MenuIndex := i;
  end;
  Result := 0;
end;

function menu_item_get_caption(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
begin
  menuitem := luaclass_get_class_object(L);
  lua_pushstring(L, menuItem.Caption);
  Result := 1;
end;

function menu_item_set_caption(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
  Caption: string;
begin
  menuitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Caption := Lua_ToString(L, -1);
    menuItem.Caption := Caption;
  end;
  Result := 0;
end;

function menu_item_get_shortcut(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
begin
  menuitem := luaclass_get_class_object(L);
  lua_pushstring(L, ShortCutToText(menuItem.Shortcut));
  Result := 1;
end;

function menu_item_set_shortcut(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  menuItem: TmenuItem;
  Shortcut: string;
begin
  menuitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Shortcut := Lua_ToString(L, -1);
    menuItem.Shortcut := TextToShortCut(shortcut);
  end;
  Result := 0;
end;

function menu_item_get_count(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
begin
  menuitem := luaclass_get_class_object(L);
  lua_pushinteger(L, menuItem.Count);
  Result := 1;
end;

function menu_item_get_parent(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
begin
  menuitem := luaclass_get_class_object(L);
  luaclass_new_class(L, menuItem.Parent);
  Result := 1;
end;

function menu_item_get_menu(L: PLua_State): integer; cdecl;
var
  menuItem: TmenuItem;
begin
  menuitem := luaclass_get_class_object(L);
  luaclass_new_class(L, menuItem.Menu);
  Result := 1;
end;

function menu_item_get_item(L: PLua_State): integer; cdecl;
var
  menuitem: TMenuItem;
  index: integer;
begin
  Result := 0;
  menuitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_toInteger(L, -1);
    luaclass_new_class(L, menuitem.Items[index]);
    Result := 1;
  end;
end;

function menu_item_add(L: PLua_State): integer; cdecl;
var
  menuitem, menuitem2: TMenuItem;
begin
  Result := 0;
  menuitem := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    menuitem2 := lua_to_ce_user_data(L, -1);
    menuitem.Add(menuitem2);
  end;
end;

function menu_item_insert(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  menuitem, menuitem2: TMenuItem;
  index: integer;
begin
  Result := 0;
  menuitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    index := lua_tointeger(L, -2);
    menuitem2 := lua_to_ce_user_data(L, -1);
    menuitem.Insert(index, menuitem2);
  end;
end;

function menu_item_delete(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  menuitem: TMenuItem;
  index: integer;
begin
  Result := 0;
  menuitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_toInteger(L, -1);
    menuitem.Delete(index);
  end;
end;

function menu_item_clear(L: PLua_State): integer; cdecl;
var
  menuitem: TMenuItem;
begin
  Result := 0;
  menuitem := luaclass_get_class_object(L);
  menuitem.Clear;
end;

function menuitem_get_on_click(L: PLua_State): integer; cdecl;
var
  c: Tmenuitem;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnClick), 'TNotifyEvent');
  Result := 1;
end;

function menuitem_set_on_click(L: PLua_State): integer; cdecl;
var
  control: Tmenuitem;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.onClick));
    control.onClick := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnClick := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnClick := lc.notify_event;
    end;

  end;
end;

function menu_item_do_click(L: PLua_State): integer; cdecl;
var
  mi: TMenuItem;
begin
  Result := 0;
  mi := luaclass_get_class_object(L);
  if assigned(mi.onclick) then
    mi.OnClick(mi);
end;

procedure menu_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItems', menu_get_items);
  luaclass_add_property_to_table(L, metatable, userdata, 'Items', menu_get_items, nil);
end;

procedure menuitem_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCaption',
    menu_item_get_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setCaption',
    menu_item_set_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getShortcut',
    menu_item_get_shortcut);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setShortcut',
    menu_item_set_shortcut);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCount', menu_item_get_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItem', menu_item_get_item);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', menu_item_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'insert', menu_item_insert);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', menu_item_delete);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', menu_item_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnClick',
    menuitem_set_on_click);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnClick',
    menuitem_get_on_click);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'doClick', menu_item_do_click);

  luaclass_add_property_to_table(L, metatable, userdata, 'MenuIndex',
    menu_item_get_menu_index, menu_item_set_menu_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'Caption',
    menu_item_get_caption, menu_item_set_caption);
  luaclass_add_property_to_table(L, metatable, userdata, 'Shortcut',
    menu_item_get_shortcut, menu_item_set_shortcut);
  luaclass_add_property_to_table(L, metatable, userdata, 'Parent', menu_item_get_parent, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Menu', menu_item_get_menu, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Count', menu_item_get_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Item', menu_item_get_item);
  luaclass_set_default_array_property(L, metatable, userdata, menu_item_get_item, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnClick',
    menuitem_get_on_click, menuitem_set_on_click);
end;

procedure initialize_lua_menu;
begin
  lua_register(lua_vm, 'menu_getItems', menu_get_items);
  lua_register(lua_vm, 'createMainMenu', create_main_menu);
  lua_register(lua_vm, 'createPopupMenu', createPopupMenu);
  lua_register(lua_vm, 'createMenuItem', createMenuItem);

  lua_register(lua_vm, 'menuItem_getCaption', menu_item_get_caption);
  lua_register(lua_vm, 'menuItem_setCaption', menu_item_set_caption);
  lua_register(lua_vm, 'menuItem_getShortcut', menu_item_get_shortcut);
  lua_register(lua_vm, 'menuItem_setShortcut', menu_item_set_shortcut);
  lua_register(lua_vm, 'menuItem_getCount', menu_item_get_count);
  lua_register(lua_vm, 'menuItem_getItem', menu_item_get_item);
  lua_register(lua_vm, 'menuItem_add', menu_item_add);
  lua_register(lua_vm, 'menuItem_insert', menu_item_insert);
  lua_register(lua_vm, 'menuItem_delete', menu_item_delete);
  lua_register(lua_vm, 'menuItem_onClick', menuitem_set_on_click);
  lua_register(lua_vm, 'menuItem_doClick', menu_item_do_click);
end;

initialization
  luaclass_register(TMenu, menu_add_meta_data);
  luaclass_register(Menus.TMenuItem, menuitem_add_meta_data);

end.
