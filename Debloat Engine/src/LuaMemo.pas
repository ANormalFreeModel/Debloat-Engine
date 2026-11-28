unit LuaMemo;

{$mode delphi}

interface

uses
  Classes, SysUtils, Lua, Lualib, lauxlib, StdCtrls, Controls, betterControls;

procedure initialize_lua_memo;

implementation

uses luaclass, luahandler, LuaWinControl, LuaEdit;

function create_memo(L: Plua_State): integer; cdecl;
var
  m: tmemo;
  o: twincontrol;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    o := lua_to_ce_user_data(L, -1);
    m := tmemo.Create(o);
    m.parent := o;

    luaclass_new_class(L, m);
    Result := 1;
  end;
end;

function memo_append(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    memo.Append(Lua_ToString(L, -1));

  Result := 0;
end;

function memo_get_lines(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  luaclass_new_class(L, memo.Lines);
  Result := 1;
end;

function memo_set_lines(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    memo.Lines := TStrings(lua_to_ce_user_data(L, 1));

  Result := 0;
end;

function memo_get_word_wrap(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  lua_pushvariant(L, memo.WordWrap);
  Result := 1;
end;

function memo_set_word_wrap(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memo.WordWrap := lua_tovariant(L, -1);
  Result := 0;
end;

function memo_get_want_tabs(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  lua_pushvariant(L, memo.WantTabs);
  Result := 1;
end;

function memo_set_want_tabs(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memo.WantTabs := lua_tovariant(L, -1);
  Result := 0;
end;

function memo_get_want_returns(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  lua_pushvariant(L, memo.WantReturns);
  Result := 1;
end;

function memo_set_want_returns(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memo.WantReturns := lua_tovariant(L, -1);
  Result := 0;
end;

function memo_get_scroll_bars(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(memo.ScrollBars));
  Result := 1;
end;

function memo_set_scroll_bars(L: PLua_State): integer; cdecl;
var
  memo: TCustomMemo;
begin
  memo := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memo.ScrollBars := TScrollStyle(lua_tointeger(L, -1));
  Result := 0;
end;

procedure memo_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  edit_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'append', memo_append);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getLines', memo_get_lines);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setLines', memo_set_lines);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWordWrap', memo_get_word_wrap);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setWordWrap', memo_set_word_wrap);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWantTabs', memo_get_want_tabs);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setWantTabs', memo_set_want_tabs);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWantReturns',
    memo_get_want_returns);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setWantReturns',
    memo_set_want_returns);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getScrollbars',
    memo_get_scroll_bars);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setScrollbars',
    memo_set_scroll_bars);

  luaclass_add_property_to_table(L, metatable, userdata, 'Lines', memo_get_lines, memo_set_lines);
  luaclass_add_property_to_table(L, metatable, userdata, 'WordWrap',
    memo_get_word_wrap, memo_set_word_wrap);
  luaclass_add_property_to_table(L, metatable, userdata, 'WantTabs',
    memo_get_want_tabs, memo_set_want_tabs);
  luaclass_add_property_to_table(L, metatable, userdata, 'WantReturns',
    memo_get_want_returns, memo_set_want_returns);
  luaclass_add_property_to_table(L, metatable, userdata, 'Scrollbars',
    memo_get_scroll_bars, memo_set_scroll_bars);
end;

procedure initialize_lua_memo;
begin
  lua_register(lua_vm, 'createMemo', create_memo);
  lua_register(lua_vm, 'memo_append', memo_append);
  lua_register(lua_vm, 'memo_getLines', memo_get_lines);
  lua_register(lua_vm, 'memo_getWordWrap', memo_get_word_wrap);
  lua_register(lua_vm, 'memo_setWordWrap', memo_set_word_wrap);
  lua_register(lua_vm, 'memo_getWantTabs', memo_get_want_tabs);
  lua_register(lua_vm, 'memo_setWantTabs', memo_set_want_tabs);
  lua_register(lua_vm, 'memo_getWantReturns', memo_get_want_returns);
  lua_register(lua_vm, 'memo_setWantReturns', memo_set_want_returns);
  lua_register(lua_vm, 'memo_getScrollbars', memo_get_scroll_bars);
  lua_register(lua_vm, 'memo_setScrollbars', memo_set_scroll_bars);
end;

initialization
  luaclass_register(TCustomMemo, memo_add_meta_data);

end.
