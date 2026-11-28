unit LuaSynedit;

{$mode delphi}

interface

uses
  Classes, SysUtils;

procedure initialize_lua_syn_edit;

implementation

uses lua, lauxlib, lualib, luahandler, luaclass, Controls, SynEdit, LuaCustomControl,
  LuaSyntax, SynHighlighterAA, betterControls, SynHighlighterCpp;

function create_syn_edit(L: PLua_State): integer; cdecl;
var
  s: TSynEdit;
  o: twincontrol;

  mode: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    o := lua_to_ce_user_data(L, 1);
    s := TSynEdit.Create(o);
    s.parent := o;

    if lua_gettop(L) >= 2 then
    begin
      mode := lua_tointeger(L, 2);

      case mode of
        0: s.Highlighter := t_syn_lua_syn.Create(s);
        1: s.Highlighter := t_syn_aa_syn.Create(s);
        2: s.Highlighter := TSynCppSyn.Create(s);
      end;
    end;

    luaclass_new_class(L, s);
    Result := 1;
  end;
end;

function syn_get_caret_x(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  lua_pushinteger(L, s.CaretX);
  Result := 1;
end;

function syn_set_caret_x(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    s.CaretX := lua_tointeger(L, 1);

  Result := 0;
end;

function syn_get_caret_y(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  lua_pushinteger(L, s.CaretY);
  Result := 1;
end;

function syn_set_caret_y(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    s.CaretY := lua_tointeger(L, 1);

  Result := 0;
end;

function syn_get_sel_start(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  lua_pushinteger(L, s.SelStart);
  Result := 1;
end;

function syn_set_sel_start(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    s.SelStart := lua_tointeger(L, 1);

  Result := 0;
end;

function syn_get_sel_end(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  lua_pushinteger(L, s.SelEnd);
  Result := 1;
end;

function syn_set_sel_end(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    s.SelEnd := lua_tointeger(L, 1);
  Result := 0;

end;

function syn_get_sel_text(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  lua_pushstring(L, s.SelText);
  Result := 1;
end;

function syn_set_sel_text(L: PLua_State): integer; cdecl;
var
  s: TCustomSynEdit;
begin
  s := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    s.SelText := lua_tostring(L, 1);

  Result := 0;
end;

function syn_get_can_paste(L: PLua_State): integer; cdecl;
begin
  lua_pushboolean(L, TCustomSynEdit(luaclass_get_class_object(L)).CanPaste);
  Result := 1;
end;

function syn_get_can_redo(L: PLua_State): integer; cdecl;
begin
  lua_pushboolean(L, TCustomSynEdit(luaclass_get_class_object(L)).CanRedo);
  Result := 1;
end;

function syn_get_can_undo(L: PLua_State): integer; cdecl;
begin
  lua_pushboolean(L, TCustomSynEdit(luaclass_get_class_object(L)).CanUndo);
  Result := 1;
end;

function syn_copy_to_clipboard(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).CopyToClipboard;
  Result := 0;
end;

function syn_cut_to_clipboard(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).CutToClipboard;
  Result := 0;
end;

function syn_paste_from_clipboard(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).PasteFromClipboard;
  Result := 0;
end;

function syn_clear_undo(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).ClearUndo;
  Result := 0;
end;

function syn_Redo(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).Redo;
  Result := 0;
end;

function syn_Undo(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).Undo;
  Result := 0;
end;

function syn_mark_text_as_saved(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).MarkTextAsSaved;
  Result := 0;
end;

function syn_clear_selection(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).ClearSelection;
  Result := 0;
end;

function syn_select_all(L: PLua_State): integer; cdecl;
begin
  TCustomSynEdit(luaclass_get_class_object(L)).SelectAll;
  Result := 0;
end;

function syn_get_char_width(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, TCustomSynEdit(luaclass_get_class_object(L)).CharWidth);
  Result := 1;
end;

function syn_get_line_height(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, TCustomSynEdit(luaclass_get_class_object(L)).LineHeight);
  Result := 1;
end;

procedure luasynedit_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  customcontrol_add_meta_data(L, metatable, userdata);

  luaclass_add_property_to_table(L, metatable, userdata, 'SelStart',
    syn_get_sel_start, syn_set_sel_start);
  luaclass_add_property_to_table(L, metatable, userdata, 'SelEnd', syn_get_sel_end,
    syn_set_sel_end);
  luaclass_add_property_to_table(L, metatable, userdata, 'SelText', syn_get_sel_text,
    syn_set_sel_text);
  luaclass_add_property_to_table(L, metatable, userdata, 'CanPaste', syn_get_can_paste, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'CanRedo', syn_get_can_redo, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'CanUndo', syn_get_can_undo, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'CharWidth', syn_get_char_width, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'LineHeight', syn_get_line_height, nil);

  luaclass_add_property_to_table(L, metatable, userdata, 'CaretX', syn_get_caret_x,
    syn_set_caret_x);
  luaclass_add_property_to_table(L, metatable, userdata, 'CaretY', syn_get_caret_y,
    syn_set_caret_y);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'CopyToClipboard',
    syn_copy_to_clipboard);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'CutToClipboard',
    syn_cut_to_clipboard);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'PasteFromClipboard',
    syn_paste_from_clipboard);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'ClearUndo', syn_clear_undo);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'Redo', syn_Redo);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'Undo', syn_Undo);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'MarkTextAsSaved',
    syn_mark_text_as_saved);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'ClearSelection',
    syn_clear_selection);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'SelectAll', syn_select_all);
end;

procedure initialize_lua_syn_edit;
begin
  lua_register(lua_vm, 'createSynEdit', create_syn_edit);
end;

initialization
  luaclass_register(TSynEdit, luasynedit_add_meta_data);

end.
