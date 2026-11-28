unit LuaCaller;

{$mode delphi}

interface

uses
  {$ifdef darwin}macport,{$endif}
  Classes, Controls, SysUtils, ceguicomponents, Forms, lua, lualib, lauxlib,
  ComCtrls, StdCtrls, CEFuncProc, typinfo, Graphics, disassembler, LuaDisassembler,
  LastDisassembleData, Assemblerunit, commonTypeDefs, ExtCtrls, addresslist,
  MemoryRecordUnit, Math, diagramblock, laz.VirtualTrees;

type
  t_lua_caller = class
  private
    fOnDestroy: TNotifyEvent;
    function canRun: boolean;
  public
    luaroutine: string;
    luaroutineindex: integer;
    owner: TPersistent;

    synchronizeparam: integer;
    synchronizeparamcount: integer;
    syncvm: Plua_State;

    selfdestructing: boolean;
    procedure notify_event(Sender: TObject);
    procedure selection_change_event(Sender: TObject; User: boolean);
    procedure MouseEvent(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: integer);
    procedure mouse_move_event(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure mouse_wheel_up_down_event(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var h: boolean);
    procedure KeyPressEvent(Sender: TObject; var Key: char);
    procedure KeyEvent(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure tree_view_expand_or_close_event(Sender: TObject; Node: TTreeNode;
      var Allow: boolean);

    procedure lv_checked_item_event(Sender: TObject; Item: TListItem);
    procedure lv_column_click_event(Sender: TObject; c: TListColumn);
    procedure lv_select_item_event(Sender: TObject; Item: TListItem; Selected: boolean);
    procedure lv_compare_event(Sender: TObject; Item1, Item2: TListItem;
      Data: integer; var Compare: integer);

    procedure lv_custom_draw_event(Sender: TCustomListView; const ARect: TRect;
      var DefaultDraw: boolean);
    procedure lv_custom_draw_item_event(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: boolean);
    procedure lv_custom_draw_sub_item_event(Sender: TCustomListView;
      Item: TListItem; SubItem: integer; State: TCustomDrawState; var DefaultDraw: boolean);

    procedure lv_advanced_custom_draw_event(Sender: TCustomListView;
      const ARect: TRect; Stage: TCustomDrawStage; var DefaultDraw: boolean);
    procedure lv_advanced_custom_draw_item_event(Sender: TCustomListView;
      Item: TListItem; State: TCustomDrawState; Stage: TCustomDrawStage; var DefaultDraw: boolean);
    procedure lv_advanced_custom_draw_sub_item_event(Sender: TCustomListView;
      Item: TListItem; SubItem: integer; State: TCustomDrawState; Stage: TCustomDrawStage;
      var DefaultDraw: boolean);

    procedure can_resize_event(Sender: TObject; var NewSize: integer; var Accept: boolean);

    procedure close_event(Sender: TObject; var CloseAction: TCloseAction);
    procedure close_query_event(Sender: TObject; var CanClose: boolean);
    function memory_record_activate_event(Sender: TObject;
      before, currentstate: boolean): boolean;
    procedure memory_record_changed_value_event(Sender: TObject; oldvalue, newvalue: string);

    procedure disassembler_selection_change_event(Sender: TObject; address, address2: ptruint);
    function disassembler_extra_line_render(Sender: TObject; Address: ptruint;
      above_instruction: boolean; selected: boolean; var x: integer; var y: integer): TRasterImage;

    procedure byte_select_event(Sender: TObject; address: ptruint; address2: ptruint);
    procedure address_change_event(Sender: TObject; address: ptruint);
    procedure drop_files_event(Sender: TObject; filenames: array of string);

    function auto_guess_event(address: ptruint;
      original_variable_type: t_variable_type): t_variable_type;
    procedure d3d_click_event(renderobject: TObject; x, y: integer);
    function d3d_key_down_event(VirtualKey: dword; char: pchar): boolean;
    function disassemble_event(Sender: TObject; address: ptruint;
      var ldd: t_last_disassemble_data; var output: string; var description: string): boolean;

    function auto_assembler_callback(parameters: string; syntaxcheckonly: boolean): string;
    function structure_dissect_event(structure: TObject; address: ptruint): boolean;

    function address_lookup_callback(address: ptruint): string;
    function symbol_lookup_callback(s: string): ptruint;
    function structure_name_lookup(var address: ptruint; var Name: string): boolean;

    function structure_list_callback(callbackid: integer; list: TStringList;
      max: integer = -1): boolean;
    function element_list_callback(moduleid: integer; typeid: integer;
      list: TStringList): boolean;

    function speed_hack_set_speed_event(speed: single; out r: boolean;
      out error: string): boolean;
    function speed_hack_on_activate(out r: boolean; out error: string): boolean;

    procedure assembler_event(address: qword; instruction: string; var bytes: t_assembler_bytes);
    procedure auto_assembler_prologue_event(code: TStrings; syntaxcheckonly: boolean);
    procedure auto_assembler_template_callback(script: TStrings; Sender: TObject);
    procedure screen_form_event(Sender: TObject; Form: TCustomForm);
    procedure process_opened_event(processid: THandle; processhandle: DWORD; Caption: string);

    function breakpoint_event(bp: pointer; context: pointer): boolean;
    function mem_rec_change_event(al: TObject; memrec: t_memory_record): boolean;
    function get_display_value_event(mr: TObject; var Value: string): boolean;
    procedure mem_scan_gui_update_routine(Sender: TObject; total_addresses_to_scan: qword;
      currently_scanned: qword; foundcount: qword);

    procedure hex_view_text_render_event(Sender: TObject; address: ptruint; var Text: string);
    procedure draw_item_event(Control: TWinControl; Index: integer; ARect: TRect;
      State: TOwnerDrawState);
    procedure menu_draw_item_event(Sender: TObject; Canvas: TCanvas;
      ARect: TRect; State: TOwnerDrawState);
    procedure db_custom_draw_event(Sender: t_diagram_block; const ARect: TRect;
      before_paint: boolean; var DefaultDraw: boolean);
    procedure context_popup_event(Sender: TObject; MousePos: TPoint; var Handled: boolean);
    procedure tab_get_image_event(Sender: TObject; TabIndex: integer; var ImageIndex: integer);
    procedure measure_item_event(Control: TWinControl; Index: integer; var AHeight: integer);
    procedure disassembler_view_override_callback(address: ptruint;
      var addressstring: string; var bytestring: string; var opcode_string: string;
      var parameterstring: string; var special_string: string);
    function help_event(Command: word; Data: PtrInt; var CallHelp: boolean): boolean;
    procedure vst_get_text_event(Sender: TBaseVirtualTree; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType; var CellText: string);
    procedure vt_free_node_event(Sender: TBaseVirtualTree; Node: PVirtualNode);
    procedure vt_init_node_event(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
      var InitialStates: TVirtualNodeInitStates);
    procedure vt_changing_event(Sender: TBaseVirtualTree; Node: PVirtualNode;
      var Allowed: boolean);
    procedure vt_paint_text(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas;
      Node: PVirtualNode; Column: TColumnIndex; TextType: TVSTTextType);
    procedure vt_draw_text_event(Sender: TBaseVirtualTree; TargetCanvas: TCanvas;
      Node: PVirtualNode; Column: TColumnIndex; const CellText: string;
      const CellRect: TRect; var DefaultDraw: boolean);

    procedure synchronize;
    procedure queue;

    procedure push_function(L: PLua_state = nil);

    constructor Create;
    destructor Destroy; override;
  published
    property OnDestroy: TNotifyEvent read fOnDestroy write fOnDestroy;
  end;

procedure cleanup_lua_call(event: TMethod);

procedure set_method_property(O: TObject; propertyname: string; method: TMethod);

function lua_caller_notify_event(L: PLua_state): integer; cdecl;
function lua_caller_selection_change_event(L: PLua_state): integer; cdecl;
function lua_caller_close_event(L: PLua_state): integer; cdecl;
function lua_caller_mouse_event(L: PLua_state): integer; cdecl;
function lua_caller_mouse_move_event(L: PLua_state): integer; cdecl;
function lua_caller_mouse_wheel_up_down_event(L: PLua_state): integer; cdecl;
function lua_caller_key_press_event(L: PLua_state): integer; cdecl;
function lua_caller_key_event(L: PLua_state): integer; cdecl;
function lua_caller_tree_view_expand_or_close_event(L: PLua_state): integer; cdecl;
function lua_caller_lv_checked_item_event(L: PLua_state): integer; cdecl;
function lua_caller_lv_select_item_event(L: PLua_state): integer; cdecl;

function lua_caller_memory_record_activate_event(L: PLua_state): integer; cdecl;
function lua_caller_disassembler_selection_change_event(L: PLua_state): integer; cdecl;
function lua_caller_byte_select_event(L: PLua_state): integer; cdecl;
function lua_caller_address_change_event(L: PLua_state): integer; cdecl;

function lua_caller_d3d_click_event(L: PLua_state): integer; cdecl;
function lua_caller_d3d_key_down_event(L: PLua_state): integer; cdecl;

function lua_caller_screen_form_event(L: PLua_state): integer; cdecl;
function lua_caller_breakpoint_event(L: PLua_state): integer; cdecl;

procedure lua_caller_push_method_property(L: PLua_state; m: TMethod; typename: string);
procedure lua_caller_set_method_property(L: PLua_state; c: TObject; prop: string;
  typename: string; luafunctiononstack: integer); overload;
procedure lua_caller_set_method_property(L: PLua_state; var m: TMethod;
  typename: string; luafunctiononstack: integer); overload;

function luacaller_get_function_header_and_method_for_type(typeinfo: PTypeInfo;
  lc: pointer; Name: string; header: TStrings): Tmethod;

implementation

uses
  luahandler, LuaByteTable, MainUnit, disassemblerviewunit,
  hexviewunit, d3dhookUnit, LuaClass, debuggertypedefinitions, memscan,
  symbolhandler, symbolhandlerstructs, Menus, BreakpointTypeDef, StringHashList;

resourcestring
  rs_this_type_of_method = 'This type of method:';
  rs_is_not_yet_supported = ' is not yet supported';
  rs_auto_assembler_callback_lua_function_error = 'AutoAssemblerCallback: Lua Function error(';
  rs_structure_dissect_event_lua_function_error = 'StructureDissectEvent: Lua Function error(';

type
  t_lua_call_data = class(TObject)
    GetMethodProp: lua_CFunction;
    SetMethodProp: pointer;
    luafunctionheader: string;
  end;

var
  lua_call_hash_list: TStringHashList;

function luacaller_get_function_header_and_method_for_type(typeinfo: PTypeInfo;
  lc: pointer; Name: string; header: TStrings): Tmethod;
var
  i: integer;
  lcd: t_lua_call_data;
begin
  Result.Code := nil;
  Result.Data := nil;

  lcd := lua_call_hash_list.Data[typeinfo.Name];
  if lcd <> nil then
  begin
    Result.Code := lcd.SetMethodProp;
    Result.Data := lc;

    if header <> nil then
      header.Text := format(lcd.luafunctionheader, [Name]);
  end;
end;

procedure lua_caller_set_method_property(L: PLua_state; var m: TMethod;
  typename: string; luafunctiononstack: integer);
var
  lc: t_lua_caller;
  i, r: integer;

  newcode: pointer;
  lcd: t_lua_call_data;
begin

  if lua_isnil(L, luafunctiononstack) then
  begin
    cleanup_lua_call(m);
    m.code := nil;
    m.Data := nil;
    exit;
  end;

  lcd := lua_call_hash_list.Data[typename];
  if lcd = nil then
    raise Exception.Create(rs_this_type_of_method + typename + rs_is_not_yet_supported);

  newcode := lcd.SetMethodProp;

  cleanup_lua_call(m);
  lc := nil;

  if lua_isfunction(L, luafunctiononstack) then
  begin
    lua_pushvalue(L, luafunctiononstack);
    r := luaL_ref(L, LUA_REGISTRYINDEX);

    lc := t_lua_caller.Create;
    lc.luaroutineIndex := r;
  end
  else
  if lua_isstring(L, luafunctiononstack) then
  begin
    lc := t_lua_caller.Create;
    lc.luaroutine := Lua_ToString(L, luafunctiononstack);
  end;

  if lc <> nil then
  begin
    m.Data := lc;
    m.code := newcode;
  end;
end;

procedure lua_caller_set_method_property(L: PLua_state; c: TObject; prop: string;
  typename: string; luafunctiononstack: integer);
var
  m: tmethod;
begin
  m := GetMethodProp(c, prop);
  lua_caller_set_method_property(L, m, typename, luafunctiononstack);
  setMethodProp(c, prop, m);
end;

procedure lua_caller_push_method_property(L: PLua_state; m: TMethod; typename: string);
var
  f: lua_CFunction;
  i: integer;
  lcd: t_lua_call_data;
begin
  lcd := lua_call_hash_list.Data[typename];
  if lcd = nil then
    raise Exception.Create(rs_this_type_of_method + typename + rs_is_not_yet_supported);

  f := lcd.GetMethodProp;

  if m.Data = nil then
  begin
    lua_pushnil(L);
    exit;
  end;

  if TObject(m.Data) is t_lua_caller then
    t_lua_caller(m.Data).push_function(L)
  else
  begin

    lua_pushlightuserdata(L, m.code);
    lua_pushlightuserdata(L, m.Data);
    lua_pushcclosure(L, f, 2);
  end;
end;

procedure cleanup_lua_call(event: TMethod);
begin
  if (event.code <> nil) and (event.Data <> nil) and (TObject(event.Data) is t_lua_caller) then
    t_lua_caller(event.Data).Free;
end;

procedure set_method_property(O: TObject; propertyname: string; method: TMethod);
var
  orig: TMethod;
begin
  orig := GetMethodProp(o, propertyname);
  cleanup_lua_call(orig);
  SetMethodProp(O, propertyname, method);
end;

constructor t_lua_caller.Create;
begin
  luaroutineindex := -1;
end;

destructor t_lua_caller.Destroy;
var
  vmused: Plua_State;
begin
  if assigned(OnDestroy) then
    OnDestroy(Self);

  vmused := syncvm;
  if vmused = nil then
    vmused := lua_vm;

  if luaroutineindex <> -1 then
    luaL_unref(vmused, LUA_REGISTRYINDEX, luaroutineindex);
end;

function t_lua_caller.canRun: boolean;
var
  base_owner: TComponent;
begin
  base_owner := TComponent(owner);
  if base_owner <> nil then
  begin
    while (not (base_owner is TCustomForm)) and (base_owner.Owner <> nil) do
      base_owner := base_owner.owner;
  end;

  Result := (base_owner = nil) or (not ((base_owner is tce_form) and
    (tce_form(base_owner).designsurface <> nil) and (tce_form(base_owner).designsurface.active)));
end;

procedure t_lua_caller.push_function(L: PLua_state = nil);
begin
  if L = nil then
    L := lua_vm;

  if luaroutineindex = -1 then
    lua_getglobal(L, PChar(luaroutine))
  else
    lua_rawgeti(L, LUA_REGISTRYINDEX, luaroutineindex);
end;

procedure t_lua_caller.synchronize;
var
  paramcount: integer;
  i: integer;
begin
  selfdestructing := True;

  push_function(syncvm);
  if synchronizeparam > 0 then
  begin
    if synchronizeparamcount = 0 then
      synchronizeparamcount := 1;

    for i := 0 to synchronizeparamcount - 1 do
      lua_pushvalue(syncvm, synchronizeparam + i);

    paramcount := synchronizeparamcount;
  end
  else
  begin
    lua_pushnil(syncvm);
    paramcount := 1;
  end;

  lua_pcall(syncvm, paramcount, 1, 0);

  Free;
end;

procedure t_lua_caller.queue;
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    selfdestructing := True;
    push_function(lua_vm);
    lua_pcall(lua_vm, 0, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;

  Free;
end;

procedure t_lua_caller.selection_change_event(Sender: TObject; User: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try

    if canRun then
    begin
      push_function;

      luaclass_new_class(lua_vm, Sender);
      lua_pushboolean(lua_vm, User);

      lua_pcall(lua_vm, 2, 0, 0);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.notify_event(Sender: TObject);
var
  oldstack: integer;
  l: Plua_State;
begin
  try
    l := get_lua_state;
    oldstack := lua_gettop(L);

    if canRun then
    begin
      push_function(L);
      luaclass_new_class(L, Sender);

      lua_pcall(L, 1, 0, 0);
    end;
  finally
    lua_settop(L, oldstack);
  end;
end;

procedure t_lua_caller.close_event(Sender: TObject; var CloseAction: TCloseAction);
var
  oldstack: integer;
  ca: integer;
  l: Plua_state;
begin
  L := get_lua_state;
  oldstack := lua_gettop(L);

  try
    if canRun then
    begin
      push_function;
      luaclass_new_class(L, Sender);
      lua_pushinteger(L, integer(closeaction));

      if lua_pcall(L, 2, 1, 0) = 0 then
      begin
        if lua_gettop(L) > 0 then
        begin
          ca := lua_tointeger(L, -1);
          CloseAction := TCloseAction(ca);
        end;
      end
      else
        closeAction := caHide;

      if mainform.mustclose then
        closeaction := cahide;

    end
    else
      closeaction := caHide;
  finally
    lua_settop(L, oldstack);
  end;
end;

procedure t_lua_caller.close_query_event(Sender: TObject; var CanClose: boolean);
var
  oldstack: integer;
  L: Plua_State;
begin
  L := get_lua_state;
  oldstack := lua_gettop(L);

  try
    if canRun then
    begin
      push_function;
      luaclass_new_class(L, Sender);

      if lua_pcall(L, 1, 1, 0) = 0 then
      begin
        if lua_gettop(L) > 0 then
          canclose := lua_toboolean(L, -1);
      end;
    end;
  finally
    lua_settop(L, oldstack);
  end;
end;

procedure t_lua_caller.memory_record_changed_value_event(Sender: TObject;
  oldvalue, newvalue: string);
var
  oldstack: integer;
  l: Plua_State;
begin
  l := get_lua_state;
  oldstack := lua_gettop(L);

  try
    if canRun then
    begin
      push_function;
      luaclass_new_class(L, Sender);
      lua_pushstring(L, oldvalue);
      lua_pushstring(L, newvalue);

      lua_pcall(L, 3, 1, 0);
    end;
  finally
    lua_settop(L, oldstack);
  end;
end;

function t_lua_caller.memory_record_activate_event(Sender: TObject;
  before, currentstate: boolean): boolean;
var
  oldstack: integer;
  l: Plua_State;
begin
  Result := True;
  l := get_lua_state;
  oldstack := lua_gettop(L);

  try
    if canRun then
    begin
      push_function;
      luaclass_new_class(L, Sender);
      lua_pushboolean(L, before);
      lua_pushboolean(L, currentstate);

      lua_pcall(L, 3, 1, 0);

      if lua_gettop(L) > 0 then
        Result := lua_toboolean(L, -1);

    end;
  finally
    lua_settop(L, oldstack);
  end;
end;

function t_lua_caller.disassembler_extra_line_render(Sender: TObject;
  Address: ptruint; above_instruction: boolean; selected: boolean; var x: integer;
  var y: integer): TRasterImage;
var
  oldstack: integer;
begin
  Result := nil;
  oldstack := lua_gettop(lua_vm);

  try

    if canrun then
    begin
      push_function;
      luaclass_new_class(lua_vm, Sender);
      lua_pushinteger(lua_vm, address);
      lua_pushboolean(lua_vm, above_instruction);
      lua_pushboolean(lua_vm, selected);

      lua_pcall(lua_vm, 4, 3, 0);

      Result := lua_to_ce_user_data(lua_vm, 1);
      if not lua_isnil(lua_vm, 2) then
        x := lua_tointeger(lua_vm, 2);

      if not lua_isnil(lua_vm, 3) then
        y := lua_tointeger(lua_vm, 3);

    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.disassembler_selection_change_event(Sender: TObject;
  address, address2: ptruint);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try

    if canRun then
    begin
      push_function;
      luaclass_new_class(lua_vm, Sender);
      lua_pushinteger(lua_vm, address);
      lua_pushinteger(lua_vm, address2);

      lua_pcall(lua_vm, 3, 0, 0);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.byte_select_event(Sender: TObject; address: ptruint; address2: ptruint);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try

    if canRun then
    begin
      push_function;
      luaclass_new_class(lua_vm, Sender);
      lua_pushinteger(lua_vm, address);
      lua_pushinteger(lua_vm, address2);

      lua_pcall(lua_vm, 3, 0, 0);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.d3d_key_down_event(VirtualKey: dword; char: pchar): boolean;
var
  oldstack: integer;
begin
  Result := True;
  oldstack := lua_gettop(lua_vm);

  try

    if canRun then
    begin
      push_function;
      lua_pushinteger(lua_vm, VirtualKey);
      lua_pushstring(lua_vm, char);
      if lua_pcall(lua_vm, 2, 1, 0) = 0 then
        Result := lua_toboolean(lua_vm, -1);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.d3d_click_event(renderobject: TObject; x, y: integer);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try

    if canRun then
    begin
      push_function;
      luaclass_new_class(lua_vm, renderobject);
      lua_pushinteger(lua_vm, x);
      lua_pushinteger(lua_vm, y);
      lua_pcall(lua_vm, 3, 0, 0);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.address_change_event(Sender: TObject; address: ptruint);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try

    if canRun then
    begin
      push_function;
      luaclass_new_class(lua_vm, Sender);
      lua_pushinteger(lua_vm, address);

      lua_pcall(lua_vm, 2, 0, 0);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.drop_files_event(Sender: TObject; filenames: array of string);
var
  oldstack: integer;
  i: integer;
  t: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try

    if canRun then
    begin
      push_function;
      luaclass_new_class(lua_vm, Sender);
      lua_newtable(lua_vm);

      t := lua_gettop(lua_vm);

      for i := 0 to length(filenames) - 1 do
      begin
        lua_pushinteger(lua_vm, i + 1);
        lua_pushstring(lua_vm, filenames[i]);
        lua_settable(lua_vm, t);
      end;

      lua_pcall(lua_vm, 2, 0, 0);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.auto_guess_event(address: ptruint;
  original_variable_type: t_variable_type): t_variable_type;
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try

    push_function;
    lua_pushinteger(lua_vm, address);
    lua_pushinteger(lua_vm, integer(original_variable_type));
    if lua_pcall(lua_vm, 2, 1, 0) = 0 then
      Result := t_variable_type(lua_tointeger(lua_vm, -1))
    else
      Result := original_variable_type;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.mouse_wheel_up_down_event(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var h: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushinteger(lua_vm, MousePos.x);
    lua_pushinteger(lua_vm, MousePos.y);

    lua_pcall(lua_vm, 3, 1, 0);
    if not lua_isboolean(lua_vm, -1) then
      h := lua_toboolean(lua_vm, -1);

  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.mouse_move_event(Sender: TObject; Shift: TShiftState; X, Y: integer);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushinteger(lua_vm, x);
    lua_pushinteger(lua_vm, y);

    lua_pcall(lua_vm, 3, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.MouseEvent(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushinteger(lua_vm, integer(Button));
    lua_pushinteger(lua_vm, x);
    lua_pushinteger(lua_vm, y);

    lua_pcall(lua_vm, 4, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.KeyPressEvent(Sender: TObject; var Key: char);
var
  oldstack: integer;
  s: string;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushstring(lua_vm, key);
    if lua_pcall(lua_vm, 2, 1, 0) = 0 then
    begin
      if lua_isstring(lua_vm, -1) then
      begin
        s := lua_tostring(lua_vm, -1);
        if length(s) > 0 then
          key := s[1]
        else
          key := #0;
      end
      else
      if lua_isnumber(lua_vm, -1) then
        key := chr(lua_tointeger(lua_vm, -1))
      else
        key := #0;
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.KeyEvent(Sender: TObject; var Key: word; Shift: TShiftState);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushinteger(lua_vm, key);
    if lua_pcall(lua_vm, 2, 1, 0) = 0 then
    begin
      if lua_isnumber(lua_vm, -1) then
        key := lua_tointeger(lua_vm, -1);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.tree_view_expand_or_close_event(Sender: TObject;
  Node: TTreeNode; var Allow: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, node);
    if lua_pcall(lua_vm, 2, 1, 0) = 0 then
    begin
      if lua_isboolean(lua_vm, -1) then
        allow := lua_toboolean(lua_vm, -1);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.lv_checked_item_event(Sender: TObject; Item: TListItem);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, item);
    lua_pcall(lua_vm, 2, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.lv_column_click_event(Sender: TObject; c: TListColumn);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, c);
    lua_pcall(lua_vm, 2, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.lv_select_item_event(Sender: TObject; Item: TListItem; selected: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, item);
    lua_pushboolean(lua_vm, selected);
    lua_pcall(lua_vm, 3, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.lv_compare_event(Sender: TObject; Item1, Item2: TListItem;
  Data: integer; var Compare: integer);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, item1);
    luaclass_new_class(lua_vm, item2);
    lua_pushinteger(lua_vm, Data);
    if lua_pcall(lua_vm, 4, 1, 0) = 0 then
      compare := lua_tointeger(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.lv_advanced_custom_draw_event(Sender: TCustomListView;
  const ARect: TRect; Stage: TCustomDrawStage; var DefaultDraw: boolean);
var
  oldstack: integer;
  l: Plua_State;
begin
  l := get_lua_state;

  try
    oldstack := lua_gettop(l);
    push_function(l);
    luaclass_new_class(l, Sender);
    lua_pushrect(L, arect);
    lua_pushinteger(L, integer(Stage));
    lua_pushboolean(L, DefaultDraw);

    if lua_pcall(l, 4, 1, 0) = 0 then
      DefaultDraw := lua_toboolean(l, -1);
  finally
    lua_settop(l, oldstack);
  end;
end;

procedure t_lua_caller.lv_advanced_custom_draw_item_event(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; Stage: TCustomDrawStage; var DefaultDraw: boolean);
var
  oldstack: integer;
  l: Plua_State;
  i: integer;
begin
  l := get_lua_state;

  try
    oldstack := lua_gettop(l);
    push_function(l);
    luaclass_new_class(l, Sender);
    luaclass_new_class(l, Item);
    lua_newtable(L);

    for i := 0 to 8 do
      if TCustomDrawStateFlag(i) in state then
      begin
        lua_pushinteger(L, i);
        lua_pushboolean(L, True);
        lua_settable(L, -3);
      end;

    lua_pushinteger(L, integer(stage));

    lua_pushboolean(L, DefaultDraw);

    if lua_pcall(l, 5, 1, 0) = 0 then
      DefaultDraw := lua_toboolean(l, -1);
  finally
    lua_settop(l, oldstack);
  end;
end;

procedure t_lua_caller.lv_advanced_custom_draw_sub_item_event(Sender: TCustomListView;
  Item: TListItem; SubItem: integer; State: TCustomDrawState; Stage: TCustomDrawStage;
  var DefaultDraw: boolean);
var
  oldstack: integer;
  l: Plua_State;
  i: integer;
begin
  l := get_lua_state;

  try
    oldstack := lua_gettop(l);
    push_function(l);
    luaclass_new_class(l, Sender);
    luaclass_new_class(l, Item);
    lua_pushinteger(L, SubItem);
    lua_newtable(L);

    for i := 0 to 8 do
      if TCustomDrawStateFlag(i) in state then
      begin
        lua_pushinteger(L, i);
        lua_pushboolean(L, True);
        lua_settable(L, -3);
      end;

    lua_pushinteger(L, integer(stage));

    lua_pushboolean(L, DefaultDraw);

    if lua_pcall(l, 6, 1, 0) = 0 then
      DefaultDraw := lua_toboolean(l, -1);
  finally
    lua_settop(l, oldstack);
  end;
end;

procedure t_lua_caller.lv_custom_draw_event(Sender: TCustomListView;
  const ARect: TRect; var DefaultDraw: boolean);
var
  oldstack: integer;
  l: Plua_State;
begin
  l := get_lua_state;

  try
    oldstack := lua_gettop(l);
    push_function(l);
    luaclass_new_class(l, Sender);
    lua_pushrect(L, arect);
    lua_pushboolean(L, DefaultDraw);

    if lua_pcall(l, 3, 1, 0) = 0 then
      DefaultDraw := lua_toboolean(l, -1);
  finally
    lua_settop(l, oldstack);
  end;
end;

procedure t_lua_caller.lv_custom_draw_item_event(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
var
  oldstack: integer;
  l: Plua_State;
  i: integer;
begin
  l := get_lua_state;

  try
    oldstack := lua_gettop(l);
    push_function(l);
    luaclass_new_class(l, Sender);
    luaclass_new_class(l, Item);
    lua_newtable(L);

    for i := 0 to 8 do
      if TCustomDrawStateFlag(i) in state then
      begin
        lua_pushinteger(L, i);
        lua_pushboolean(L, True);
        lua_settable(L, -3);
      end;

    lua_pushboolean(L, DefaultDraw);

    if lua_pcall(l, 4, 1, 0) = 0 then
      DefaultDraw := lua_toboolean(l, -1);
  finally
    lua_settop(l, oldstack);
  end;
end;

procedure t_lua_caller.lv_custom_draw_sub_item_event(Sender: TCustomListView;
  Item: TListItem; SubItem: integer; State: TCustomDrawState; var DefaultDraw: boolean);
var
  oldstack: integer;
  l: Plua_State;
  i: integer;
begin
  l := get_lua_state;

  try
    oldstack := lua_gettop(l);
    push_function(l);
    luaclass_new_class(l, Sender);
    luaclass_new_class(l, Item);
    lua_pushinteger(L, SubItem);
    lua_newtable(L);

    for i := 0 to 8 do
      if TCustomDrawStateFlag(i) in state then
      begin
        lua_pushinteger(L, i);
        lua_pushboolean(L, True);
        lua_settable(L, -3);
      end;

    lua_pushboolean(L, DefaultDraw);

    if lua_pcall(l, 5, 1, 0) = 0 then
      DefaultDraw := lua_toboolean(l, -1);
  finally
    lua_settop(l, oldstack);
  end;
end;

procedure t_lua_caller.can_resize_event(Sender: TObject; var NewSize: integer;
  var Accept: boolean);
var
  oldstack: integer;
  l: Plua_State;
begin
  try
    l := get_lua_state;
    oldstack := lua_gettop(L);
    push_function;
    luaclass_new_class(L, Sender);
    lua_pushinteger(L, newsize);

    if lua_pcall(L, 2, 2, 0) = 0 then
    begin
      newsize := lua_tointeger(L, 1);
      accept := lua_toboolean(L, 2);
    end;
  finally
    lua_settop(L, oldstack);
  end;
end;

function t_lua_caller.disassemble_event(Sender: TObject; address: ptruint;
  var ldd: t_last_disassemble_data; var output: string; var description: string): boolean;
var
  oldstack: integer;
  lddentry: integer;
  l: Plua_State;
begin
  Result := False;
  try
    L := get_lua_state;
    oldstack := lua_gettop(L);

    lua_newtable(L);
    lddentry := lua_gettop(L);
    last_disassembler_data_to_table(L, lddentry, ldd);

    push_function;
    luaclass_new_class(l, Sender);
    lua_pushinteger(L, address);
    lua_pushvalue(L, lddentry);
    if output <> '' then
      lua_pushstring(l, output)
    else
      lua_pushnil(l);

    if description <> '' then
      lua_pushstring(l, description)
    else
      lua_pushnil(l);

    if lua_pcall(L, 5, 2, 0) = 0 then
    begin
      if not lua_isnil(L, -2) then
      begin
        Result := True;
        output := Lua_ToString(L, -2);

        if not lua_isnil(L, -1) then
          description := Lua_ToString(L, -1)
        else
          description := '';

        last_disassembler_data_from_table(L, lddentry, ldd);
      end;
    end;

  finally
    lua_settop(L, oldstack);
  end;
end;

function t_lua_caller.auto_assembler_callback(parameters: string;
  syntaxcheckonly: boolean): string;
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try

    push_function;
    lua_pushstring(lua_vm, parameters);
    lua_pushboolean(lua_vm, syntaxcheckonly);
    if lua_pcall(lua_vm, 2, 2, 0) = 0 then
    begin
      if lua_isnil(lua_vm, -2) and lua_isstring(lua_vm, -1) then
        raise Exception.Create(Lua_ToString(lua_vm, -1));

      Result := Lua_ToString(lua_vm, -2);
    end
    else
      raise Exception.Create(rs_auto_assembler_callback_lua_function_error +
        lua_tostring(lua_vm, -1) + ')');

  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.structure_dissect_event(structure: TObject; address: ptruint): boolean;
var
  oldstack: integer;
begin
  Result := False;
  oldstack := lua_gettop(lua_vm);

  try

    push_function;
    luaclass_new_class(lua_vm, structure);
    lua_pushinteger(lua_vm, address);
    if lua_pcall(lua_vm, 2, 1, 0) = 0 then
      Result := lua_toboolean(lua_vm, -1)
    else
      raise Exception.Create(rs_structure_dissect_event_lua_function_error +
        lua_tostring(lua_vm, -1) + ')');
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.screen_form_event(Sender: TObject; Form: TCustomForm);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    try
      if canRun then
      begin
        push_function;
        luaclass_new_class(lua_vm, form);
        lua_pcall(lua_vm, 1, 0, 0);
      end;
    finally
      lua_settop(lua_vm, oldstack);
    end;
  except
  end;
end;

function t_lua_caller.breakpoint_event(bp: Pointer; context: pointer): boolean;
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try

    if canRun then
    begin
      if context <> nil then
      begin
        push_function;

        Result := lua_on_breakpoint(0, context, True);
      end;
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.mem_rec_change_event(al: TObject; memrec: t_memory_record): boolean;
var
  oldstack: integer;
begin
  Result := False;

  oldstack := lua_gettop(lua_vm);
  try

    if canRun then
    begin
      push_function;
      luaclass_new_class(lua_vm, al);
      luaclass_new_class(lua_vm, memrec);

      if lua_pcall(lua_vm, 2, 1, 0) = 0 then
        if not lua_isnil(lua_vm, -1) then
          Result := lua_toboolean(lua_vm, -1);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.get_display_value_event(mr: TObject; var Value: string): boolean;
var
  oldstack: integer;
begin
  Result := False;
  oldstack := lua_gettop(lua_vm);
  try
    if canRun then
    begin
      push_function;
      luaclass_new_class(lua_vm, mr);
      lua_pushstring(lua_vm, Value);
      if lua_pcall(lua_vm, 2, 2, 0) = 0 then
      begin
        Result := lua_toboolean(lua_vm, -2);
        if Result then
          Value := Lua_ToString(lua_vm, -1);
      end;
    end;

  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.mem_scan_gui_update_routine(Sender: TObject;
  total_addresses_to_scan: qword; currently_scanned: qword; foundcount: qword);
var
  oldstack: integer;
  l: Plua_State;
begin
  l := luahandler.get_lua_state;

  try
    oldstack := lua_gettop(l);
    if canRun then
    begin
      push_function(l);
      luaclass_new_class(l, Sender);
      lua_pushinteger(l, total_addresses_to_scan);
      lua_pushinteger(l, currently_scanned);
      lua_pushinteger(l, foundcount);
      lua_pcall(l, 4, 0, 0);
    end;
  finally
    lua_settop(l, oldstack);
  end;
end;

function t_lua_caller.address_lookup_callback(address: ptruint): string;
var
  oldstack: integer;
begin
  Result := '';
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    lua_pushinteger(lua_vm, address);
    if lua_pcall(lua_vm, 1, 1, 0) = 0 then
      if not lua_isnil(lua_vm, -1) then
        Result := Lua_ToString(lua_vm, -1);

  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.symbol_lookup_callback(s: string): ptruint;
var
  oldstack: integer;
begin
  Result := 0;
  if lua_vm = nil then exit;
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    lua_pushstring(lua_vm, s);
    if lua_pcall(lua_vm, 1, 1, 0) = 0 then
      if not lua_isnil(lua_vm, -1) then
        Result := lua_tointeger(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.structure_name_lookup(var address: ptruint; var Name: string): boolean;
var
  oldstack: integer;
begin
  Result := False;
  oldstack := lua_gettop(lua_vm);
  try

    push_function;
    lua_pushinteger(lua_vm, address);
    if lua_pcall(lua_vm, 1, 2, 0) = 0 then
    begin
      Result := lua_isnil(lua_vm, -2) = False;

      if Result then
        Name := Lua_ToString(lua_vm, -2);

      if not lua_isnil(lua_vm, -1) then
        address := lua_tointeger(lua_vm, -1);
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.structure_list_callback(callbackid: integer; list: TStringList;
  max: integer = -1): boolean;
var
  oldstack: integer;
  len: integer;
  i: integer;
  l: Plua_State;

  Name: string;
  id1: integer;
  id2: integer;

  si: tdb_struct_info;
begin
  Result := False;
  l := lua_vm;
  oldstack := lua_gettop(l);

  try
    push_function;
    lua_pushinteger(L, max);
    if lua_pcall(l, 1, 1, 0) = 0 then
    begin
      if not lua_istable(l, -1) then exit(False);

      len := lua_objlen(l, -1);

      for i := 1 to len do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, -2);

        if lua_istable(L, -1) then
        begin
          lua_pushstring(L, 'name');
          lua_gettable(L, -2);
          Name := Lua_ToString(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'id1');
          lua_gettable(L, -2);
          id1 := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'id2');
          lua_gettable(L, -2);
          id2 := lua_tointeger(L, -1);
          lua_pop(L, 1);

          si := tdb_struct_info.Create;
          si.moduleid := id1;
          si.typeid := id2;
          si.callbackid := callbackid;
          list.AddObject(Name, si);

          if (max <> -1) and (list.Count >= max) then break;
        end else
          exit(False);

        lua_pop(L, 1);
      end;

      Result := True;
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.element_list_callback(moduleid: integer; typeid: integer;
  list: TStringList): boolean;
var
  oldstack: integer;
  len: integer;
  i: integer;
  l: Plua_State;

  Name: string;
  offset: integer;
  vartype: integer;

  ei: tdb_element_info;
begin
  Result := False;
  l := lua_vm;
  oldstack := lua_gettop(l);

  try
    push_function;
    lua_pushinteger(L, moduleid);
    lua_pushinteger(L, typeid);
    if lua_pcall(l, 2, 1, 0) = 0 then
    begin
      if not lua_istable(l, -1) then exit(False);

      len := lua_objlen(l, -1);
      for i := 1 to len do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, -2);

        if lua_istable(L, -1) then
        begin
          lua_pushstring(L, 'name');
          lua_gettable(L, -2);
          Name := Lua_ToString(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'offset');
          lua_gettable(L, -2);
          offset := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'vartype');
          lua_gettable(L, -2);
          vartype := lua_tointeger(L, -1);
          lua_pop(L, 1);

          ei := tdb_element_info.Create;
          ei.offset := offset;
          ei.vartype := t_variable_type(vartype);
          list.AddObject(Name, ei);

        end else
          exit(False);

        lua_pop(L, 1);
      end;

      Result := True;
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.speed_hack_set_speed_event(speed: single; out r: boolean;
  out error: string): boolean;
var
  oldstack: integer;
begin
  Result := False;
  if lua_vm = nil then exit;
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    lua_pushnumber(lua_vm, speed);
    if lua_pcall(lua_vm, 1, 3, 0) = 0 then
    begin
      Result := lua_toboolean(lua_vm, -3);
      if Result then
      begin
        r := lua_toboolean(lua_vm, -2);
        if not r then
          error := Lua_ToString(lua_vm, -1);
      end;
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.speed_hack_on_activate(out r: boolean; out error: string): boolean;
var
  oldstack: integer;
begin
  Result := False;
  if lua_vm = nil then exit;
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    if lua_pcall(lua_vm, 0, 3, 0) = 0 then
    begin
      Result := lua_toboolean(lua_vm, -3);
      if Result then
      begin
        r := lua_toboolean(lua_vm, -2);
        if not r then
          error := Lua_ToString(lua_vm, -1);
      end;
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.assembler_event(address: qword; instruction: string;
  var bytes: t_assembler_bytes);
var
  oldstack: integer;
  tableindex: integer;
  maxsize: integer;
begin
  setlength(bytes, 0);

  oldstack := lua_gettop(lua_vm);
  try

    push_function;
    lua_pushinteger(lua_vm, address);
    lua_pushstring(lua_vm, instruction);

    if lua_pcall(lua_vm, 2, 1, 0) = 0 then
    begin
      if lua_istable(lua_vm, -1) then
      begin
        lua_pushvalue(lua_vm, -1);
        tableindex := lua_gettop(lua_vm);

        maxsize := lua_objlen(lua_vm, tableindex);
        setlength(bytes, maxsize);
        read_bytes_from_table(lua_vm, tableindex, @bytes[0], maxsize);
      end;
    end;
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.auto_assembler_prologue_event(code: TStrings; syntaxcheckonly: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try

    push_function;
    luaclass_new_class(lua_vm, code);
    lua_pushboolean(lua_vm, syntaxcheckonly);
    lua_pcall(lua_vm, 2, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.auto_assembler_template_callback(script: TStrings; Sender: TObject);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try

    push_function;
    luaclass_new_class(lua_vm, script);
    luaclass_new_class(lua_vm, Sender);
    lua_pcall(lua_vm, 2, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.process_opened_event(processid: THandle; processhandle: DWORD;
  Caption: string);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);

  try
    push_function;
    lua_pushinteger(lua_vm, processid);
    lua_pushinteger(lua_vm, processhandle);
    lua_pushstring(lua_vm, Caption);

    lua_pcall(lua_vm, 3, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.hex_view_text_render_event(Sender: TObject; address: ptruint;
  var Text: string);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushinteger(lua_vm, address);
    lua_pushstring(lua_vm, Text);
    lua_pcall(lua_vm, 3, 1, 0);
    if lua_isstring(lua_vm, -1) then
      Text := Lua_ToString(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.draw_item_event(Control: TWinControl; Index: integer;
  ARect: TRect; State: TOwnerDrawState);
var
  oldstack: integer;
  ti: PTypeInfo;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Control);
    lua_pushinteger(lua_vm, index);
    lua_pushrect(lua_vm, arect);

    ti := typeinfo(TOwnerDrawState);
    lua_pushstring(lua_vm, SetToString(ti, integer(state), False));
    lua_pcall(lua_vm, 4, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.menu_draw_item_event(Sender: TObject; Canvas: TCanvas;
  ARect: TRect; State: TOwnerDrawState);
var
  oldstack: integer;
  ti: PTypeInfo;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, Canvas);
    lua_pushrect(lua_vm, arect);

    ti := typeinfo(TFormState);
    lua_pushstring(lua_vm, SetToString(ti, integer(state), False));
    lua_pcall(lua_vm, 4, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.db_custom_draw_event(Sender: t_diagram_block;
  const ARect: TRect; before_paint: boolean; var DefaultDraw: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushrect(lua_vm, ARect);
    lua_pushboolean(lua_vm, before_paint);
    lua_pcall(lua_vm, 3, 1, 0);
    DefaultDraw := lua_toboolean(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.context_popup_event(Sender: TObject; MousePos: TPoint;
  var Handled: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushpoint(lua_vm, MousePos);
    lua_pcall(lua_vm, 2, 1, 0);
    Handled := lua_toboolean(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.tab_get_image_event(Sender: TObject; TabIndex: integer;
  var ImageIndex: integer);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushinteger(lua_vm, TabIndex);
    lua_pcall(lua_vm, 2, 1, 0);
    if lua_isnil(lua_vm, -1) then
      ImageIndex := -1
    else
      ImageIndex := lua_tointeger(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.measure_item_event(Control: TWinControl; Index: integer;
  var AHeight: integer);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, control);
    lua_pushinteger(lua_vm, index);
    lua_pushinteger(lua_vm, AHeight);
    lua_pcall(lua_vm, 3, 1, 0);
    if not lua_isnil(lua_vm, -1) then
      AHeight := lua_tointeger(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.disassembler_view_override_callback(address: ptruint;
  var addressstring: string; var bytestring: string; var opcode_string: string;
  var parameterstring: string; var special_string: string);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    lua_pushinteger(lua_vm, address);
    lua_pushstring(lua_vm, addressstring);
    lua_pushstring(lua_vm, bytestring);
    lua_pushstring(lua_vm, opcode_string);
    lua_pushstring(lua_vm, parameterstring);
    lua_pushstring(lua_vm, special_string);

    lua_pcall(lua_vm, 6, 5, 0);
    if not lua_isnil(lua_vm, -5) then addressstring := Lua_ToString(lua_vm, -5);
    if not lua_isnil(lua_vm, -4) then bytestring := Lua_ToString(lua_vm, -4);
    if not lua_isnil(lua_vm, -3) then opcode_string := Lua_ToString(lua_vm, -3);
    if not lua_isnil(lua_vm, -2) then parameterstring := Lua_ToString(lua_vm, -2);
    if not lua_isnil(lua_vm, -1) then special_string := Lua_ToString(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function t_lua_caller.help_event(Command: word; Data: PtrInt; var CallHelp: boolean): boolean;
var
  oldstack: integer;
begin
  Result := False;
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    lua_pushinteger(lua_vm, Command);
    lua_pushinteger(lua_vm, Data);
    lua_pushboolean(lua_vm, CallHelp);
    lua_pcall(lua_vm, 3, 2, 0);

    if not lua_isnil(lua_vm, -2) then Result := lua_toboolean(lua_vm, -2);
    if not lua_isnil(lua_vm, -1) then CallHelp := lua_toboolean(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.vst_get_text_event(Sender: TBaseVirtualTree;
  Node: PVirtualNode; Column: TColumnIndex; TextType: TVSTTextType; var CellText: string);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    if node <> nil then
      lua_pushinteger(lua_vm, node^.Index)
    else
      lua_pushinteger(lua_vm, lua_Integer(-1));

    lua_pushinteger(lua_vm, column);
    lua_pushlightuserdata(lua_vm, Node);
    lua_pushinteger(lua_vm, Ord(TextType));
    lua_pcall(lua_vm, 5, 1, 0);

    CellText := Lua_ToString(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.vt_free_node_event(Sender: TBaseVirtualTree; Node: PVirtualNode);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushlightuserdata(lua_vm, node);
    lua_pcall(lua_vm, 2, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.vt_init_node_event(Sender: TBaseVirtualTree;
  ParentNode, Node: PVirtualNode; var InitialStates: TVirtualNodeInitStates);
var
  oldstack: integer;
begin

  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushlightuserdata(lua_vm, Parentnode);
    lua_pushlightuserdata(lua_vm, Node);
    lua_pushstring(lua_vm, SetToString(ptypeinfo(typeinfo(TVirtualNodeInitStates)),
      @initialStates));
    lua_pcall(lua_vm, 4, 1, 0);

    StringToSet(ptypeinfo(typeinfo(TVirtualNodeInitStates)), Lua_ToString(lua_vm, -1),
      @InitialStates);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.vt_changing_event(Sender: TBaseVirtualTree; Node: PVirtualNode;
  var Allowed: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    lua_pushlightuserdata(lua_vm, Node);
    lua_pcall(lua_vm, 2, 1, 0);
    allowed := lua_toboolean(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.vt_paint_text(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas;
  Node: PVirtualNode; Column: TColumnIndex; TextType: TVSTTextType);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, TargetCanvas);
    lua_pushlightuserdata(lua_vm, Node);
    lua_pushinteger(lua_vm, column);
    lua_pushinteger(lua_vm, Ord(TextType));

    lua_pcall(lua_vm, 5, 0, 0);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

procedure t_lua_caller.vt_draw_text_event(Sender: TBaseVirtualTree;
  TargetCanvas: TCanvas; Node: PVirtualNode; Column: TColumnIndex; const CellText: string;
  const CellRect: TRect; var DefaultDraw: boolean);
var
  oldstack: integer;
begin
  oldstack := lua_gettop(lua_vm);
  try
    push_function;
    luaclass_new_class(lua_vm, Sender);
    luaclass_new_class(lua_vm, TargetCanvas);
    lua_pushlightuserdata(lua_vm, Node);
    lua_pushinteger(lua_vm, column);
    lua_pushstring(lua_vm, celltext);
    lua_pushrect(lua_vm, CellRect);
    lua_pcall(lua_vm, 6, 1, 0);
    defaultdraw := lua_toboolean(lua_vm, -1);
  finally
    lua_settop(lua_vm, oldstack);
  end;
end;

function lua_caller_notify_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
begin
  Result := 0;
  parameters := lua_gettop(L);

  if parameters = 1 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));

    Sender := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(L));

    TNotifyEvent(m)(Sender);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_selection_change_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  user: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  ;

  if parameters = 1 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));

    Sender := lua_to_ce_user_data(L, 1);
    user := lua_toboolean(L, 2);

    lua_pop(L, lua_gettop(L));

    TSelectionChangeEvent(m)(Sender, user);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_close_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  closeaction: TCloseAction;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);

    if parameters >= 2 then
      closeaction := TCloseAction(lua_tointeger(L, 2))
    else
      closeaction := cahide;

    lua_pop(L, lua_gettop(L));

    TCloseEvent(m)(Sender, closeaction);

    lua_pushinteger(L, integer(closeaction));
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_close_query_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  canClose: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(L));

    canClose := True;
    TCloseQueryEvent(m)(Sender, canClose);

    lua_pushboolean(L, canClose);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_mouse_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  button: TMouseButton;
  shift: TShiftState;
  x, y: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    button := TMouseButton(lua_tointeger(L, 2));

    x := lua_tointeger(L, 3);
    y := lua_tointeger(L, 4);

    lua_pop(L, lua_gettop(L));

    TMouseEvent(m)(Sender, button, [], x, y);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_mouse_move_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  x, y: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    x := lua_tointeger(L, 2);
    y := lua_tointeger(L, 3);
    lua_pop(L, lua_gettop(L));

    TMouseMoveEvent(m)(Sender, [], x, y);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_mouse_wheel_up_down_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  p: TPoint;
  b: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    p.x := lua_tointeger(L, 2);
    p.y := lua_tointeger(L, 3);
    lua_pop(L, lua_gettop(L));
    TMouseWheelUpDownEvent(m)(Sender, [], p, b);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_key_press_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  key: char;
  s: string;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    s := Lua_ToString(L, 2);
    if length(s) > 0 then
      key := s[1]
    else
      key := ' ';

    lua_pop(L, lua_gettop(L));

    TKeyPressEvent(m)(Sender, key);
    lua_pushstring(L, key);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_key_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  key: word;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    key := lua_tointeger(L, 2);

    lua_pop(L, lua_gettop(L));

    TKeyEvent(m)(Sender, key, []);
    lua_pushinteger(L, key);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_tree_view_expand_or_close_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  node: TTreenode;
  allow: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    node := lua_to_ce_user_data(L, 2);

    lua_pop(L, lua_gettop(L));

    allow := True;
    TTVExpandingEvent(m)(Sender, node, allow);
    lua_pushboolean(L, allow);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_checked_item_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  item: TListItem;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    item := lua_to_ce_user_data(L, 2);
    lua_pop(L, lua_gettop(L));

    TLVCheckedItemEvent(m)(Sender, item);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_column_click_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  c: TListColumn;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    c := lua_to_ce_user_data(L, 2);
    lua_pop(L, lua_gettop(L));

    TLVColumnClickEvent(m)(Sender, c);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_select_item_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  item: TListItem;
  selected: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    item := lua_to_ce_user_data(L, 2);
    selected := lua_toboolean(L, 3);
    lua_pop(L, lua_gettop(L));

    TLVSelectItemEvent(m)(Sender, item, selected);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_compare_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  item1, item2: TListItem;
  Data: integer;
  compare: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    item1 := lua_to_ce_user_data(L, 2);
    item2 := lua_to_ce_user_data(L, 3);
    Data := lua_tointeger(L, 4);
    lua_pop(L, lua_gettop(L));

    compare := 0;
    TLVCompareEvent(m)(Sender, item1, item2, Data, compare);

    lua_pushinteger(L, compare);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_advanced_custom_draw_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TCustomListView;
  rect: TRect;
  stage: TCustomDrawStage;
  defaultdraw: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    rect := lua_to_rect(L, 2);
    stage := TCustomDrawStage(lua_tointeger(L, 3));

    if parameters >= 4 then
      defaultdraw := lua_toboolean(L, 4)
    else
      defaultdraw := True;
    lua_pop(L, lua_gettop(L));

    TLVAdvancedCustomDrawEvent(m)(Sender, rect, stage, defaultdraw);
    lua_pushboolean(L, defaultdraw);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_advanced_custom_draw_item_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TCustomListView;
  item: TListItem;
  state: TCustomDrawState;
  stage: TCustomDrawStage;
  defaultdraw: boolean;
  i: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    item := lua_to_ce_user_data(L, 2);
    state := [];
    if lua_istable(L, 3) then
    begin
      for i := 0 to 8 do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, 3);
        if lua_toboolean(L, -1) then
          state := state + [TCustomDrawStateFlag(i)];
      end;
    end;

    stage := TCustomDrawStage(lua_tointeger(L, 4));

    if parameters >= 5 then
      defaultdraw := lua_toboolean(L, 5)
    else
      defaultdraw := True;
    lua_pop(L, lua_gettop(L));

    TLVCustomDrawItemEvent(m)(Sender, item, state, defaultdraw);
    lua_pushboolean(L, defaultdraw);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_advanced_custom_draw_sub_item_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TCustomListView;
  item: TListItem;
  subitem: integer;
  state: TCustomDrawState;
  stage: TCustomDrawStage;
  defaultdraw: boolean;
  i: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 5 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    item := lua_to_ce_user_data(L, 2);
    subitem := lua_tointeger(L, 3);
    state := [];
    if lua_istable(L, 4) then
    begin
      for i := 0 to 8 do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, 3);
        if lua_toboolean(L, -1) then
          state := state + [TCustomDrawStateFlag(i)];
      end;
    end;

    stage := TCustomDrawStage(lua_tointeger(L, 5));

    if parameters >= 6 then
      defaultdraw := lua_toboolean(L, 6)
    else
      defaultdraw := True;
    lua_pop(L, lua_gettop(L));

    TLVCustomDrawItemEvent(m)(Sender, item, state, defaultdraw);
    lua_pushboolean(L, defaultdraw);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_custom_draw_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TCustomListView;
  rect: TRect;
  defaultdraw: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    rect := lua_to_rect(L, 2);

    if parameters >= 3 then
      defaultdraw := lua_toboolean(L, 3)
    else
      defaultdraw := True;
    lua_pop(L, lua_gettop(L));

    TLVCustomDrawEvent(m)(Sender, rect, defaultdraw);
    lua_pushboolean(L, defaultdraw);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_custom_draw_item_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TCustomListView;
  item: TListItem;
  state: TCustomDrawState;
  defaultdraw: boolean;
  i: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    item := lua_to_ce_user_data(L, 2);
    state := [];
    if lua_istable(L, 3) then
    begin
      for i := 0 to 8 do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, 3);
        if lua_toboolean(L, -1) then
          state := state + [TCustomDrawStateFlag(i)];
      end;
    end;

    if parameters >= 4 then
      defaultdraw := lua_toboolean(L, 4)
    else
      defaultdraw := True;
    lua_pop(L, lua_gettop(L));

    TLVCustomDrawItemEvent(m)(Sender, item, state, defaultdraw);
    lua_pushboolean(L, defaultdraw);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_lv_custom_draw_sub_item_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TCustomListView;
  item: TListItem;
  subitem: integer;
  state: TCustomDrawState;
  defaultdraw: boolean;
  i: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    item := lua_to_ce_user_data(L, 2);
    subitem := lua_tointeger(L, 3);
    state := [];
    if lua_istable(L, 4) then
    begin
      for i := 0 to 8 do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, 3);
        if lua_toboolean(L, -1) then
          state := state + [TCustomDrawStateFlag(i)];
      end;
    end;

    if parameters >= 5 then
      defaultdraw := lua_toboolean(L, 5)
    else
      defaultdraw := True;
    lua_pop(L, lua_gettop(L));

    TLVCustomDrawItemEvent(m)(Sender, item, state, defaultdraw);
    lua_pushboolean(L, defaultdraw);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_can_resize_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  Sender: TObject;
  newsize: integer;
  accept: boolean;
begin
  Result := 0;

  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    newsize := lua_tointeger(L, 2);
    lua_pop(L, lua_gettop(L));

    accept := True;
    TCanResizeEvent(m)(Sender, newsize, accept);

    lua_pushinteger(L, newsize);
    lua_pushboolean(L, accept);
    Result := 2;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_memory_record_changed_value_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  oldvalue, newvalue: string;
  r: boolean;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    oldvalue := Lua_ToString(L, 2);
    newvalue := Lua_ToString(L, 3);
    lua_pop(L, lua_gettop(L));

    t_memory_record_changed_value_event(m)(Sender, oldvalue, newvalue);
    Result := 0;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_memory_record_activate_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  before, currentstate: boolean;
  r: boolean;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    before := lua_toboolean(L, 2);
    currentstate := lua_toboolean(L, 3);
    lua_pop(L, lua_gettop(L));

    r := t_memory_record_activate_event(m)(Sender, before, currentstate);
    lua_pushboolean(L, r);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_disassembler_extra_line_render(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  address: ptruint;
  above_instruction, selected: boolean;
  x, y: integer;
  r: TRasterimage;
begin
  Result := 0;
  if lua_gettop(L) = 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    address := lua_tointeger(L, 2);
    above_instruction := lua_toboolean(L, 3);
    selected := lua_toboolean(L, 4);
    x := -1000;
    y := -1000;
    lua_pop(L, lua_gettop(L));
    r := t_disassembler_extra_line_render(m)(Sender, address, above_instruction, selected, x, y);

    luaclass_new_class(L, r);
    if x = -1000 then
      lua_pushnil(L)
    else
      lua_pushinteger(L, x);

    if y = -1000 then
      lua_pushnil(L)
    else
      lua_pushinteger(L, y);

    Result := 3;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_disassembler_selection_change_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  a, a2: ptruint;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    a := lua_tointeger(L, 2);
    a2 := lua_tointeger(L, 3);
    lua_pop(L, lua_gettop(L));

    t_disassembler_selection_change_event(m)(Sender, a, a2);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_byte_select_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  a, a2: ptruint;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    a := lua_tointeger(L, 2);
    a2 := lua_tointeger(L, 3);
    lua_pop(L, lua_gettop(L));

    t_byte_select_event(m)(Sender, a, a2);
  end
  else
    lua_pop(L, lua_gettop(L));

end;

function lua_caller_address_change_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  a: ptruint;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    a := lua_tointeger(L, 2);
    lua_pop(L, lua_gettop(L));

    t_address_change_event(m)(Sender, a);
  end
  else
    lua_pop(L, lua_gettop(L));

end;

function lua_caller_drop_files_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  filenames: array of string;
  i: integer;
  f: string;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);

    setlength(filenames, 0);
    if lua_istable(L, 2) then
    begin
      i := 1;
      while True do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, 2);
        if lua_isnil(L, -1) then
          break;

        f := Lua_ToString(L, -1);
        lua_pop(L, 1);

        setlength(filenames, length(filenames) + 1);
        filenames[length(filenames) - 1] := f;

        Inc(i);
      end;
    end;
    lua_pop(L, lua_gettop(L));

    TDropFilesEvent(m)(Sender, filenames);
  end
  else
    lua_pop(L, lua_gettop(L));

end;

function lua_caller_d3d_click_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  renderobject: TObject;
  x, y: integer;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=3 then
  begin
    m.code:=lua_touserdata(L, lua_upvalueindex(1));
    m.data:=lua_touserdata(L, lua_upvalueindex(2));
    renderobject:=lua_to_ce_user_data(L, 1);
    x:=lua_tointeger(L, 2);
    y:=lua_tointeger(L, 3);
    lua_pop(L, lua_gettop(L));

    td3d_click_event(m)(renderobject,x,y);
  end
  else
    lua_pop(L, lua_gettop(L));
{$ENDIF}
end;

function lua_caller_d3d_key_down_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  VirtualKey: dword;
  c: string;
  x, y: integer;
  r: boolean;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=2 then
  begin
    m.code:=lua_touserdata(L, lua_upvalueindex(1));
    m.data:=lua_touserdata(L, lua_upvalueindex(2));
    virtualkey:=lua_tointeger(L, 1);
    c:=Lua_ToString(L,2);
    lua_pop(L, lua_gettop(L));

    if c<>'' then
    begin
      r:=td3d_key_down_event(m)(VirtualKey,@c[1]);
      lua_pushboolean(L, r);
      result:=1;
    end;
  end
  else
    lua_pop(L, lua_gettop(L));
{$ENDIF}
end;

function lua_caller_disassemble_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  address: ptruint;
  r, d: string;
  ldd: t_last_disassemble_data;
  b: boolean;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    address := lua_tointeger(L, 2);
    last_disassembler_data_from_table(L, 3, ldd);

    b := t_disassemble_event(m)(Sender, address, ldd, r, d);
    if b then
    begin
      lua_pushstring(L, r);
      lua_pushstring(L, d);
      last_disassembler_data_to_table(L, 3, ldd);
    end
    else
    begin
      lua_pushnil(L);
      lua_pushnil(L);
    end;

    Result := 2;

  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_screen_form_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
  form: TCustomForm;
  a: ptruint;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := screen;
    form := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(L));

    TScreenFormEvent(m)(Sender, form);
  end
  else
    lua_pop(L, lua_gettop(L));

end;

function lua_caller_breakpoint_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  Sender: TObject;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));

    lua_pop(L, lua_gettop(L));

    t_breakpoint_event(m)(nil, nil);
  end
  else
    lua_pop(L, lua_gettop(L));

end;

function lua_caller_mem_rec_change_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  al: TObject;
  mr: t_memory_record;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    al := lua_to_ce_user_data(L, 1);
    mr := lua_to_ce_user_data(L, 2);
    lua_pop(L, lua_gettop(L));

    lua_pushboolean(L, t_mem_rec_change_event(m)(al, mr));
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_get_display_value_event(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  mr: TObject;
  Value: string;
  r: boolean;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    mr := lua_to_ce_user_data(L, 1);
    Value := Lua_ToString(L, 2);
    lua_pop(L, lua_gettop(L));

    lua_pushboolean(L, t_get_display_value_event(m)(mr, Value));
    lua_pushstring(L, Value);
    Result := 2;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_mem_scan_gui_update_routine(L: PLua_state): integer; cdecl;
var
  m: TMethod;
  ms: TObject;
  total_addresses_to_scan, currently_scanned, results_found: qword;
begin
  Result := 0;
  if lua_gettop(L) = 5 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    ms := lua_to_ce_user_data(L, 1);
    total_addresses_to_scan := lua_tointeger(L, 2);
    currently_scanned := lua_tointeger(L, 3);
    results_found := lua_tointeger(L, 4);

    t_mem_scan_gui_update_routine(m)(ms, total_addresses_to_scan, currently_scanned,
      results_found);
    Result := 0;
  end;
end;

function lua_caller_process_opened_event(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  m: TMethod;
  processid: dword;
  handle: thandle;
  Caption: string;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    processid := lua_tointeger(L, 1);
    handle := lua_tointeger(L, 2);
    Caption := Lua_ToString(L, 3);
    lua_pop(L, lua_gettop(L));

    t_process_opened_event(m)(processid, handle, Caption);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_hex_view_text_render_event(L: PLua_state): integer; cdecl;
var
  Sender: TObject;
  address: ptruint;
  Text: string;
  m: TMethod;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    address := lua_tointeger(L, 2);
    Text := Lua_ToString(L, 3);

    t_hex_view_text_render_event(m)(Sender, address, Text);

    lua_pushstring(L, Text);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_draw_item_event(L: PLua_state): integer; cdecl;
var
  Control: TWinControl;
  index: ptruint;
  rect: trect;
  state: TOwnerDrawState;
  m: TMethod;
  ti: PTypeInfo;

  drawstatestring: string;
begin
  Result := 0;
  if lua_gettop(L) = 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    control := lua_to_ce_user_data(L, 1);
    index := lua_tointeger(L, 2);
    rect := lua_to_rect(L, 3);

    ti := typeinfo(TOwnerDrawState);

    drawstatestring := Lua_ToString(L, 4);
    state := TOwnerDrawState(StringToSet(ti, drawstatestring));

    TDrawItemEvent(m)(Control, index, rect, state);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_menu_draw_item_event(L: PLua_state): integer; cdecl;
var
  Sender: TObject;
  canvas: TCanvas;
  rect: trect;
  state: TOwnerDrawState;
  m: TMethod;
  ti: PTypeInfo;
begin
  Result := 0;
  if lua_gettop(L) = 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    canvas := lua_to_ce_user_data(L, 2);
    rect := lua_to_rect(L, 3);

    ti := typeinfo(TOwnerDrawState);
    state := TOwnerDrawState(StringToSet(ti, Lua_ToString(L, 4)));

    TMenuDrawItemEvent(m)(Sender, canvas, rect, state);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_db_custom_draw_event(L: PLua_state): integer; cdecl;
var
  Sender: t_diagram_block;
  rect: trect;
  before: boolean;
  m: TMethod;
  r: boolean;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    rect := lua_to_rect(L, 2);
    before := lua_toboolean(L, 3);
    r := before;
    tdb_custom_draw_event(m)(Sender, rect, before, r);

    lua_pushboolean(L, r);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_context_popup_event(L: PLua_state): integer; cdecl;
var
  Sender: t_diagram_block;
  mousepos: tpoint;
  m: TMethod;
  handled: boolean;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    mousepos := lua_to_point(L, 2);
    handled := True;
    TContextPopupEvent(m)(Sender, mousepos, handled);
    lua_pushboolean(L, handled);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_tab_get_image_event(L: PLua_state): integer; cdecl;
var
  Sender: TObject;
  tabindex: integer;
  m: TMethod;
  ImageIndex: integer;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    TabIndex := lua_tointeger(L, 2);
    ImageIndex := -1;
    TTabGetImageEvent(m)(Sender, TabIndex, ImageIndex);
    lua_pushinteger(L, ImageIndex);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_measure_item_event(L: PLua_state): integer; cdecl;
var
  control: TWinControl;
  index: integer;
  Height: integer;

  m: TMethod;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    control := lua_to_ce_user_data(L, 1);
    index := lua_tointeger(L, 2);
    Height := lua_tointeger(L, 3);
    TMeasureItemEvent(m)(control, index, Height);
    lua_pushinteger(L, Height);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_disassembler_view_override_callback(L: PLua_state): integer; cdecl;
var
  address: ptruint;
  addressstring: string;
  bytestring: string;
  opcode_string: string;
  parameterstring: string;
  special_string: string;

  m: TMethod;
begin
  Result := 0;
  if lua_gettop(L) = 6 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    address := lua_tointeger(L, 1);
    addressstring := Lua_ToString(L, 2);
    bytestring := Lua_ToString(L, 3);
    opcode_string := Lua_ToString(L, 4);
    parameterstring := Lua_ToString(L, 5);
    special_string := Lua_ToString(L, 6);
    lua_pop(L, 6);
    t_disassembler_view_override_callback(m)(address, addressstring, bytestring,
      opcode_string, parameterstring, special_string);
    lua_pushstring(L, addressstring);
    lua_pushstring(L, bytestring);
    lua_pushstring(L, opcode_string);
    lua_pushstring(L, parameterstring);
    lua_pushstring(L, special_string);
    Result := 5;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_caller_help_event(L: PLua_state): integer; cdecl;
var
  command: word;
  Data: ptrint;
  CallHelp: boolean;

  m: TMethod;
  r: boolean;
begin
  Result := 0;
  if lua_gettop(L) = 3 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    command := lua_tointeger(L, 1);
    Data := lua_tointeger(L, 2);
    CallHelp := lua_toboolean(L, 3);

    r := THelpEvent(m)(command, Data, callhelp);
    lua_pushboolean(L, r);
    lua_pushboolean(L, callhelp);
    Result := 2;
  end;
end;

function lua_caller_vst_get_text_event(L: PLua_state): integer; cdecl;
var
  Sender: TBaseVirtualTree;
  columnindex: integer;
  node: PVirtualNode;
  Text: string;
  texttype: TVSTTextType;
  m: TMethod;
begin
  Result := 0;
  if lua_gettop(L) = 5 then
  begin

    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    columnindex := lua_tointeger(L, 3);
    node := lua_toPointer(L, 4);
    texttype := TVSTTextType(lua_tointeger(L, 5));

    TVSTGetTextEvent(m)(Sender, node, columnindex, texttype, Text);
    lua_pushstring(L, Text);
    Result := 1;
  end;
end;

function lua_caller_vt_free_node_event(L: PLua_state): integer; cdecl;
var
  Sender: TBaseVirtualTree;
  node: PVirtualNode;
  m: TMethod;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    node := lua_topointer(L, 2);
    TVTFreeNodeEvent(m)(Sender, node);
  end;
end;

function lua_caller_vt_init_node_event(L: PLua_state): integer; cdecl;
var
  Sender: TBaseVirtualTree;
  parentnode: PVirtualNode;
  node: PVirtualNode;
  InitialStates: TVirtualNodeInitStates;
  m: TMethod;
begin
  Result := 0;
  if lua_gettop(L) = 4 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    parentnode := lua_topointer(L, 2);
    node := lua_topointer(L, 3);
    StringToSet(ptypeinfo(typeinfo(TVirtualNodeInitStates)), Lua_ToString(L, 4), @InitialStates);

    TVTInitNodeEvent(m)(Sender, parentnode, node, InitialStates);

    lua_pushstring(L, SetToString(ptypeinfo(typeinfo(TVirtualNodeInitStates)),
      pointer(@InitialStates)));
    Result := 1;
  end;
end;

function lua_caller_vt_changing_event(L: PLua_state): integer; cdecl;
var
  Sender: TBaseVirtualTree;
  node: PVirtualNode;
  allow: boolean;
  m: TMethod;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    node := lua_topointer(L, 2);

    allow := False;
    TVTChangingEvent(m)(Sender, node, allow);

    lua_pushboolean(L, allow);

    Result := 1;
  end;
end;

function lua_caller_vt_paint_text(L: PLua_state): integer; cdecl;
var
  Sender: TBaseVirtualTree;
  canvas: TCanvas;
  node: PVirtualNode;
  column: TColumnIndex;
  TextType: TVSTTextType;
  m: tmethod;
begin
  Result := 0;
  if lua_gettop(L) >= 5 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    canvas := lua_to_ce_user_data(L, 2);
    node := lua_topointer(L, 3);
    column := lua_tointeger(L, 4);
    texttype := TVSTTextType(lua_tointeger(L, 5));

    TVTPaintText(m)(Sender, canvas, node, column, texttype);
  end;
end;

function lua_caller_vt_draw_text_event(L: PLua_state): integer; cdecl;
var
  Sender: TBaseVirtualTree;
  canvas: TCanvas;
  node: PVirtualNode;
  Column: TColumnIndex;
  CellText: string;
  CellRect: Trect;
  defaultdraw: boolean = True;

  m: tmethod;
begin
  Result := 0;
  if lua_gettop(L) >= 6 then
  begin
    m.code := lua_touserdata(L, lua_upvalueindex(1));
    m.Data := lua_touserdata(L, lua_upvalueindex(2));
    Sender := lua_to_ce_user_data(L, 1);
    canvas := lua_to_ce_user_data(L, 2);
    node := lua_topointer(L, 3);
    column := lua_tointeger(L, 4);
    celltext := Lua_ToString(L, 5);
    cellrect := lua_to_rect(L, 6);

    TVTDrawTextEvent(m)(Sender, canvas, node, column, celltext, cellrect, defaultdraw);

    lua_pushboolean(L, defaultdraw);
    Result := 1;
  end;
end;

procedure register_lua_call(typename: string; getmethodprop: lua_CFunction;
  setmethodprop: pointer; luafunctionheader: string);
var
  t: t_lua_call_data;
begin
  t := t_lua_call_data.Create;
  t.getmethodprop := getmethodprop;
  t.setmethodprop := setmethodprop;
  t.luafunctionheader := luafunctionheader;
  lua_call_hash_list.Add(typename, t);
end;

initialization
  lua_call_hash_list := TStringHashList.Create(True);

  register_lua_call('TNotifyEvent', lua_caller_notify_event,
    pointer(@t_lua_caller.notify_event), 'function %s(sender)'#13#10#13#10'end'#13#10);
  register_lua_call('TSelectionChangeEvent', lua_caller_selection_change_event,
    pointer(@t_lua_caller.selection_change_event), 'function %s(sender, user)'#13#10#13#10'end'#13#10);
  register_lua_call('TCloseEvent', lua_caller_close_event,
    pointer(@t_lua_caller.close_event), 'function %s(sender)'#13#10#13#10'return caHide --Possible options: caHide, caFree, caMinimize, caNone'#13#10'end'#13#10);
  register_lua_call('TCloseQueryEvent', lua_caller_close_query_event,
    pointer(@t_lua_caller.close_query_event), 'function %s(sender)'#13#10#13#10'return true --return false if you wish to block closing this form'#13#10'end'#13#10);
  register_lua_call('TMouseEvent', lua_caller_mouse_event,
    pointer(@t_lua_caller.MouseEvent), 'function %s(sender, button, x, y)'#13#10#13#10'end'#13#10);
  register_lua_call('TMouseMoveEvent', lua_caller_mouse_move_event,
    pointer(@t_lua_caller.mouse_move_event), 'function %s(sender, x, y)'#13#10#13#10'end'#13#10);
  register_lua_call('TMouseWheelUpDownEvent', lua_caller_mouse_wheel_up_down_event,
    pointer(@t_lua_caller.mouse_wheel_up_down_event), 'function %s(sender, x, y)'#13#10#13#10'end'#13#10);
  register_lua_call('TKeyPressEvent', lua_caller_key_press_event,
    pointer(@t_lua_caller.KeyPressEvent), 'function %s(sender, key)'#13#10#13#10'  return key'#13#10'end'#13#10);
  register_lua_call('TKeyEvent', lua_caller_key_event,
    pointer(@t_lua_caller.KeyEvent), 'function %s(sender, key)'#13#10#13#10'  return key'#13#10'end'#13#10);
  register_lua_call('TTVExpandingEvent', lua_caller_tree_view_expand_or_close_event,
    pointer(@t_lua_caller.tree_view_expand_or_close_event),
    'function %s(sender, node)'#13#10'  local allow=true'#13#10#13#10'  return allow'#13#10'end'#13#10);
  register_lua_call('TTVCollapsingEvent', lua_caller_tree_view_expand_or_close_event,
    pointer(@t_lua_caller.tree_view_expand_or_close_event),
    'function %s(sender, node)'#13#10'  local allow=true'#13#10#13#10'  return allow'#13#10'end'#13#10);
  register_lua_call('TLVCheckedItemEvent', lua_caller_lv_checked_item_event,
    pointer(@t_lua_caller.lv_checked_item_event), 'function %s(sender, listitem)'#13#10#13#10'end'#13#10);
  register_lua_call('TLVDeletedEvent', lua_caller_lv_checked_item_event,
    pointer(@t_lua_caller.lv_checked_item_event), 'function %s(sender, listitem)'#13#10#13#10'end'#13#10);
  register_lua_call('TLVColumnClickEvent', lua_caller_lv_column_click_event,
    pointer(@t_lua_caller.lv_column_click_event), 'function %s(sender, listcolumn)'#13#10#13#10'end'#13#10);
  register_lua_call('TLVCompareEvent', lua_caller_lv_compare_event,
    pointer(@t_lua_caller.lv_compare_event), 'function %s(sender, listitem1, listitem2, data)'#13#10#13#10'  return 0 --0=equal -1=smaller 1=bigger'#13#10'end'#13#10);
  register_lua_call('TCanResizeEvent', lua_caller_can_resize_event,
    pointer(@t_lua_caller.can_resize_event), 'function %s(sender, newsize)'#13#10#13#10' local accept=true'#13#10'return newsize, accept'#13#10'end'#13#10);
  register_lua_call('TLVSelectItemEvent', lua_caller_lv_select_item_event,
    pointer(@t_lua_caller.lv_select_item_event), 'function %s(sender, listitem, selected)'#13#10#13#10'end'#13#10);

  register_lua_call('TLVCustomDrawEvent', lua_caller_lv_custom_draw_event,
    pointer(@t_lua_caller.lv_custom_draw_event), 'function %s(Sender, Rect)'#13#10#13#10'  return true --return true for DefaultDraw'#13#10'end'#13#10);

  register_lua_call('TLVCustomDrawItemEvent', lua_caller_lv_custom_draw_item_event,
    pointer(@t_lua_caller.lv_custom_draw_item_event),
    'function %s(Sender, Item, State)'#13#10#13#10'  return true --return true for DefaultDraw'#13#10'end'#13#10);

  register_lua_call('TLVCustomDrawSubItemEvent', lua_caller_lv_custom_draw_sub_item_event,
    pointer(@t_lua_caller.lv_custom_draw_sub_item_event),
    'function %s(Sender, Item, SubItem, State)'#13#10#13#10'  return true --return true for DefaultDraw'#13#10'end'#13#10);

  register_lua_call('TLVAdvancedCustomDrawEvent', lua_caller_lv_advanced_custom_draw_event,
    pointer(@t_lua_caller.lv_advanced_custom_draw_event),
    'function %s(Sender, Rect, Stage)'#13#10#13#10'  return true --returen true for DefaultDraw'#13#10'end'#13#10);
  register_lua_call('TLVAdvancedCustomDrawItemEvent',
    lua_caller_lv_advanced_custom_draw_item_event,
    pointer(@t_lua_caller.lv_advanced_custom_draw_item_event),
    'function %s(Sender, Item, State, Stage)'#13#10#13#10'  return true --returen true for DefaultDraw'#13#10'end'#13#10);
  register_lua_call('TLVAdvancedCustomDrawSubItemEvent',
    lua_caller_lv_advanced_custom_draw_sub_item_event,
    pointer(@t_lua_caller.lv_advanced_custom_draw_sub_item_event),
    'function %s(Sender, Item, SubItemIndex, State, Stage)'#13#10#13#10'  return true --returen true for DefaultDraw'#13#10'end'#13#10);

  register_lua_call('TMemoryRecordActivateEvent', lua_caller_memory_record_activate_event,
    pointer(@t_lua_caller.memory_record_activate_event),
    'function %s(sender, before, current)'#13#10#13#10'end'#13#10);
  register_lua_call('TMemoryRecordChangedValueEvent', lua_caller_memory_record_changed_value_event,
    pointer(@t_lua_caller.memory_record_changed_value_event),
    'function %s(sender, oldvalue, newvalue)'#13#10#13#10'end'#13#10);

  register_lua_call('TDisassemblerSelectionChangeEvent',
    lua_caller_disassembler_selection_change_event,
    pointer(@t_lua_caller.disassembler_selection_change_event),
    'function %s(sender, address, address2)'#13#10#13#10'end'#13#10);
  register_lua_call('TDisassemblerExtraLineRender', lua_caller_disassembler_extra_line_render,
    pointer(@t_lua_caller.disassembler_extra_line_render),
    'function %s(sender, Address, AboveInstruction, Selected)'#13#10#13#10'return nil,0,0'#13#10#13#10'end'#13#10);
  register_lua_call('TByteSelectEvent', lua_caller_byte_select_event,
    pointer(@t_lua_caller.byte_select_event), 'function %s(sender, address, address2)'#13#10#13#10'end'#13#10);
  register_lua_call('TAddressChangeEvent', lua_caller_address_change_event,
    pointer(@t_lua_caller.address_change_event), 'function %s(sender, address)'#13#10#13#10'end'#13#10);

  register_lua_call('TD3DClickEvent', lua_caller_d3d_click_event,
    pointer(@t_lua_caller.d3d_click_event), 'function %s(renderobject, x, y)'#13#10#13#10'end'#13#10);
  register_lua_call('TD3DKeyDownEvent', lua_caller_d3d_key_down_event,
    pointer(@t_lua_caller.d3d_key_down_event), 'function %s(virtualkeycode, char)'#13#10#13#10'  return false'#13#10'end'#13#10);

  register_lua_call('TDisassembleEvent', lua_caller_disassemble_event,
    pointer(@t_lua_caller.disassemble_event), 'function %s(sender, address, ldd)'#13#10#13#10'  return disassembledstring, description'#13#10'end'#13#10);
  register_lua_call('TDropFilesEvent', lua_caller_drop_files_event,
    pointer(@t_lua_caller.drop_files_event), 'function %s(sender, filename)'#13#10#13#10'end'#13#10);

  register_lua_call('TMemRecChangeEvent', lua_caller_mem_rec_change_event,
    pointer(@t_lua_caller.mem_rec_change_event), 'function %s(al, memrec)'#13#10#13#10'  return false'#13#10'end'#13#10);
  register_lua_call('TGetDisplayValueEvent', lua_caller_get_display_value_event,
    pointer(@t_lua_caller.get_display_value_event), 'function %s(memrec, value)'#13#10#13#10'  return false,value'#13#10'end'#13#10);
  register_lua_call('TMemScanGuiUpdateRoutine', lua_caller_mem_scan_gui_update_routine,
    pointer(@t_lua_caller.mem_scan_gui_update_routine),
    'function %s(Sender, TotalAddressesToScan, CurrentlyScanned, ResultsFound)'#13#10#13#10'end'#13#10);
  register_lua_call('TProcessOpenedEvent', lua_caller_process_opened_event,
    pointer(@t_lua_caller.process_opened_event), 'function %s(processid, handle, caption)'#13#10#13#10'end'#13#10);
  register_lua_call('THexViewTextRenderEvent', lua_caller_hex_view_text_render_event,
    pointer(@t_lua_caller.hex_view_text_render_event),
    'function %s(sender, address, text)'#13#10#13#10'  return text'#13#10'end'#13#10);

  register_lua_call('TDrawItemEvent', lua_caller_draw_item_event,
    pointer(@t_lua_caller.draw_item_event), 'function %s(sender, index, rect, state)'#13#10#13#10'end'#13#10);
  register_lua_call('TMenuDrawItemEvent', lua_caller_menu_draw_item_event,
    pointer(@t_lua_caller.menu_draw_item_event),
    'function %s(sender, canvas, rect, state)'#13#10#13#10'end'#13#10);

  register_lua_call('TDBCustomDrawEvent', lua_caller_db_custom_draw_event,
    pointer(@t_lua_caller.db_custom_draw_event), 'function %s(sender, rect, beforedraw)'#13#10#13#10'  return text'#13#10'end'#13#10);
  register_lua_call('TContextPopupEvent', lua_caller_context_popup_event,
    pointer(@t_lua_caller.context_popup_event), 'function %s(sender, mousepos)'#13#10'  local handled=true'#13#10'  return handled'#13#10'end'#13#10);
  register_lua_call('TTabGetImageEvent', lua_caller_tab_get_image_event,
    pointer(@t_lua_caller.tab_get_image_event), 'function %s(sender, tabindex)'#13#10'  local imageindex=-1'#13#10'  return imageindex'#13#10'end'#13#10);
  register_lua_call('TMeasureItemEvent', lua_caller_measure_item_event,
    pointer(@t_lua_caller.measure_item_event), 'function %s(sender, index, height)'#13#10'  return height'#13#10'end'#13#10);

  register_lua_call('TDisassemblerViewOverrideCallback',
    lua_caller_disassembler_view_override_callback,
    pointer(@t_lua_caller.disassembler_view_override_callback),
    'function %s(address, addressstring, bytestring, opcodestring, parameterstring, specialstring)'#13#10'  return addressstring, bytestring, opcodestring, parameterstring, specialstring'#13#10'end'#13#10);

  register_lua_call('THelpEvent', lua_caller_help_event,
    pointer(@t_lua_caller.help_event),
    'function %s(command, data ,callhelp)'#13#10#13#10'  return result, callhelp'#13#10'end'#13#10);

  register_lua_call('TVSTGetTextEvent', lua_caller_vst_get_text_event,
    pointer(@t_lua_caller.vst_get_text_event),
    'function %s(sender, nodeindex, columnindex, node, texttype)   '#13#10#13#10'  return ''text'''#13#10'end'#13#10);
  register_lua_call('TVTFreeNodeEvent', lua_caller_vt_free_node_event,
    pointer(@t_lua_caller.vt_free_node_event), 'function %s(sender, node)'#13#10#13#10'end'#13#10);
  register_lua_call('TVTInitNodeEvent', lua_caller_vt_init_node_event,
    pointer(@t_lua_caller.vt_init_node_event),
    'function %s(sender, parentnode, node, initialStates)'#13#10#13#10'  return initialStates'#13#10'end'#13#10);
  register_lua_call('TVTChangingEvent', lua_caller_vt_changing_event,
    pointer(@t_lua_caller.vt_changing_event),
    'function %s(sender, node)'#13#10'  return allowed'#13#10'end'#13#10);
  register_lua_call('TVTPaintText', lua_caller_vt_paint_text,
    pointer(@t_lua_caller.vt_paint_text),
    'function %s(sender, canvas, node, column, texttype)'#13#10#13#10'end'#13#10);
  register_lua_call('TVTDrawTextEvent', lua_caller_vt_draw_text_event,
    pointer(@t_lua_caller.vt_draw_text_event),
    'function %s(sender, canvas, node, column, celltext, cellrect)'#13#10#13#10'  local DefaultDraw=true'#13#10'  return DefaultDraw'#13#10'end'#13#10);

end.
