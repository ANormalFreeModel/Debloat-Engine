unit LuaEdit;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, StdCtrls, Lua, Lualib, lauxlib, betterControls;

procedure edit_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
procedure initialize_lua_edit;

implementation

uses luahandler, LuaClass, LuaCaller, LuaWinControl;

function create_edit(L: Plua_State): integer; cdecl;
var
  e: TEdit;
  w: twincontrol;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
  begin
    w := lua_to_ce_user_data(L, -1);
    e := TEdit.Create(w);
    e.parent := w;
    luaclass_new_class(L, e);
    Result := 1;
  end;
end;

function edit_clear(L: Plua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  e.Clear;
  Result := 0;
end;

function edit_select_all(L: Plua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  e.SelectAll;
  Result := 0;
end;

function edit_select_text(L: Plua_State): integer; cdecl;
var
  e: tcustomedit;
  idx: integer;
  paramc: integer;
  selStart: integer;
  selLength: integer;
  txt_length: integer;
begin
  e := luaclass_get_class_object(L);
  paramc := lua_gettop(L);
  if paramc >= 1 then
  begin
    idx := 1;
    if not (lua_isnumber(L, idx)) then
      idx := 2;
    if (idx = 1) or lua_isnumber(L, idx) then
    begin
      selStart := lua_tointeger(L, idx);
      txt_length := e.GetTextLen;
      if selStart > txt_length then
      begin
        luaL_argerror(L, idx,
          'the start of a selection cannot be bigger than the length of the text');
      end
      else
      begin
        if paramc >= 2 then
          selLength := lua_tointeger(L, idx + 1)
        else
          selLength := txt_length - selStart;

        if (selStart + selLength) > txt_length then
          selLength := txt_length - selStart;

        e.SelStart := selStart;
        e.SelLength := selLength;
      end;
    end
    else
    begin
      luaL_argerror(L, idx, 'the first parameter must be a number!');
    end;
  end;
  Result := 0;
end;

function edit_clear_selection(L: Plua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  e.ClearSelection;
  Result := 0;
end;

function edit_copy_to_clipboard(L: Plua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  e.CopyToClipboard;
  Result := 0;
end;

function edit_cut_to_clipboard(L: Plua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  e.CutToClipboard;
  Result := 0;
end;

function edit_paste_from_clipboard(L: Plua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  e.PasteFromClipboard;
  Result := 0;
end;

function edit_get_password_char(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  lua_pushstring(L, e.PasswordChar);
  Result := 1;
end;

function edit_set_password_char(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
  s: string;
begin
  e := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    s := Lua_ToString(L, 1);
    e.PasswordChar := s[1];
  end;

  Result := 1;
end;

function edit_get_caret_pos(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  lua_pushpoint(L, e.CaretPos);
  Result := 1;
end;

function edit_set_caret_pos(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    e.caretpos := lua_to_point(L, 1);

  Result := 1;
end;

function edit_get_sel_start(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  lua_pushinteger(L, e.SelStart);
  Result := 1;
end;

function edit_set_sel_start(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    e.SelStart := lua_tointeger(L, 1);

  Result := 0;
end;

function edit_get_sel_length(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  lua_pushinteger(L, e.SelLength);
  Result := 1;
end;

function edit_set_sel_length(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    e.SelLength := lua_tointeger(L, 1);
  Result := 0;
end;

function edit_get_sel_text(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  lua_pushstring(L, e.SelText);
  Result := 1;
end;

function edit_set_sel_text(L: PLua_State): integer; cdecl;
var
  e: tcustomedit;
begin
  e := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    e.SelText := lua_tostring(L, 1);

  Result := 0;
end;

function edit_get_on_change(L: PLua_State): integer; cdecl;
var
  c: tcustomedit;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnChange), 'TNotifyEvent');
  Result := 1;
end;

function edit_seton_change(L: PLua_State): integer; cdecl;
var
  control: TCustomEdit;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.onChange));
    control.onChange := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnChange := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnChange := lc.notify_event;
    end;

  end;
end;

function edit_get_on_key_press(L: PLua_State): integer; cdecl;
var
  c: tcustomedit;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnKeyPress), 'TKeyPressEvent');
  Result := 1;
end;

function edit_get_on_key_up(L: PLua_State): integer; cdecl;
var
  c: tcustomedit;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnKeyUp), 'TKeyEvent');
  Result := 1;
end;

function edit_get_on_key_down(L: PLua_State): integer; cdecl;
var
  c: tcustomedit;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnKeyDown), 'TKeyEvent');
  Result := 1;
end;

function edit_set_on_key_press(L: PLua_State): integer; cdecl;
var
  control: TCustomEdit;
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.OnKeyPress));
    control.OnKeyPress := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);
      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnKeyPress := lc.KeyPressEvent;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnKeyPress := lc.KeyPressEvent;
    end;
  end;
end;

function edit_set_on_key_up(L: PLua_State): integer; cdecl;
var
  control: TCustomEdit;
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.OnKeyUp));
    control.OnKeyUp := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);
      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnKeyUp := lc.KeyEvent;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnKeyUp := lc.KeyEvent;
    end;
  end;
end;

function edit_set_on_key_down(L: PLua_State): integer; cdecl;
var
  control: TCustomEdit;
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.OnKeyDown));
    control.OnKeyDown := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);
      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnKeyDown := lc.KeyEvent;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnKeyDown := lc.KeyEvent;
    end;
  end;
end;

procedure edit_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', edit_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'select', edit_select_text);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'selectAll', edit_select_all);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'selectText', edit_select_text);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSelText', edit_get_sel_text);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSelStart', edit_get_sel_start);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSelLength',
    edit_get_sel_length);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clearSelection',
    edit_clear_selection);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'copyToClipboard',
    edit_copy_to_clipboard);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'cutToClipboard',
    edit_cut_to_clipboard);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'pasteFromClipboard',
    edit_paste_from_clipboard);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnChange', edit_get_on_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnChange', edit_seton_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnKeyPress',
    edit_get_on_key_press);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnKeyPress',
    edit_set_on_key_press);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnKeyUp', edit_get_on_key_up);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnKeyUp', edit_set_on_key_up);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnKeyDown',
    edit_get_on_key_down);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnKeyDown',
    edit_set_on_key_down);

  luaclass_add_property_to_table(L, metatable, userdata, 'SetPasswordChar',
    edit_set_password_char, edit_get_password_char);
  luaclass_add_property_to_table(L, metatable, userdata, 'CaretPos',
    edit_get_caret_pos, edit_set_caret_pos);
  luaclass_add_property_to_table(L, metatable, userdata, 'SelStart',
    edit_get_sel_start, edit_set_sel_start);
  luaclass_add_property_to_table(L, metatable, userdata, 'SelLength',
    edit_get_sel_length, edit_set_sel_length);
  luaclass_add_property_to_table(L, metatable, userdata, 'SelText', edit_get_sel_text,
    edit_set_sel_text);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnChange',
    edit_get_on_change, edit_seton_change);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnKeyPress',
    edit_get_on_key_press, edit_set_on_key_press);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnKeyUp',
    edit_get_on_key_up, edit_set_on_key_up);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnKeyDown',
    edit_get_on_key_down, edit_set_on_key_down);
end;

procedure initialize_lua_edit;
begin
  lua_register(lua_vm, 'createEdit', create_edit);
  lua_register(lua_vm, 'edit_clear', edit_clear);
  lua_register(lua_vm, 'edit_getSelStart', edit_get_sel_start);
  lua_register(lua_vm, 'edit_getSelLength', edit_get_sel_length);
  lua_register(lua_vm, 'edit_getSelText', edit_get_sel_text);
  lua_register(lua_vm, 'edit_select', edit_select_text);
  lua_register(lua_vm, 'edit_selectAll', edit_select_all);
  lua_register(lua_vm, 'edit_selectText', edit_select_text);
  lua_register(lua_vm, 'edit_clearSelection', edit_clear_selection);
  lua_register(lua_vm, 'edit_copyToClipboard', edit_copy_to_clipboard);
  lua_register(lua_vm, 'edit_cutToClipboard', edit_cut_to_clipboard);
  lua_register(lua_vm, 'edit_pasteFromClipboard', edit_paste_from_clipboard);
  lua_register(lua_vm, 'edit_onChange', edit_seton_change);
  lua_register(lua_vm, 'edit_getOnChange', edit_get_on_change);
  lua_register(lua_vm, 'edit_setOnChange', edit_seton_change);
  lua_register(lua_vm, 'edit_onKeyPress', edit_set_on_key_press);
  lua_register(lua_vm, 'edit_getOnKeyPress', edit_get_on_key_press);
  lua_register(lua_vm, 'edit_setOnKeyPress', edit_set_on_key_press);
  lua_register(lua_vm, 'edit_onKeyUp', edit_set_on_key_up);
  lua_register(lua_vm, 'edit_getOnKeyUp', edit_get_on_key_up);
  lua_register(lua_vm, 'edit_setOnKeyUp', edit_set_on_key_up);
  lua_register(lua_vm, 'edit_onKeyDown', edit_set_on_key_down);
  lua_register(lua_vm, 'edit_getOnKeyDown', edit_get_on_key_down);
  lua_register(lua_vm, 'edit_setOnKeyDown', edit_set_on_key_down);
end;

initialization
  luaclass_register(TCustomEdit, edit_add_meta_data);

end.
