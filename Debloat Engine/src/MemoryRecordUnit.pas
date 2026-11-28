unit MemoryRecordUnit;

{$mode DELPHI}

interface

{$ifdef windows}
uses
  jwawindows, Windows, forms, graphics, Classes, SysUtils, controls, stdctrls, comctrls,
  symbolhandler, SymbolListHandler, cefuncproc,newkernelhandler, hotkeyhandler,
  dom, XMLRead,XMLWrite, customtypehandler, fileutil, LCLProc, commonTypeDefs,
  pointerparser, LazUTF8, LuaClass, math, betterControls, memrecDataStructures;
{$endif}

{$ifdef darwin}
uses
  macport, forms, graphics, Classes, SysUtils, controls, stdctrls, comctrls,
  symbolhandler, SymbolListHandler, cefuncproc,newkernelhandler, hotkeyhandler,
  dom, XMLRead,XMLWrite, CustomTypeHandler, fileutil, LCLProc, commonTypeDefs,
  pointerparser, LazUTF8, LuaClass, math,memrecDataStructures;
{$endif}

{$ifdef jni}

uses
  unixporthelper, Classes, sysutils, symbolhandler, NewKernelHandler, DOM,
  XMLRead, XMLWrite, CustomTypeHandler, FileUtil, commonTypeDefs, math, pointerparser;
{$endif}

resourcestring
  rs_mr_nibble_support_is_only_for_hexadecimal_display =
    'Nibble support is only for hexadecimal display';
  rs_pqqqqqqqq = 'P->????????';
  rsP = 'P->';
  rsError = 'error';
  rs_toggle_activation = 'Toggle Activation';
  rs_toggle_activation_allow_increase = 'Toggle Activation Allow Increase';
  rs_toggle_activation_allow_decrease = 'Toggle Activation Allow Decrease';
  rs_activate = 'Activate';
  rs_deactivate = 'Deactivate';
  rs_set_value = 'Set Value';
  rs_increase_value = 'Increase Value';
  rs_decrease_value = 'Decrease Value';
  rs_adjust_m_rwith_relative_address =
    'Do you wish to adjust memory records with relative addresses as well?';

type
  t_memrec_hotkey_action = (mrh_toggle_activation = 0, mrh_toggle_activation_allow_increase = 1,
    mrh_toggle_activation_allow_decrease = 2, mrh_activate = 3, mrh_deactivate = 4,
    mrh_set_value = 5, mrh_increase_value = 6, mrh_decrease_value = 7);
  t_freeze_type = (ft_frozen, ft_allow_increase, ft_allow_decrease);

  t_memrec_option = (mo_hide_children, mo_activate_children_as_well,
    mo_deactivate_children_as_well, mo_recursive_set_value, mo_allow_manual_collapse_and_expand,
    mo_manual_expand_collapse, mo_always_hide_children);
  t_memrec_options = set of t_memrec_option;

  t_memory_record_hotkey = class;
  t_memory_record = class;
  t_memory_record_processing_thread = class;

  t_memrec_offset = class
  private
    fowner: t_memory_record;
    foffset: integer;
    special: boolean;
    Text: string;
    luaref: integer;

    finvalid: boolean;
    funparsed: boolean;

    hasValue: boolean;

    f_only_update_after_interval: boolean;
    f_only_update_with_reinterpret: boolean;
    f_update_interval: dword;

    last_offset_base: ptruint;

    last_update_interval: qword;
    forced: boolean;

    function get_offset_no_base: integer;
    procedure cleanupluaref;
  public
    procedure forceUpdate;
    function getOffset(current_base: ptruint): integer;
    procedure setOffset(o: integer);
    procedure set_offset_text(s: string);
    constructor Create(owner: t_memory_record);
    destructor Destroy; override;
  published
    property offset: integer read get_offset_no_base write setOffset;
    property offset_text: string read Text write set_offset_text;
    property unparsed: boolean read funparsed;
    property invalid: boolean read fInvalid;

    property only_update_with_reinterpret: boolean
      read f_only_update_with_reinterpret write f_only_update_with_reinterpret;
    property only_update_after_interval: boolean
      read f_only_update_after_interval write f_only_update_after_interval;
    property UpdateInterval: DWORD read f_update_interval write f_update_interval;
  end;

  t_memrec_offset_list = array of t_memrec_offset;

  t_memory_record_activate_event = function(Sender: TObject;
    before, currentstate: boolean): boolean of object;
  t_get_display_value_event = function(Sender: TObject; var Value: string): boolean of object;

  t_memory_record_changed_value_event = procedure(Sender: TObject; oldvalue: string;
    newvalue: string) of object;

  t_memory_record = class
  private
    fID: integer;
    frozen_value: string;
    CurrentValue: string;
    undo_value: string;
    last_seen_value: string;

    unreadable_pointer: boolean;
    BaseAddress: ptrUint;
    real_address: ptrUint;
    f_is_offset: boolean;

    f_show_as_signed_override: boolean;
    f_show_as_signed: boolean;

    fActive: boolean;
    f_allow_decrease: boolean;
    f_allow_increase: boolean;
    fOwner: TObject;

    f_show_as_hex: boolean;
    editcount: integer;

    fDescription: string;
    fOptions: t_memrec_options;

    f_custom_type: t_custom_type;
    f_custom_type_name: string;
    fColor: TColor;
    fVisible: boolean;

    fVarType: t_variable_type;

    couldnotinterpretaddress: boolean;

    hknameindex: integer;

    Hotkeylist: TList;
    fis_group_header: boolean;
    fis_address_group_header: boolean;
    f_is_readable_address: boolean;

    f_drop_down_list: TStringList;
    f_drop_down_read_only: boolean;
    f_drop_down_description_only: boolean;
    f_display_as_drop_down_list_item: boolean;

    f_drop_down_linked: boolean;
    f_drop_down_linked_memrec: string;

    linked_drop_down_memrec: t_memory_record;
    memrecs_linked_to_me: array of t_memory_record;

    f_dont_save: boolean;

    fAsync: boolean;
    processing_thread: t_memory_record_processing_thread;
    processing_time_start: qword;
    wantedstate: boolean;

    luaref: integer;

    fonactivate, fondeactivate: t_memory_record_activate_event;
    fOnDestroy: TNotifyEvent;
    f_on_get_display_value: t_get_display_value_event;

    f_on_value_changed, f_on_value_changed_by_user: t_memory_record_changed_value_event;

    fpointeroffsets: array of t_memrec_offset;

    function get_pointer_offset(index: integer): t_memrec_offset;

    function getByteSize: integer;
    function BinaryToString(b: pbytearray; bufsize: integer): string;
    function get_address_string: string;

    procedure setActive(state: boolean);
    procedure set_allow_decrease(state: boolean);
    procedure set_allow_increase(state: boolean);
    procedure setVisible(state: boolean);
    procedure set_show_as_hex(state: boolean);
    procedure setOptions(newOptions: t_memrec_options);
    procedure set_custom_type_name(Name: string);
    procedure setColor(c: TColor);
    procedure set_var_type(v: t_variable_type);
    function getHotkeyCount: integer;
    function getHotkey(index: integer): t_memory_record_hotkey;
    function get_show_as_signed: boolean;
    procedure set_show_as_signed(state: boolean);
    procedure set_address_group_header(state: boolean);

    function getChildCount: integer;
    function getChild(index: integer): t_memory_record;

    procedure setID(i: integer);
    function getIndex: integer;
    function getParent: t_memory_record;

    function getDropDownCount: integer;
    function get_drop_down_value(index: integer): string;
    function get_drop_down_description(index: integer): string;

    function get_drop_down_read_only: boolean;
    function get_drop_down_description_only: boolean;
    function get_display_as_drop_down_list_item: boolean;

    function has_mouse_over: boolean;
    procedure set_drop_down_linked_memrec(s: string);

    function GetCollapsed: boolean;
    procedure SetCollapsed(state: boolean);

    procedure processing_done;
    procedure setDescription(d: string);
  public

    interpretableaddress: string;

    Extra: t_mem_rec_extra_data;
    auto_assembler_data: t_mem_rec_auto_assembler_data;

    {$ifndef jni}
    treenode: TTreenode;
    auto_assemble_window: TCustomForm;
    {$endif}

    isSelected: boolean;

    f_script_hot_key: t_memory_record_hotkey;

    function getuniquehotkeyid: integer;

    function has_selected_parent: boolean;
    function hasParent: boolean;

    procedure append_to_entry(memrec: t_memory_record);

    function is_being_edited: boolean;
    procedure beginEdit;
    procedure endEdit;

    procedure set_offset_count(c: integer);
    function get_offset_count: integer;
    function is_pointer: boolean;
    function is_offset: boolean;
    procedure apply_freeze;

    function get_display_value: string;
    function GetValue: string;

    procedure SetValue(v: string); overload;
    procedure SetValue(v: string; is_freezer: boolean); overload;
    procedure undo_set_value;
    function canUndo: boolean;
    procedure increase_value(Value: string);
    procedure decrease_value(Value: string);
    function get_real_address: PtrUInt;
    function get_base_address: ptrUint;
    procedure refresh_custom_type;
    function reinterpret_address(forceremovalofoldaddress: boolean = False): boolean;

    function parse_address_string(s: string; out address: ptruint): boolean;

    property bytesize: integer read getByteSize;

    function has_hotkeys: boolean;

    function add_hotkey(keys: t_key_combo; action: t_memrec_hotkey_action;
      Value, description: string; only_while_down: boolean = False): t_memory_record_hotkey;
    function remove_hotkey(hk: t_memory_record_hotkey): boolean;

    procedure do_hotkey(hk: t_memory_record_hotkey);
    procedure do_hotkey_disable(hk: t_memory_record_hotkey);

    procedure disablewithoutexecute;
    procedure refresh;

    procedure getXMLNode(node: TDOMNode; selected_only: boolean);
    procedure set_xm_lnode(cheat_entry: TDOMNode);

    function get_current_drop_down_index: integer;

    procedure set_visible_children_state;

    procedure cleanup_pointer_offsets;
    function get_lua_ref: integer;
    function is_processing: boolean;
    function get_processing_time: qword;

    function getlinked_drop_down_memrec: t_memory_record;
    function getlinked_drop_down_memrec_loop_detected: boolean;

    procedure replace_description(replace_find, replace_with: string; childrenaswell: boolean);
    procedure adjust_addressby(offset, pointerlastoffset: int64;
      childrenaswell: boolean; relativeaswell: boolean = False);

    constructor Create(AOwner: TObject);
    destructor Destroy; override;

    property hotkey_count: integer read getHotkeyCount;
    property Hotkey[index: integer]: t_memory_record_hotkey read getHotkey;

    property Visible: boolean read fVisible write setVisible;

    property Child[index: integer]: t_memory_record read getChild; default;
    property offsets[index: integer]: t_memrec_offset read get_pointer_offset;
  published
    property is_group_header: boolean read fis_group_header write fis_group_header;
    property is_address_group_header: boolean read fis_address_group_header
      write set_address_group_header;
    property is_readable_address: boolean read f_is_readable_address;
    property IsReadable: boolean read f_is_readable_address;
    property ID: integer read fID write setID;
    property Index: integer read getIndex;
    property Collapsed: boolean read GetCollapsed write SetCollapsed;
    property Color: TColor read fColor write setColor;
    property Count: integer read getChildCount;
    property AddressString: string read get_address_string;
    property Active: boolean read fActive write setActive;
    property VarType: t_variable_type read fVarType write set_var_type;
    property custom_type_name: string read f_custom_type_name write set_custom_type_name;
    property CustomType: t_custom_type read f_custom_type;
    property Value: string read GetValue write SetValue;
    property DisplayValue: string read get_display_value;
    property dont_save: boolean read f_dont_save write f_dont_save;
    property allow_decrease: boolean read f_allow_decrease write set_allow_decrease;
    property allow_increase: boolean read f_allow_increase write set_allow_increase;
    property show_as_hex: boolean read f_show_as_hex write set_show_as_hex;
    property show_as_signed: boolean read get_show_as_signed write set_show_as_signed;
    property Options: t_memrec_options read fOptions write setOptions;

    property drop_down_linked: boolean read f_drop_down_linked write f_drop_down_linked;
    property drop_down_linked_memrec: string read f_drop_down_linked_memrec
      write set_drop_down_linked_memrec;
    property drop_down_list: TStringList read f_drop_down_list;
    property drop_down_read_only: boolean read get_drop_down_read_only write f_drop_down_read_only;
    property drop_down_description_only: boolean
      read get_drop_down_description_only write f_drop_down_description_only;
    property display_as_drop_down_list_item: boolean
      read get_display_as_drop_down_list_item write f_display_as_drop_down_list_item;
    property DropDownCount: integer read getDropDownCount;
    property drop_down_value[index: integer]: string read get_drop_down_value;
    property drop_down_description[index: integer]: string read get_drop_down_description;
    property Parent: t_memory_record read getParent write append_to_entry;
    property OnActivate: t_memory_record_activate_event read fOnActivate write fOnActivate;
    property OnDeactivate: t_memory_record_activate_event read fOnDeActivate write fOndeactivate;
    property OnDestroy: TNotifyEvent read fOnDestroy write fOnDestroy;
    property on_get_display_value: t_get_display_value_event
      read f_on_get_display_value write f_on_get_display_value;
    property offset_count: integer read get_offset_count write set_offset_count;
    property Async: boolean read fAsync write fAsync;
    property async_processing: boolean read is_processing;
    property async_processing_time: qword read get_processing_time;
    property script_hot_key: t_memory_record_hotkey read f_script_hot_key;

    property last_aa_execution_failed: boolean read auto_assembler_data.last_execution_failed;
    property last_aa_execution_failed_reason: string
      read auto_assembler_data.last_execution_failed_reason;
    property Description: string read fDescription write setDescription;
    property cached_address: ptruint read real_address;
    property has_mouse_focus: boolean read has_mouse_over;

    property on_value_changed: t_memory_record_changed_value_event
      read f_on_value_changed write f_on_value_changed;
    property on_value_changed_by_user: t_memory_record_changed_value_event
      read f_on_value_changed_by_user write f_on_value_changed_by_user;
  end;

  thk_sound_flag = (hks_play_sound = 0, hks_speak_text = 1, hks_speak_text_english = 2);

  t_memory_record_hotkey = class
  private
    f_on_hotkey: TNotifyEvent;
    f_on_post_hotkey: TNotifyEvent;
    factivate_sound: string;
    fdeactivate_sound: string;
    f_activate_sound_flag: thk_sound_flag;
    f_deactivate_sound_flag: thk_sound_flag;
    f_value_at_activation: string;

  public
    fID: integer;
    fDescription: string;
    f_only_while_down: boolean;
    fOwner: t_memory_record;
    keys: t_key_combo;
    fAction: t_memrec_hotkey_action;
    fValue: string;
    fActive: boolean;

    Down: boolean;

    procedure play_activate_sound;
    procedure play_deactivate_sound;

    procedure do_hotkey;
    procedure do_hotkey_disable;
    procedure register_keys;
    constructor Create(AnOwner: t_memory_record);
    destructor Destroy; override;
  published
    property activate_sound_flag: thk_sound_flag read f_activate_sound_flag
      write f_activate_sound_flag;
    property deactivate_sound_flag: thk_sound_flag read f_deactivate_sound_flag
      write f_deactivate_sound_flag;

    property activate_sound: string read factivate_sound write factivate_sound;
    property deactivate_sound: string read fdeactivate_sound write fdeactivate_sound;
    property Description: string read fDescription write fDescription;
    property Action: t_memrec_hotkey_action read fAction write fAction;
    property Value: string read fValue write fValue;
    property only_while_down: boolean read f_only_while_down write f_only_while_down;
    property Owner: t_memory_record read fOwner;
    property ID: integer read fID;
    property on_hotkey: TNotifyEvent read f_on_hotkey write f_on_hotkey;
    property on_post_hotkey: TNotifyEvent read f_on_post_hotkey write f_on_post_hotkey;
    property Active: boolean read fActive write fActive;
  end;

  t_memory_record_processing_thread = class(TThread)
  private
    owner: t_memory_record;
    state: boolean;
    procedure reinterpret_addresses;
  public
    procedure Execute; override;
    constructor Create(o: t_memory_record; s: boolean);
  end;

function mem_rec_hotkey_action_to_text(action: t_memrec_hotkey_action): string;
function text_to_mem_rec_hotkey_action(Text: string): t_memrec_hotkey_action;

implementation

{$ifdef jni}
uses processhandlerunit, Parsers;
{$else}

uses mainunit, addresslist, formsettingsunit, LuaHandler, lua, lauxlib, lualib, Contnrs,
  processhandlerunit, Parsers, {$ifdef windows}winsapi,{$endif}autoassembler, globals{$ifdef windows}, debloatecoins{$endif};
  {$endif}

resourcestring
  rsUnknown = 'Unknown';

procedure t_memory_record_processing_thread.reinterpret_addresses;
begin
  TAddresslist(owner.fOwner).reinterpret_addresses;
end;

procedure t_memory_record_processing_thread.Execute;
begin
  try
    if auto_assemble(owner.auto_assembler_data.script, False, state, False,
      False, owner.auto_assembler_data.disableinfo, owner) then
    begin
      owner.fActive := state;
      if (owner.auto_assembler_data.disableinfo.registeredsymbols.Count > 0) or
        (owner.auto_assembler_data.disableinfo.ccodesymbols.Count > 0) then
        Queue(reinterpret_addresses);

      owner.auto_assembler_data.last_execution_failed := False;
    end
    else
    begin
      owner.auto_assembler_data.last_execution_failed := True;
      owner.auto_assembler_data.last_execution_failed_reason := 'Unknown';
    end;
  except

    on e: Exception do
    begin
      owner.auto_assembler_data.last_execution_failed := True;
      owner.auto_assembler_data.last_execution_failed_reason := e.message;
      OutputDebugString(e.message);
    end;
  end;

  Queue(owner.processing_done);
end;

constructor t_memory_record_processing_thread.Create(o: t_memory_record; s: boolean);
begin
  owner := o;
  state := s;
  inherited Create(False);
end;

procedure t_memrec_offset.forceUpdate;
begin
  Forced := True;
end;

function t_memrec_offset.get_offset_no_base: integer;
begin
  Result := getOffset(last_offset_base);
end;

function t_memrec_offset.getOffset(current_base: ptruint): integer;
var
  e: boolean;
  memrecluaobjectref: integer;
  stack: integer;
begin
  last_offset_base := current_base;
  if special then
  begin
    if (not forced) then
    begin
      if only_update_with_reinterpret and hasValue then exit(foffset);

      if only_update_after_interval and (GetTickCount64 < last_update_interval + UpdateInterval) then
        exit(foffset);
    end
    else
      forced := False;

    last_update_interval := GetTickCount64;

    finvalid := True;
    hasValue := False;
    foffset := 0;

    if luaref <> -1 then
    begin
      {$ifndef JNI}
      memrecluaobjectref := fowner.get_lua_ref;

      stack := lua_Gettop(lua_vm);
      try
        lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, LuaRef);
        lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, memrecluaobjectref);
        lua_pushinteger(lua_vm, current_base);

        if lua_pcall(lua_vm, 2, 1, 0) = 0 then
        begin
          if lua_isnumber(lua_vm, -1) then
          begin
            foffset := lua_tointeger(lua_vm, -1);
            finvalid := False;
          end
          else
          begin
            funparsed := True;
            cleanupluaref;
          end;
        end
        else
        begin
          funparsed := True;
          cleanupluaref;
        end;

        lua_pop(lua_vm, 1);

      finally
        lua_settop(lua_vm, stack);
      end;

      if funparsed then
        set_offset_text(Text);

      {$endif}
    end;

    if luaref = -1 then
    begin
      foffset := symhandler.get_address_from_name(Text, False, finvalid);
      if finvalid then
        set_offset_text(Text);
    end;

    if not finvalid then
      hasValue := True;
  end
  else
    finvalid := False;

  Result := foffset;
end;

procedure t_memrec_offset.cleanupluaref;
begin
  {$ifndef JNI}
  if luaref <> -1 then
  begin
    luaL_unref(lua_vm, LUA_REGISTRYINDEX, luaref);
    luaref := -1;
  end;
  {$endif}
end;

procedure t_memrec_offset.setOffset(o: integer);
begin
  if o < 0 then
    offset_text := '-' + inttohex(-o, 1)
  else
    offset_text := inttohex(o, 1);
end;

procedure t_memrec_offset.set_offset_text(s: string);
var
  e: boolean;
  s2: string;
  stack: integer;
begin
  funparsed := True;
  cleanupluaref;
  Text := s;

  special := False;

  try
    foffset := str_to_q_word_ex(convert_hex_str_to_real_str(s));
    funparsed := False;
    exit;
  except
    foffset := symhandler.get_address_from_name_shallow(s, False, e);
    if not e then
    begin
      special := True;

      funparsed := False;
      exit;
    end;
  end;

  special := True;

  s2 := 'local memrec, address=...; return ' + s;
  stack := lua_Gettop(lua_vm);
  try
    if luaL_loadstring(lua_vm, PChar(s2)) = 0 then
      if lua_isfunction(lua_vm, -1) then
      begin
        lua_pushvalue(lua_vm, -1);
        lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, fowner.get_lua_ref);
        lua_pushinteger(lua_vm, last_offset_base);
        if lua_pcall(lua_vm, 2, 1, 0) = 0 then
        begin
          if lua_isnumber(lua_vm, -1) then
          begin
            lua_pop(lua_vm, 1);

            if lua_isfunction(lua_vm, -1) then
              luaref := luaL_ref(lua_vm, LUA_REGISTRYINDEX)
            else
              raise Exception.Create('Invalid lua state');
          end;
        end;

      end;

  finally
    lua_settop(lua_vm, stack);
  end;
  funparsed := luaref = -1;

  if funparsed then
  begin
    foffset := symhandler.get_address_from_name(s, False, e);
    funparsed := e;
  end;
end;

constructor t_memrec_offset.Create(owner: t_memory_record);
begin
  fOwner := owner;
  luaref := -1;
end;

destructor t_memrec_offset.Destroy;
begin
  cleanupluaref;
end;

constructor t_memory_record_hotkey.Create(AnOwner: t_memory_record);
begin

  fid := -1;
  fowner := AnOwner;
  fowner.hotkeylist.Add(self);

  keys[0] := 0;

  factive := True;

end;

destructor t_memory_record_hotkey.Destroy;
begin
  unregister_address_hotkey(self);

  if owner <> nil then
  begin
    owner.hotkeylist.Remove(self);
    if owner.f_script_hot_key = self then
      owner.f_script_hot_key := nil;
  end;

  inherited Destroy;
end;

procedure t_memory_record_hotkey.register_keys;
begin
  unregister_address_hotkey(self);
  register_hot_key2(mainform.handle, -1, keys, self);
end;

procedure t_memory_record_hotkey.do_hotkey_disable;
begin
  if Down then
  begin
    owner.do_hotkey_disable(self);
    down := False;
  end;
end;

procedure t_memory_record_hotkey.do_hotkey;
begin
  if assigned(f_on_hotkey) then
    f_on_hotkey(self);

  if owner <> nil then
    owner.do_hotkey(self);

  if only_while_down then
    down := True;

  if assigned(f_on_post_hotkey) then
    f_on_post_hotkey(self);

end;

procedure t_memory_record_hotkey.play_activate_sound;
var
  s: string;
begin
  {$ifdef windows}
  if activate_sound<>'' then
  begin
    if activate_sound_flag in [hks_speak_text, hks_speak_text_english] then
    begin
      s:=activate_sound;
      s:=StringReplace(s,'{MRDescription}', fowner.Description,[rfIgnoreCase, rfReplaceAll]);
      s:=StringReplace(s,'{Description}', Description, [rfIgnoreCase, rfReplaceAll]);

      s:=StringReplace(s,'{MRValue}', fowner.Value,[rfIgnoreCase, rfReplaceAll]);
      s:=StringReplace(s,'{Value}', Value, [rfIgnoreCase, rfReplaceAll]);

      if activate_sound_flag=hks_speak_text_english then
        speak('<voice required="Language=409">'+s+'</voice>')
      else
        speak(s)
    end
    else
      lua_do_script('playSound(findTableFile([['+activate_sound+']]))');
  end;
  {$endif}

end;

procedure t_memory_record_hotkey.play_deactivate_sound;
var
  s: string;
begin
  {$ifdef windows}
  if deactivate_sound<>'' then
  begin
    if deactivate_sound_flag in [hks_speak_text, hks_speak_text_english] then
    begin
      s:=deactivate_sound;
      s:=StringReplace(s,'{MRDescription}', fowner.Description,[rfIgnoreCase, rfReplaceAll]);
      s:=StringReplace(s,'{Description}', Description, [rfIgnoreCase, rfReplaceAll]);

      s:=StringReplace(s,'{MRValue}', fowner.Value,[rfIgnoreCase, rfReplaceAll]);
      s:=StringReplace(s,'{Value}', Value, [rfIgnoreCase, rfReplaceAll]);

      if deactivate_sound_flag=hks_speak_text_english then
        speak('<voice required="Language=409">'+s+'</voice>')
      else
        speak(s);
    end
    else
      lua_do_script('playSound(findTableFile([['+deactivate_sound+']]))');
  end;
  {$endif}
end;

procedure t_memory_record.set_address_group_header(state: boolean);
begin
  fis_group_header := True;
  fis_address_group_header := state;
end;

function t_memory_record.GetCollapsed: boolean;
begin
  {$ifndef jni}
  Result := not treenode.Expanded;
  {$endif}
end;

procedure t_memory_record.SetCollapsed(state: boolean);
begin
  {$ifndef jni}
  if state then
    treenode.Collapse(False)
  else
    treenode.Expand(False);
  {$endif}
end;

procedure t_memory_record.set_drop_down_linked_memrec(s: string);
var
  i: integer;
begin

  if linked_drop_down_memrec <> nil then
    for i := 0 to length(linked_drop_down_memrec.memrecs_linked_to_me) - 1 do
      if linked_drop_down_memrec.memrecs_linked_to_me[i] = self then
        linked_drop_down_memrec.memrecs_linked_to_me[i] := nil;
  f_drop_down_linked_memrec := s;
  linked_drop_down_memrec := nil;
end;

function t_memory_record.getDropDownCount: integer;
var
  mr: t_memory_record;
begin
  if drop_down_linked then
  begin
    mr := getlinked_drop_down_memrec;
    if mr <> nil then
      exit(mr.getDropDownCount)
    else
      exit(0);
  end;

  Result := f_drop_down_list.Count;
end;

function t_memory_record.get_drop_down_value(index: integer): string;
var
  mr: t_memory_record;
begin
  if drop_down_linked then
  begin
    mr := getlinked_drop_down_memrec;
    if mr <> nil then
      exit(mr.get_drop_down_value(index))
    else
      exit('');
  end;

  Result := '';
  if index < DropDownCount then
    Result := copy(f_drop_down_list[index], 1, pos(':', f_drop_down_list[index]) - 1);
end;

function t_memory_record.get_drop_down_description(index: integer): string;
var
  mr: t_memory_record;
begin
  if drop_down_linked then
  begin
    mr := getlinked_drop_down_memrec;
    if mr <> nil then
      exit(mr.get_drop_down_description(index))
    else
      exit('');
  end;

  Result := '';
  if index < DropDownCount then
    Result := copy(f_drop_down_list[index], pos(':', f_drop_down_list[index]) + 1,
      length(f_drop_down_list[index]));
end;

function t_memory_record.get_current_drop_down_index: integer;
var
  i: integer;
  mr: t_memory_record;
begin
  if drop_down_linked then
  begin
    mr := getlinked_drop_down_memrec;
    if mr <> nil then
    begin
      Result := -1;
      for i := 0 to mr.DropDownCount - 1 do
      begin
        if lowercase(Value) = lowercase(mr.drop_down_value[i]) then
          Result := i;
      end;
      exit;
    end
    else
      exit(-1);
  end;

  Result := -1;
  for i := 0 to DropDownCount - 1 do
  begin
    if lowercase(Value) = lowercase(drop_down_value[i]) then
      Result := i;
  end;

end;

function t_memory_record.get_drop_down_read_only: boolean;
var
  mr: t_memory_record;
begin
  if drop_down_linked then
  begin
    mr := getlinked_drop_down_memrec;
    if mr <> nil then
      exit(mr.get_drop_down_read_only)
    else
      exit(False);
  end
  else
    Result := f_drop_down_read_only;
end;

function t_memory_record.get_drop_down_description_only: boolean;
var
  mr: t_memory_record;
begin
  if drop_down_linked then
  begin
    mr := getlinked_drop_down_memrec;
    if mr <> nil then
      exit(mr.get_drop_down_description_only)
    else
      exit(False);
  end
  else
    Result := f_drop_down_description_only;
end;

function t_memory_record.get_display_as_drop_down_list_item: boolean;
var
  mr: t_memory_record;
begin
  if drop_down_linked then
  begin
    mr := getlinked_drop_down_memrec;
    if mr <> nil then
      exit(mr.get_display_as_drop_down_list_item)
    else
      exit(False);
  end
  else
    Result := f_display_as_drop_down_list_item;

end;

function t_memory_record.getChildCount: integer;
begin
  Result := 0;
  {$ifndef jni}
  if treenode <> nil then
    Result := treenode.Count;
  {$endif}
end;

function t_memory_record.getChild(index: integer): t_memory_record;
begin

  {$IFNDEF jni}
  if index < Count then
    Result := t_memory_record(treenode.Items[index].Data)
  else
  {$ENDIF}
    Result := nil;
end;

procedure t_memory_record.replace_description(replace_find, replace_with: string;
  childrenaswell: boolean);
var
  i: integer;
begin
  if replace_find = '' then exit;
  Description := stringreplace(Description, replace_find, replace_with, [rfReplaceAll, rfIgnoreCase]);
  if childrenaswell then
  begin
    for i := 0 to Count - 1 do
      Child[i].replace_description(replace_find, replace_with, childrenaswell);
  end;
end;

procedure t_memory_record.adjust_addressby(offset, pointerlastoffset: int64;
  childrenaswell: boolean; relativeaswell: boolean = False);
var
  s: string;
  x: ptruint;
  i: integer;
  appendText: boolean = False;
begin
  if (offset = 0) and (pointerlastoffset = 0) then exit;

  if (offset <> 0) and (interpretableaddress <> '') then
  begin
    s := trim(interpretableaddress);
    if s <> '' then
    begin
      if not (s[1] in ['-', '+']) then
      begin
        try
          x := symhandler.get_address_from_name(interpretableaddress);
          x := x + offset;
          interpretableaddress := symhandler.get_name_from_address(x, True, True, False);
        except
          if get_base_address <> 0 then
            interpretableaddress := inttohex(get_base_address + offset, 8)
          else
            appendText := True;
        end;
      end
      else if relativeaswell then
      begin
        try
          x := symhandler.get_address_from_name(interpretableaddress);
          x := x + offset;
          interpretableaddress := int_to_hex_signed_with_plus(int64(x), 1);
        except
          appendText := True;
        end;
      end;
    end;

    if appendText then
      interpretableaddress := interpretableaddress + int_to_hex_signed_with_plus(offset, 1);

    reinterpret_address;
  end;

  if (pointerlastoffset <> 0) and is_pointer then
  try
    x := symhandler.get_address_from_name(offsets[0].offset_text);
    x := x + pointerlastoffset;
    offsets[0].offset_text := int_to_hex_signed(int64(x), 1);
  except
    offsets[0].offset_text := offsets[0].offset_text + int_to_hex_signed_with_plus(
      pointerlastoffset, 1);
  end;

  if childrenaswell then
    for i := 0 to Count - 1 do
      Child[i].adjust_addressby(offset, pointerlastoffset, childrenaswell, relativeaswell);
end;

function t_memory_record.getHotkeyCount: integer;
begin
  Result := hotkeylist.Count;
end;

function t_memory_record.getHotkey(index: integer): t_memory_record_hotkey;
begin
  Result := nil;

  if index < hotkeylist.Count then
    Result := t_memory_record_hotkey(hotkeylist[index]);
end;

procedure t_memory_record.cleanup_pointer_offsets;
var
  i: integer;
begin
  for i := 0 to length(fpointeroffsets) - 1 do
    if fpointeroffsets[i] <> nil then
      FreeAndNil(fpointeroffsets[i]);

  setlength(fpointeroffsets, 0);
end;

function t_memory_record.get_lua_ref: integer;
begin
  {$ifndef jni}
  if luaref = -1 then
  begin
    luaclass_new_class(lua_vm, self);
    luaref := luaL_ref(lua_vm, LUA_REGISTRYINDEX);
  end;

  {$endif}
  Result := luaref;
end;

constructor t_memory_record.Create(AOwner: TObject);
begin
  fVisible := True;
  fid := -1;
  fOwner := AOwner;
  fColor := clWindowText;

  hotkeylist := TList.Create;
  f_drop_down_list := TStringList.Create;

  foptions := [];

  luaref := -1;

  inherited Create;
end;

destructor t_memory_record.Destroy;
var
  i: integer;
begin
  taddresslist(fowner).memrec_description_change(self, fdescription, '');

  if processing_thread <> nil then
  begin
    processing_thread.Terminate;
    processing_thread.WaitFor;
    FreeAndNil(processing_thread);
  end;

  if linked_drop_down_memrec <> nil then
    for i := 0 to length(linked_drop_down_memrec.memrecs_linked_to_me) - 1 do
      if linked_drop_down_memrec.memrecs_linked_to_me[i] = self then
        linked_drop_down_memrec.memrecs_linked_to_me[i] := nil;

  for i := 0 to length(memrecs_linked_to_me) - 1 do
    if memrecs_linked_to_me[i] <> nil then
      memrecs_linked_to_me[i].linked_drop_down_memrec := nil;

  setlength(memrecs_linked_to_me, 0);

  if assigned(fOnDestroy) then
    fOnDestroy(self);

  if hotkeylist <> nil then
  begin
    while hotkeylist.Count > 0 do
      t_memory_record_hotkey(hotkeylist[0]).Free;

    hotkeylist.Free;
  end;

  if auto_assembler_data.script <> nil then
    auto_assembler_data.script.Free;

  if auto_assembler_data.disableinfo <> nil then
    FreeAndNil(auto_assembler_data.disableinfo);

  {$IFNDEF JNI}
  while (treenode.Count > 0) do
    t_memory_record(treenode[0].Data).Free;

  if treenode <> nil then
    treenode.Free;
  {$ENDIF}

  if f_drop_down_list <> nil then
    FreeAndNil(f_drop_down_list);
  {$ifndef jni}
  if luaref <> -1 then
    luaL_unref(lua_vm, LUA_REGISTRYINDEX, luaref);
  {$endif}

  inherited Destroy;

end;

procedure t_memory_record.set_visible_children_state;
begin
  {$IFNDEF jni}
  if ((not factive) and (mo_hide_children in foptions)) or
    (mo_always_hide_children in fOptions) then
    treenode.Collapse(True)
  else
    treenode.Expand(False);
  {$ENDIF}
end;

procedure t_memory_record.setOptions(newOptions: t_memrec_options);
var
  oldoptions: t_memrec_options;
begin
  oldoptions := foptions;

  if (mo_hide_children in options) and (mo_always_hide_children in newOptions) then
    newOptions := newOptions - [mo_hide_children];

  if (mo_always_hide_children in options) and (mo_hide_children in newOptions) then
    newoptions := newoptions - [mo_always_hide_children];

  foptions := newOptions;

  set_visible_children_state;

  refresh;
end;

procedure t_memory_record.set_custom_type_name(Name: string);
begin
  f_custom_type_name := Name;
  refresh_custom_type;
end;

procedure t_memory_record.set_var_type(v: t_variable_type);
begin

  case v of
    vtUnicodeString:
    begin
      fvartype := vtString;
      extra.stringData.unicode := True;
      extra.stringData.codepage := False;
      extra.stringData.zero_terminate := True;
    end;

    vt_code_page_string:
    begin
      fvartype := vtString;
      extra.stringData.unicode := False;
      extra.stringData.codepage := True;
      extra.stringData.zero_terminate := True;
    end;

    vtPointer:
    begin
      if processhandler.is64bit then
        fvartype := vtQword
      else
        fvartype := vt_dword;

      show_as_hex := True;
    end;

    vtString:
      extra.stringData.zero_terminate := True;

    vt_auto_assembler:
      if auto_assembler_data.script = nil then
        auto_assembler_data.script := TStringList.Create;
  end;

  fVarType := v;
end;

procedure t_memory_record.setColor(c: TColor);
begin
  if (c = Graphics.clWindowText) or (c = Graphics.clDefault) then
    c := clWindowtext;

  fColor := c;
  {$IFNDEF jni}
  TAddresslist(fOwner).Update;
  {$ENDIF}

end;

procedure t_memory_record.set_xm_lnode(cheat_entry: TDOMNode);
var
  tempnode, tempnode2: TDOMNode;
  i, j, k, l: integer;

  current_entry: TDOMNode;

  hk: t_memory_record_hotkey;
  memrec: t_memory_record;
  a: TDOMNode;
begin
  {$IFNDEF jni}
  if TDOMElement(cheat_entry).TagName <> 'CheatEntry' then exit;

  tempnode := cheat_entry.FindNode('ID');
  if tempnode <> nil then
    id := StrToInt(tempnode.textcontent);

  tempnode := cheat_entry.FindNode('Description');
  if tempnode <> nil then
    Description := ansitoutf8(tempnode.TextContent);

  if (description <> '') and ((description[1] = '"') and (description[length(description)] = '"')) then
    description := copy(description, 2, length(description) - 2);

  tempnode := cheat_entry.FindNode('Options');
  if tempnode <> nil then
  begin
    if tempnode.HasAttributes then
    begin
      a := tempnode.Attributes.GetNamedItem('moHideChildren');
      if (a <> nil) and (a.TextContent = '1') then
        foptions := foptions + [mo_hide_children];

      a := tempnode.Attributes.GetNamedItem('moBindActivation');
      if (a <> nil) and (a.TextContent = '1') then
      begin
        foptions := foptions + [mo_activate_children_as_well];
        foptions := foptions + [mo_deactivate_children_as_well];
      end;

      a := tempnode.Attributes.GetNamedItem('moActivateChildrenAsWell');
      if (a <> nil) and (a.TextContent = '1') then
        foptions := foptions + [mo_activate_children_as_well];

      a := tempnode.Attributes.GetNamedItem('moDeactivateChildrenAsWell');
      if (a <> nil) and (a.TextContent = '1') then
        foptions := foptions + [mo_deactivate_children_as_well];

      a := tempnode.Attributes.GetNamedItem('moRecursiveSetValue');
      if (a <> nil) and (a.TextContent = '1') then
        foptions := foptions + [mo_recursive_set_value];

      a := tempnode.Attributes.GetNamedItem('moAllowManualCollapseAndExpand');
      if (a <> nil) and (a.TextContent = '1') then
        foptions := foptions + [mo_allow_manual_collapse_and_expand];

      a := tempnode.Attributes.GetNamedItem('moManualExpandCollapse');
      if (a <> nil) and (a.TextContent = '1') then
        foptions := foptions + [mo_manual_expand_collapse];

      a := tempnode.Attributes.GetNamedItem('moAlwaysHideChildren');
      if (a <> nil) and (a.TextContent = '1') then
        foptions := foptions + [mo_always_hide_children];
    end;
  end;

  tempnode := cheat_entry.FindNode('DropDownListLink');
  if tempnode <> nil then
  begin
    f_drop_down_linked := True;
    f_drop_down_linked_memrec := tempnode.TextContent;
  end;

  tempnode := cheat_entry.FindNode('DropDownList');
  if tempnode <> nil then
  begin
    f_drop_down_list.Text := tempnode.textcontent;

    if tempnode.HasAttributes then
    begin
      a := tempnode.Attributes.GetNamedItem('DescriptionOnly');
      if (a <> nil) and (a.TextContent = '1') then
        drop_down_description_only := True;

      a := tempnode.Attributes.GetNamedItem('ReadOnly');
      if (a <> nil) and (a.TextContent = '1') then
        drop_down_read_only := True;

      a := tempnode.Attributes.GetNamedItem('DisplayValueAsItem');
      if (a <> nil) and (a.TextContent = '1') then
        display_as_drop_down_list_item := True;
    end;

  end;

  tempnode := cheat_entry.FindNode('ShowAsHex');
  if tempnode <> nil then
    f_show_as_hex := tempnode.textcontent = '1';

  tempnode := cheat_entry.FindNode('ShowAsSigned');
  if tempnode <> nil then
  begin
    f_show_as_signed_override := True;
    f_show_as_signed := tempnode.textcontent = '1';
  end;

  tempnode := cheat_entry.FindNode('Color');
  if tempnode <> nil then
  begin
    try
      fColor := StrToInt('$' + tempnode.textcontent);
      if (fcolor = Graphics.clWindowText) or (fcolor = Graphics.clDefault) then
        fcolor := clWindowtext;
    except
    end;
  end;

  tempnode := cheat_entry.FindNode('GroupHeader');
  if tempnode <> nil then
  begin
    fis_group_header := tempnode.TextContent = '1';
  end;

  tempnode := cheat_entry.FindNode('CheatEntries');
  if tempnode <> nil then
  begin
    current_entry := tempnode.FirstChild;
    while current_entry <> nil do
    begin

      memrec := t_memory_record.Create(fOwner);

      memrec.treenode := treenode.owner.AddObject(nil, '', memrec);
      memrec.treenode.MoveTo(treenode, naAddChild);

      memrec.set_xm_lnode(current_entry);
      current_entry := current_entry.NextSibling;
    end;

  end;

  treenode.Expand(False);

  begin
    tempnode := cheat_entry.FindNode('VariableType');
    if tempnode <> nil then
      VarType := string_to_variable_type(tempnode.TextContent);

    case VarType of
      vt_custom:
      begin
        tempnode := cheat_entry.FindNode('CustomType');
        if tempnode <> nil then
          set_custom_type_name(tempnode.TextContent);
      end;

      vt_binary:
      begin
        tempnode := cheat_entry.FindNode('BitStart');
        if tempnode <> nil then
          extra.bit_data.Bit := StrToInt(tempnode.TextContent);

        tempnode := cheat_entry.FindNode('BitLength');
        if tempnode <> nil then
          extra.bit_data.bitlength := StrToInt(tempnode.TextContent);

        tempnode := cheat_entry.FindNode('ShowAsBinary');
        if tempnode <> nil then
          extra.bit_data.ShowAsBinary := tempnode.TextContent = '1';
      end;

      vtString:
      begin
        tempnode := cheat_entry.FindNode('Length');
        if tempnode <> nil then
          extra.stringData.length := StrToInt(tempnode.TextContent);

        tempnode := cheat_entry.FindNode('Unicode');
        if tempnode <> nil then
          extra.stringData.Unicode := tempnode.TextContent = '1';

        tempnode := cheat_entry.FindNode('CodePage');
        if tempnode <> nil then
          extra.stringData.Codepage := tempnode.TextContent = '1';

        tempnode := cheat_entry.FindNode('ZeroTerminate');
        if tempnode <> nil then
          extra.stringdata.zero_terminate := tempnode.TextContent = '1';
      end;

      vt_byte_array:
      begin
        tempnode := cheat_entry.FindNode('ByteLength');
        if tempnode <> nil then
          extra.byteData.bytelength := StrToInt(tempnode.TextContent);
      end;

      vt_auto_assembler:
      begin
        tempnode := cheat_entry.FindNode('AssemblerScript');

        if tempnode <> nil then
        begin
          if auto_assembler_data.script <> nil then
            FreeAndNil(auto_assembler_data.script);

          if auto_assembler_data.disableinfo <> nil then
            FreeAndNil(auto_assembler_data.disableinfo);

          auto_assembler_data.disableinfo := t_disable_info.Create;

          auto_assembler_data.script := TStringList.Create;
          auto_assembler_data.script.Text := tempnode.TextContent;

          a := tempnode.Attributes.GetNamedItem('Async');
          if (a <> nil) then fAsync := a.TextContent = '1';
        end;
      end;

    end;

    tempnode := cheat_entry.FindNode('Address');
    if tempnode <> nil then
    begin
      interpretableaddress := tempnode.TextContent;
      fis_address_group_header := fis_group_header;
    end;

    tempnode := cheat_entry.FindNode('Offsets');
    if tempnode <> nil then
    begin
      offset_count := tempnode.ChildNodes.Count;

      j := 0;
      for i := 0 to tempnode.ChildNodes.Count - 1 do
      begin
        tempnode2 := tempnode.ChildNodes[i];
        if tempnode2.NodeName = 'Offset' then
        begin
          fpointeroffsets[j].offset_text := tempnode2.TextContent;

          a := tempnode2.Attributes.GetNamedItem('Interval');
          if (a <> nil) then
          begin
            try
              fpointeroffsets[j].UpdateInterval := StrToInt(a.TextContent);
              fpointeroffsets[j].only_update_after_interval := True;
            except
            end;
          end;

          a := tempnode2.Attributes.GetNamedItem('UpdateOnFullRefresh');
          if (a <> nil) and (a.TextContent = '1') then
            fpointeroffsets[j].only_update_with_reinterpret := True;

          Inc(j);
        end;
      end;

      offset_count := j;
    end;

    tempnode := cheat_entry.FindNode('Hotkeys');

    if tempnode <> nil then
    begin
      while hotkey_count > 0 do
        hotkey[0].Free;

      for i := 0 to tempnode.ChildNodes.Count - 1 do
      begin
        hk := t_memory_record_hotkey.Create(self);

        if tempnode.ChildNodes[i].NodeName = 'Hotkey' then
        begin
          a := tempnode.ChildNodes[i].Attributes.GetNamedItem('Active');
          if a <> nil then
            hk.Active := a.TextContent <> '0';

          a := tempnode.ChildNodes[i].Attributes.GetNamedItem('OnlyWhileDown');
          if (a <> nil) then
            hk.only_while_down := a.TextContent = '1';

          hk.Value := '';
          ZeroMemory(@hk.keys, sizeof(t_key_combo));

          tempnode2 := tempnode.childnodes[i].FindNode('Description');
          if tempnode2 <> nil then
            hk.fdescription := tempnode2.textcontent;

          tempnode2 := tempnode.childnodes[i].FindNode('ID');

          if tempnode2 <> nil then
            hk.fid := StrToInt(tempnode2.textcontent);

          tempnode2 := tempnode.childnodes[i].FindNode('Action');
          if tempnode2 <> nil then
            hk.action := text_to_mem_rec_hotkey_action(tempnode2.TextContent);

          tempnode2 := tempnode.childnodes[i].findnode('Value');
          if tempnode2 <> nil then
            hk.Value := tempnode2.TextContent;

          tempnode2 := tempnode.childnodes[i].findnode('ActivateSound');
          if tempnode2 <> nil then
          begin
            hk.activate_sound := tempnode2.TextContent;

            a := tempnode2.Attributes.GetNamedItem('TTS');
            if (a <> nil) then
            begin
              if (a.TextContent = 'EN') then
                hk.activate_sound_flag := hks_speak_text_english
              else
                hk.activate_sound_flag := hks_speak_text;
            end
            else
              hk.activate_sound_flag := hks_play_sound;
          end;

          tempnode2 := tempnode.childnodes[i].findnode('DeactivateSound');
          if tempnode2 <> nil then
          begin
            hk.deactivate_sound := tempnode2.TextContent;

            a := tempnode2.Attributes.GetNamedItem('TTS');
            if (a <> nil) then
            begin
              if (a.TextContent = 'EN') then
                hk.deactivate_sound_flag := hks_speak_text_english
              else
                hk.deactivate_sound_flag := hks_speak_text;
            end
            else
              hk.deactivate_sound_flag := hks_play_sound;
          end;

          tempnode2 := tempnode.ChildNodes[i].FindNode('Keys');
          if tempnode2 <> nil then
          begin
            l := 0;
            for k := 0 to tempnode2.ChildNodes.Count - 1 do
            begin
              if tempnode2.ChildNodes[k].NodeName = 'Key' then
              begin
                try
                  hk.keys[l] := StrToInt(tempnode2.ChildNodes[k].TextContent);
                  Inc(l);
                except
                end;
              end;
            end;

          end;

          hk.register_keys;
        end;
      end;

      for i := 0 to hotkey_count - 1 do
        if hotkey[i].id = -1 then
          hotkey[i].fid := getuniquehotkeyid;
    end;
    reinterpret_address;
    refresh;
  end;

  set_visible_children_state;
  {$ENDIF}

end;

procedure t_memory_record.append_to_entry(memrec: t_memory_record);
begin
  treenode.MoveTo(memrec.treenode, naAddChild);
  memrec.set_visible_children_state;
end;

function t_memory_record.getParent: t_memory_record;
  {$IFNDEF jni}
var
  tn: TTreenode;
  {$ENDIF}
begin
  {$IFNDEF jni}
  Result := nil;
  tn := treenode.parent;
  if tn <> nil then
    Result := t_memory_record(tn.Data);
  {$ENDIF}
end;

function t_memory_record.hasParent: boolean;
begin
  {$IFNDEF jni}
  Result := (treenode <> nil) and (treenode.parent <> nil);
  {$ENDIF}
end;

function t_memory_record.has_selected_parent: boolean;
  {$IFNDEF jni}
var
  tn: TTreenode;
  m: t_memory_record;
  {$ENDIF}
begin

  {$IFNDEF jni}
  Result := False;
  tn := treenode.Parent;
  if tn <> nil then
  begin
    m := t_memory_record(tn.Data);
    if m.isSelected then
      Result := True
    else
      Result := m.has_selected_parent;
  end;
  {$ENDIF}
end;

procedure t_memory_record.getXMLNode(node: TDOMNode; selected_only: boolean);
{$IFNDEF jni}
var
  doc: TDOMDocument = nil;
  cheat_entry: TDOMNode = nil;
  cheat_entries: TDOMNode = nil;
  offsets: TDOMNode = nil;
  hks, hk, hkkc: TDOMNode;
  opt: TDOMNode = nil;
  laststate: TDOMNode = nil;
  soundentry: TDOMNode = nil;

  n: TDOMNode = nil;

  tn: TTreenode = nil;
  i, j: integer;
  a: TDOMAttr;

  s: ansistring;

  ddl: TDOMNode = nil;
  offset: TDOMNode = nil;

  procedure address_and_offsets();
  var
    i: integer;
  begin
    cheat_entry.AppendChild(doc.CreateElement('Address')).TextContent := interpretableaddress;

    if is_pointer then
    begin
      Offsets := cheat_entry.AppendChild(doc.CreateElement('Offsets'));

      for i := 0 to offset_count - 1 do
      begin
        offset := Offsets.AppendChild(doc.CreateElement('Offset'));
        offset.TextContent := fpointeroffsets[i].offset_text;

        if fpointeroffsets[i].only_update_after_interval then
        begin
          a := doc.CreateAttribute('Interval');
          a.TextContent := IntToStr(fpointeroffsets[i].UpdateInterval);
          offset.Attributes.SetNamedItem(a);

        end;

        if fpointeroffsets[i].only_update_with_reinterpret then
        begin
          a := doc.CreateAttribute('UpdateOnFullRefresh');
          a.TextContent := '1';
          offset.Attributes.SetNamedItem(a);
        end;

      end;

      cheat_entry.AppendChild(Offsets);
    end;
  end;
{$ENDIF}
begin
  {$IFNDEF JNI}
  if selected_only then
  begin
    if (not isselected) then exit;

    if has_selected_parent then exit;
  end
  else
  if f_dont_save then exit;

  doc := node.OwnerDocument;
  cheat_entry := doc.CreateElement('CheatEntry');
  cheat_entry.AppendChild(doc.CreateElement('ID')).TextContent := IntToStr(ID);

  s := utf8tosys(description);
  cheat_entry.AppendChild(doc.CreateElement('Description')).TextContent := '"' + s + '"';

  if options <> [] then
  begin
    opt := cheat_entry.AppendChild(doc.CreateElement('Options'));

    if mo_hide_children in options then
    begin
      a := doc.CreateAttribute('moHideChildren');
      a.TextContent := '1';
      opt.Attributes.SetNamedItem(a);
    end;

    if mo_activate_children_as_well in options then
    begin
      a := doc.CreateAttribute('moActivateChildrenAsWell');
      a.TextContent := '1';
      opt.Attributes.SetNamedItem(a);
    end;

    if mo_deactivate_children_as_well in options then
    begin
      a := doc.CreateAttribute('moDeactivateChildrenAsWell');
      a.TextContent := '1';
      opt.Attributes.SetNamedItem(a);
    end;

    if mo_recursive_set_value in options then
    begin
      a := doc.CreateAttribute('moRecursiveSetValue');
      a.TextContent := '1';
      opt.Attributes.SetNamedItem(a);
    end;

    if mo_allow_manual_collapse_and_expand in options then
    begin
      a := doc.CreateAttribute('moAllowManualCollapseAndExpand');
      a.TextContent := '1';
      opt.Attributes.SetNamedItem(a);
    end;

    if mo_manual_expand_collapse in options then
    begin
      a := doc.CreateAttribute('moManualExpandCollapse');
      a.TextContent := '1';
      opt.Attributes.SetNamedItem(a);
    end;

    if mo_always_hide_children in options then
    begin
      a := doc.CreateAttribute('moAlwaysHideChildren');
      a.TextContent := '1';
      opt.Attributes.SetNamedItem(a);
    end;
  end;

  if drop_down_linked then
  begin
    ddl := cheat_entry.AppendChild(doc.CreateElement('DropDownListLink'));
    ddl.TextContent := drop_down_linked_memrec;
  end
  else
  if drop_down_list.Count > 0 then
  begin
    ddl := cheat_entry.AppendChild(doc.CreateElement('DropDownList'));
    ddl.TextContent := drop_down_list.Text;

    if drop_down_description_only then
    begin
      a := doc.CreateAttribute('DescriptionOnly');
      a.TextContent := '1';
      ddl.Attributes.SetNamedItem(a);
    end;

    if drop_down_read_only then
    begin
      a := doc.CreateAttribute('ReadOnly');
      a.TextContent := '1';
      ddl.Attributes.SetNamedItem(a);
    end;

    if display_as_drop_down_list_item then
    begin
      a := doc.CreateAttribute('DisplayValueAsItem');
      a.TextContent := '1';
      ddl.Attributes.SetNamedItem(a);
    end;
  end;

  if (Value <> '??') and (ssCtrl in GetKeyShiftState) then
  begin
    laststate := cheat_entry.AppendChild(doc.CreateElement('LastState'));
    if VarType <> vt_auto_assembler then
    begin
      a := doc.CreateAttribute('RealAddress');
      a.TextContent := IntToHex(get_real_address, 8);
      laststate.Attributes.SetNamedItem(a);

      if VarType <> vtString then
      begin
        a := doc.CreateAttribute('Value');
        a.TextContent := Value;
        laststate.Attributes.SetNamedItem(a);
      end;
    end;

    if (laststate <> nil) and Active then
    begin
      a := doc.CreateAttribute('Activated');
      a.TextContent := '1';
      laststate.Attributes.SetNamedItem(a);
    end;
  end;

  if show_as_hex then
    cheat_entry.AppendChild(doc.CreateElement('ShowAsHex')).TextContent := '1';

  if f_show_as_signed_override then
  begin
    if f_show_as_signed then
      cheat_entry.AppendChild(doc.CreateElement('ShowAsSigned')).TextContent := '1'
    else
      cheat_entry.AppendChild(doc.CreateElement('ShowAsSigned')).TextContent := '0';
  end;

  if (fcolor <> clWindowText) and (fcolor <> Graphics.clDefault) then
    cheat_entry.AppendChild(doc.CreateElement('Color')).TextContent := inttohex(fcolor, 6);

  if fis_group_header then
  begin
    cheat_entry.AppendChild(doc.CreateElement('GroupHeader')).TextContent := '1';
    if fis_address_group_header then address_and_offsets;
  end
  else
  begin
    cheat_entry.AppendChild(doc.CreateElement('VariableType')).TextContent :=
      variable_type_to_string(vartype);
    case VarType of
      vt_custom:
      begin
        cheat_entry.AppendChild(doc.CreateElement('CustomType')).TextContent := custom_type_name;
      end;

      vt_binary:
      begin
        cheat_entry.AppendChild(doc.CreateElement('BitStart')).TextContent :=
          IntToStr(extra.bit_data.Bit);
        cheat_entry.AppendChild(doc.CreateElement('BitLength')).TextContent :=
          IntToStr(extra.bit_data.BitLength);
        cheat_entry.AppendChild(doc.CreateElement('ShowAsBinary')).TextContent :=
          BoolToStr(extra.bit_data.showasbinary, '1', '0');
      end;

      vtString:
      begin
        cheat_entry.AppendChild(doc.CreateElement('Length')).TextContent :=
          IntToStr(extra.stringData.length);
        cheat_entry.AppendChild(doc.CreateElement('Unicode')).TextContent :=
          BoolToStr(extra.stringData.unicode, '1', '0');
        cheat_entry.AppendChild(doc.CreateElement('CodePage')).TextContent :=
          BoolToStr(extra.stringData.codepage, '1', '0');
        cheat_entry.AppendChild(doc.CreateElement('ZeroTerminate')).TextContent :=
          BoolToStr(extra.stringData.zero_terminate, '1', '0');

      end;

      vt_byte_array:
      begin
        cheat_entry.AppendChild(doc.CreateElement('ByteLength')).TextContent :=
          IntToStr(extra.byteData.bytelength);
      end;

      vt_auto_assembler:
      begin
        n := cheat_entry.AppendChild(doc.CreateElement('AssemblerScript'));
        if fAsync then
        begin
          a := doc.CreateAttribute('Async');
          a.TextContent := '1';
          n.Attributes.SetNamedItem(a);
        end;

        n.TextContent := auto_assembler_data.script.Text;
      end;
    end;

    if VarType <> vt_auto_assembler then address_and_offsets;
  end;

  if hotkey_count > 0 then
  begin
    hks := cheat_entry.AppendChild(doc.CreateElement('Hotkeys'));
    for i := 0 to hotkey_count - 1 do
    begin
      hk := hks.AppendChild(doc.CreateElement('Hotkey'));
      hk.AppendChild(doc.CreateElement('Action')).TextContent :=
        mem_rec_hotkey_action_to_text(hotkey[i].action);

      if not hotkey[i].Active then
      begin
        a := doc.CreateAttribute('Active');
        a.TextContent := '0';
        hk.Attributes.SetNamedItem(a);
      end;

      if hotkey[i].only_while_down then
      begin
        a := doc.CreateAttribute('OnlyWhileDown');
        a.TextContent := '1';
        hk.Attributes.SetNamedItem(a);
      end;

      hkkc := hk.AppendChild(doc.createElement('Keys'));
      j := 0;
      while (j < 5) and (hotkey[i].keys[j] <> 0) do
      begin
        hkkc.appendchild(doc.createElement('Key')).TextContent := IntToStr(hotkey[i].keys[j]);
        Inc(j);
      end;

      if hotkey[i].Value <> '' then
        hk.AppendChild(doc.CreateElement('Value')).TextContent := hotkey[i].Value;

      if hotkey[i].description <> '' then
        hk.AppendChild(doc.CreateElement('Description')).TextContent := hotkey[i].description;

      if hotkey[i].id >= 0 then
        hk.AppendChild(doc.CreateElement('ID')).TextContent := IntToStr(hotkey[i].id);

      if hotkey[i].activate_sound <> '' then
      begin
        soundentry := hk.AppendChild(doc.CreateElement('ActivateSound'));
        ;
        soundentry.TextContent := hotkey[i].activate_sound;

        if hotkey[i].activate_sound_flag <> hks_play_sound then
        begin
          a := doc.CreateAttribute('TTS');
          if hotkey[i].activate_sound_flag = hks_speak_text_english then
            a.TextContent := 'EN'
          else
            a.TextContent := '';

          soundentry.Attributes.SetNamedItem(a);
        end;

      end;

      if hotkey[i].deactivate_sound <> '' then
      begin
        soundentry := hk.AppendChild(doc.CreateElement('DeactivateSound'));
        soundentry.TextContent := hotkey[i].deactivate_sound;

        if hotkey[i].deactivate_sound_flag <> hks_play_sound then
        begin
          a := doc.CreateAttribute('TTS');
          if hotkey[i].deactivate_sound_flag = hks_speak_text_english then
            a.TextContent := 'EN'
          else
            a.TextContent := '';

          soundentry.Attributes.SetNamedItem(a);
        end;
      end;

    end;

  end;

  if treenode.HasChildren then
  begin
    cheat_entries := doc.CreateElement('CheatEntries');
    tn := treenode.GetFirstChild;
    while tn <> nil do
    begin
      t_memory_record(tn.Data).getXMLNode(cheat_entries, False);
      tn := tn.GetNextSibling;
    end;

    cheat_entry.AppendChild(cheat_entries);
  end;

  node.AppendChild(cheat_entry);
  {$ENDIF}
end;

procedure t_memory_record.refresh;
begin
  {$IFNDEF jni}
  treenode.Update;
  {$ENDIF}
end;

procedure t_memory_record.set_show_as_signed(state: boolean);
begin
  f_show_as_signed_override := True;
  f_show_as_signed := state;
  refresh;
end;

function t_memory_record.get_show_as_signed: boolean;
begin
  {$IFNDEF jni}
  if f_show_as_signed_override then
    Result := f_show_as_signed
  else
    Result := form_settings.cb_show_as_signed.Checked;
  {$ELSE}
    result:=false;
  {$ENDIF}
end;

function t_memory_record.is_being_edited: boolean;
begin
  Result := (editcount > 0);
end;

procedure t_memory_record.beginEdit;
begin
  Inc(editcount);
end;

procedure t_memory_record.endEdit;
begin
  if editcount > 0 then
    Dec(editcount);
end;

function t_memory_record.get_pointer_offset(index: integer): t_memrec_offset;
begin
  if (index >= 0) and (index < length(fpointeroffsets)) then
    Result := fpointeroffsets[index]
  else
    Result := nil;
end;

procedure t_memory_record.set_offset_count(c: integer);
var
  oldc: integer;
  i: integer;
begin
  oldc := offset_count;

  for i := oldc - 1 downto c do
    FreeAndNil(fpointeroffsets[i]);

  setlength(fpointeroffsets, c);
  for i := oldc to c - 1 do
    fpointeroffsets[i] := t_memrec_offset.Create(self);
end;

function t_memory_record.get_offset_count: integer;
begin
  Result := length(fpointeroffsets);
end;

function t_memory_record.is_pointer: boolean;
begin
  Result := offset_count > 0;
end;

function t_memory_record.is_offset: boolean;
begin
  Result := f_is_offset;
end;

function t_memory_record.has_hotkeys: boolean;
begin
  Result := hotkey_count > 0;
end;

function t_memory_record.remove_hotkey(hk: t_memory_record_hotkey): boolean;
begin
  hk.Free;
  Result := True;
end;

function t_memory_record.getIndex: integer;
begin
  {$IFNDEF jni}
  Result := treenode.AbsoluteIndex;
  {$ENDIF}
end;

procedure t_memory_record.setID(i: integer);
{$IFNDEF jni}
var
  a: TAddresslist;
{$ENDIF}
begin
  {$IFNDEF jni}
  if i <> fid then
  begin

    a := TAddresslist(fOwner);

    if a.get_record_with_id(i) <> nil then
      fid := a.get_unique_memrec_id
    else
      fid := i;
  end;
  {$ENDIF}
end;

function t_memory_record.getuniquehotkeyid: integer;
var
  i: integer;
  isunique: boolean;
begin
  Result := 0;
  for Result := 0 to maxint - 1 do
  begin
    isunique := True;
    for i := 0 to hotkey_count - 1 do
      if hotkey[i].id = Result then
      begin
        isunique := False;
        break;
      end;

    if isunique then break;
  end;
end;

function t_memory_record.add_hotkey(keys: t_key_combo; action: t_memrec_hotkey_action;
  Value, description: string; only_while_down: boolean = False): t_memory_record_hotkey;
var
  hk: t_memory_record_hotkey;
begin
  hk := t_memory_record_hotkey.Create(self);

  hk.fid := getuniquehotkeyid;
  hk.keys := keys;
  hk.action := action;
  hk.Value := Value;
  hk.fdescription := description;
  hk.f_only_while_down := only_while_down;
  hk.register_keys;

  Result := hk;
end;

procedure t_memory_record.increase_value(Value: string);
var
  oldvalue: qword;
  oldvaluedouble: double;
  increase_value: qword;
  increasevaluedouble: double;
begin
  if VarType in [vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double, vt_custom] then
  begin
    try
      if show_as_hex then
      begin
        oldvalue := str_to_q_word_ex('$' + getvalue);
        increase_value := str_to_q_word_ex('$' + Value);
        setvalue(IntTohex(oldvalue + increase_value, 1));
      end
      else
      begin
        if (VarType in [vt_single, vt_double]) or ((VarType = vt_custom) and
          (customtype <> nil) and customtype.script_uses_float) then
        begin
          oldvaluedouble := StrToFloat(getValue);
          increasevalueDouble := str_to_float_ex(Value);
          setvalue(FloatToStr(oldvaluedouble + increasevalueDouble));
        end
        else
        begin
          if (VarType = vt_custom) and (customtype.script_uses_string) then exit;
          oldvalue := str_to_q_word_ex(getvalue);
          increase_value := str_to_q_word_ex(Value);
          setvalue(IntToStr(oldvalue + increase_value));
        end;
      end;
    except

    end;
  end;
end;

procedure t_memory_record.decrease_value(Value: string);
var
  oldvalue: qword;
  oldvaluedouble: double;
  decrease_value: qword;
  decreasevaluedouble: double;
begin
  if VarType in [vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double, vt_custom] then
  begin
    try
      if show_as_hex then
      begin
        oldvalue := str_to_q_word_ex('$' + getvalue);
        decrease_value := str_to_q_word_ex('$' + Value);
        setvalue(IntTohex(oldvalue - decrease_value, 1));
      end
      else
      begin
        if (VarType in [vt_single, vt_double]) or ((VarType = vt_custom) and
          (customtype <> nil) and customtype.script_uses_float) then
        begin
          oldvaluedouble := StrToFloat(getValue);
          decreasevalueDouble := str_to_float_ex(Value);
          setvalue(FloatToStr(oldvaluedouble - decreasevalueDouble));
        end
        else
        begin
          if (VarType = vt_custom) and (customtype.script_uses_string) then exit;
          oldvalue := str_to_q_word_ex(getvalue);
          decrease_value := str_to_q_word_ex(Value);
          setvalue(IntToStr(oldvalue - decrease_value));
        end;
      end;
    except

    end;
  end;
end;

procedure t_memory_record.disablewithoutexecute;
begin
  {$IFNDEF jni}
  factive := False;
  set_visible_children_state;
  treenode.Update;
  {$ENDIF}
end;

procedure t_memory_record.do_hotkey_disable(hk: t_memory_record_hotkey);
begin
  if (hk <> nil) and (hk.owner = self) and (hk.only_while_down) then
  begin
    try
      case hk.Action of
        mrh_activate, mrh_toggle_activation, mrh_toggle_activation_allow_increase,
        mrh_toggle_activation_allow_decrease: active := False;
        mrh_set_value: setvalue(hk.f_value_at_activation);
      end;

    except
    end;
  end;
end;

procedure t_memory_record.do_hotkey(hk: t_memory_record_hotkey);
var
  oldstate: boolean;
begin
  if (hk <> nil) and (hk.owner = self) and ((not hk.only_while_down) or
    (hk.only_while_down and (not hk.down))) then
  begin
    try
      case hk.action of
        mrh_toggle_activation:
        begin
          if (VarType = vt_auto_assembler) then
            f_script_hot_key := hk;

          active := not active;

          if (VarType <> vt_auto_assembler) then
          begin
            if active then
              hk.play_activate_sound
            else
              hk.play_deactivate_sound;
          end;
        end;

        mrh_set_value:
        begin
          if not hk.down then
            hk.f_value_at_activation := GetValue;

          SetValue(hk.Value);

          hk.play_activate_sound;
        end;

        mrh_increase_value:
        begin
          increase_value(hk.Value);
          hk.play_activate_sound;
        end;

        mrh_decrease_value:
        begin
          decrease_value(hk.Value);
          hk.play_activate_sound;
        end;

        mrh_toggle_activation_allow_decrease:
        begin
          if (VarType = vt_auto_assembler) then
            f_script_hot_key := hk;

          allow_decrease := True;
          active := not active;

          if (VarType <> vt_auto_assembler) then
          begin
            if active then
              hk.play_activate_sound
            else
              hk.play_deactivate_sound;
          end;
        end;

        mrh_toggle_activation_allow_increase:
        begin
          if (VarType = vt_auto_assembler) then
            f_script_hot_key := hk;

          allow_increase := True;
          active := not active;

          if (VarType <> vt_auto_assembler) then
          begin
            if active then
              hk.play_activate_sound
            else
              hk.play_deactivate_sound;
          end;

        end;

        mrh_activate:
        begin
          if (VarType = vt_auto_assembler) then
            f_script_hot_key := hk;

          active := True;
          if (VarType <> vt_auto_assembler) and active then
            hk.play_activate_sound;
        end;

        mrh_deactivate:
        begin
          if (VarType = vt_auto_assembler) then
            f_script_hot_key := hk;

          active := False;
          if (VarType <> vt_auto_assembler) and (not active) then
            hk.play_deactivate_sound;
        end;

      end;
    except

    end;
  end;

  {$IFNDEF jni}
  treenode.update;
  {$ENDIF}
end;

procedure t_memory_record.set_allow_decrease(state: boolean);
begin
  f_allow_decrease := state;
  if state then
    f_allow_increase := False;

  {$IFNDEF jni}
  treenode.update;
  {$ENDIF}
end;

procedure t_memory_record.set_allow_increase(state: boolean);
begin
  f_allow_increase := state;
  if state then
    f_allow_decrease := False;

  {$IFNDEF jni}
  treenode.update;
  {$ENDIF}
end;

function t_memory_record.is_processing: boolean;
begin
  Result := processing_thread <> nil;
end;

function t_memory_record.get_processing_time: qword;
begin
  if is_processing then
    Result := GetTickCount64 - processing_time_start
  else
    Result := 0;
end;

function t_memory_record.has_mouse_over: boolean;
begin
  Result := taddresslist(fowner).mouse_highlighted_record = self;
end;

procedure t_memory_record.processing_done;
var
  i: integer;
begin
  if not fActive then
  begin

    allow_decrease := False;
    allow_increase := False;
  end;

  if processing_thread <> nil then
    FreeAndNil(processing_thread);

  {$IFNDEF jni}
  treenode.update;
  {$ENDIF}

  {$IFNDEF jni}
  if active and (mo_activate_children_as_well in options) then
  begin

    for i := 0 to treenode.Count - 1 do
      t_memory_record(treenode[i].Data).setActive(True);
  end;

  {$ENDIF}

  {$ifndef jni}
  LUA_functioncall('onMemRecPostExecute', [self, wantedstate, fActive = wantedstate]);
  {$endif}

  if wantedstate and assigned(fonactivate) then fonactivate(self, False, factive);
  if not wantedstate and assigned(fondeactivate) then fondeactivate(self, False, factive);

  set_visible_children_state;

  if f_script_hot_key <> nil then
  begin

    if active then
      f_script_hot_key.play_activate_sound
    else
      f_script_hot_key.play_deactivate_sound;

    f_script_hot_key := nil;
  end;
end;

procedure t_memory_record.setActive(state: boolean);
var
  f: string;
  i: integer;

  p: boolean;
begin
  {$ifdef windows}
  if state and aprilfools then decrease_cheat_e_coin_count;
  {$endif}

  if state = fActive then exit;
  if processing_thread <> nil then exit;

  {$ifndef jni}
  LUA_functioncall('onMemRecPreExecute', [self, state]);
  {$endif}

  if state then
  begin
    if assigned(fonactivate) then
      if not fonactivate(self, True, fActive) then exit;
  end
  else
  begin
    if assigned(fondeactivate) then
      if not fondeactivate(self, True, fActive) then exit;
  end;

  wantedstate := state;

  if (not state) and (mo_deactivate_children_as_well in options) then
  begin

    for i := 0 to treenode.Count - 1 do
      t_memory_record(treenode[i].Data).setActive(False);

    if async then
      processing_time_start := gettickcount64;

    for i := 0 to treenode.Count - 1 do
    begin
      while t_memory_record(treenode[i].Data).is_processing do
      begin
        if async then
        begin
          processing_thread := t_memory_record_processing_thread(1);
          application.ProcessMessages;
        end;
        CheckSynchronize(100);

        Taddresslist(fOwner).Repaint;
      end;
    end;

    processing_thread := nil;
  end;

  if not fis_group_header then
  begin
    if self.VarType = vt_auto_assembler then
    begin
      {$IFNDEF jni}

      if (state) and (auto_assembler_data.disableinfo <> nil) then
        FreeAndNil(auto_assembler_data.disableinfo);

      if auto_assembler_data.disableinfo = nil then
        auto_assembler_data.disableinfo := t_disable_info.Create;

      auto_assembler_data.disableinfo.ccodesymbols.Name :=
        'Memoryrecord ' + IntToStr(id) + ':' + Description;

      if async then
      begin

        processing_time_start := gettickcount64;
        processing_thread := t_memory_record_processing_thread.Create(self, state);
        treenode.update;
        exit;
      end
      else
      begin
        try

          if auto_assemble(auto_assembler_data.script, False, state, False,
            False, auto_assembler_data.disableinfo, self) then
          begin
            fActive := state;
            if (auto_assembler_data.disableinfo.registeredsymbols.Count > 0) or
              (auto_assembler_data.disableinfo.ccodesymbols.Count > 0) then
              TAddresslist(fOwner).reinterpret_addresses;

            auto_assembler_data.last_execution_failed := False;
          end
          else
          begin
            auto_assembler_data.last_execution_failed := True;
            auto_assembler_data.last_execution_failed_reason := rsUnknown;
          end;
        except

          on e: Exception do
          begin
            auto_assembler_data.last_execution_failed := True;
            auto_assembler_data.last_execution_failed_reason := e.message;
          end;
        end;
      end;
      {$ENDIF}

    end
    else
    begin

      if state then
      begin

        f := GetValue;

        try

          SetValue(f);

        except

          fActive := False;
          beep;
          exit;
        end;

        frozen_value := f;
      end;

      fActive := state;
    end;

  end else
    fActive := state;

  processing_done;
end;

procedure t_memory_record.setDescription(d: string);
begin
  TAddresslist(fowner).memrec_description_change(self, fdescription, d);
  fdescription := d;
end;

procedure t_memory_record.setVisible(state: boolean);
begin
  fVisible := state;
  {$IFNDEF jni}
  if treenode <> nil then
    treenode.update;
  {$ENDIF}
end;

procedure t_memory_record.set_show_as_hex(state: boolean);
var
  x: QWord;
begin
  if Active and (fvartype in [vt_byte..vt_double]) then
  begin

    if state <> f_show_as_hex then
    begin
      try

        if f_show_as_hex then
        begin

          x := str_to_q_word_ex('$' + frozen_value);
          frozen_value := IntToStr(x);
        end
        else
        begin

          x := str_to_q_word_ex(frozen_value);
          frozen_value := IntToHex(x, 1);
        end;

      except
        exit;
      end;
    end;

  end;

  f_show_as_hex := state;
  {$IFNDEF jni}
  if treenode <> nil then
    treenode.Update;
  {$ENDIF}
end;

function t_memory_record.getByteSize: integer;
begin
  Result := 0;
  case VarType of
    vt_byte: Result := 1;
    vt_word: Result := 2;
    vt_dword: Result := 4;
    vt_single: Result := 4;
    vt_double: Result := 8;
    vtQword: Result := 8;
    vtString:
    begin
      Result := Extra.stringData.length;
      if extra.stringData.unicode then Result := Result * 2;
    end;

    vt_byte_array: Result := extra.byteData.bytelength;
    vt_binary: Result := 1 + (extra.bit_data.Bit + extra.bit_data.bitlength div 8);
    vt_custom:
    begin
      if customtype <> nil then
        Result := customtype.bytesize;
    end;
  end;
end;

procedure t_memory_record.refresh_custom_type;
begin
  if vartype = vt_custom then
    f_custom_type := get_custom_type_from_name(f_custom_type_name);
end;

function t_memory_record.parse_address_string(s: string; out address: ptruint): boolean;
var
  err: boolean;
  relative: boolean;
  parent_mr: t_memory_record;
begin
  Result := False;

  address := symhandler.get_address_from_name(s, False, err);
  Result := not err;
  if Result then
  begin
    s := trim(s);
    if hasparent and ((s <> '') and (s[1] in ['+', '-'])) then
    begin

      parent_mr := parent;
      while ((parent_mr.interpretableaddress = '') or (parent_mr.interpretableaddress = '0')) and
        parent_mr.hasParent do parent_mr := parent_mr.parent;

      if not ((parent_mr.interpretableaddress = '') or (parent_mr.interpretableaddress = '0')) then
        address := parent_mr.real_address + address;
    end;
  end;
end;

function t_memory_record.reinterpret_address(forceremovalofoldaddress: boolean = False): boolean;
var
  a: ptrUint;
  s: string;
  i: integer;
begin
  if forceremovalofoldaddress then
  begin
    real_address := 0;
    baseaddress := 0;
  end;

  a := symhandler.get_address_from_name(interpretableaddress, False, couldnotinterpretaddress);
  Result := not couldnotinterpretaddress;

  if Result then
  begin
    s := trim(interpretableaddress);
    f_is_offset := (s <> '') and (s[1] in ['+', '-']);
    baseaddress := a;
  end;

  for i := 0 to offset_count - 1 do
  begin
    if offsets[i].unparsed then
      offsets[i].offset_text := offsets[i].offset_text;

    if offsets[i].invalid or offsets[i].only_update_with_reinterpret then
      offsets[i].forced := True;
  end;

  get_real_address;

  for i := 0 to Count - 1 do
    Child[i].reinterpret_address(forceremovalofoldaddress);
end;

procedure t_memory_record.apply_freeze;
var
  oldvalue, newvalue: string;
  olddecimalvalue, newdecimalvalue: qword;
  oldfloatvalue, newfloatvalue: double;
begin
  if (not fis_group_header) and active and (VarType <> vt_auto_assembler) then
  begin
    try

      if allow_increase or allow_decrease then
      begin

        oldvalue := frozen_value;
        newvalue := GetValue;
        if show_as_hex or (VarType in [vt_byte..vtQword, vt_custom]) then
        begin

          if show_as_hex then
          begin
            newdecimalvalue := str_to_q_word_ex('$' + newvalue);
            olddecimalvalue := str_to_q_word_ex('$' + oldvalue);
          end
          else
          begin
            newdecimalvalue := str_to_q_word_ex(newvalue);
            olddecimalvalue := str_to_q_word_ex(oldvalue);
          end;

          if (allow_increase and show_as_signed and
            (int64(newdecimalvalue) > int64(olddecimalvalue))) or
            (allow_increase and (not show_as_signed) and (newdecimalvalue > olddecimalvalue)) or
            (allow_decrease and (show_as_signed) and
            (int64(newdecimalvalue) < int64(olddecimalvalue))) or
            (allow_decrease and (not show_as_signed) and (newdecimalvalue < olddecimalvalue)) then
            frozen_value := newvalue;

        end
        else
        if Vartype in [vt_single, vt_double] then
        begin

          oldfloatvalue := strtofloat(oldvalue);
          newfloatvalue := strtofloat(newvalue);

          if (allow_increase and (newfloatvalue > oldfloatvalue)) or
            (allow_decrease and (newfloatvalue < oldfloatvalue)) then
            frozen_value := newvalue;

        end;

        try
          setValue(frozen_value, True);
        except

          frozen_value := oldvalue;
        end;
      end
      else
        setValue(frozen_value, True);
    except
    end;
  end;
end;

function t_memory_record.get_address_string: string;
begin
  get_real_address;

  if is_pointer then
  begin
    if unreadable_pointer then
      Result := rs_pqqqqqqqq
    else
      Result := rsP + inttohex(real_address, 8);
  end else
  begin
    if (real_address = 0) and (couldnotinterpretaddress) then
      Result := '(' + interpretableaddress + ')'
    else
      Result := inttohex(real_address, 8);
  end;
end;

function t_memory_record.BinaryToString(b: pbytearray; bufsize: integer): string;
var
  temp, mask: qword;
begin
  temp := 0;

  if bufsize > 8 then bufsize := 8;

  CopyMemory(@temp, b, bufsize);

  temp := temp shr extra.bit_data.Bit;
  mask := qword($ffffffffffffffff) shl extra.bit_data.bitlength;

  temp := temp and (not mask);

  if not extra.bit_data.showasbinary then
    Result := IntToStr(temp)
  else
    Result := IntToBin(temp);
end;

function t_memory_record.get_display_value: string;
var
  i: integer;
  c: integer;
  found: boolean;
  has_not_found_result: boolean;
  notfoundresult: string;
begin
  Result := getValue;
  if assigned(f_on_get_display_value) and f_on_get_display_value(self, Result) then exit;

  c := DropDowncount;

  if get_display_as_drop_down_list_item and (c > 0) then
  begin
    notfoundresult := '';
    found := False;
    has_not_found_result := False;

    for i := 0 to c - 1 do
    begin
      if drop_down_read_only and drop_down_description_only and
        display_as_drop_down_list_item and (drop_down_value[i] = '*') then
      begin
        has_not_found_result := True;
        notfoundresult := drop_down_description[i];
      end;

      if uppercase(utf8toansi(drop_down_value[i])) = uppercase(Result) then
      begin
        found := True;
        if get_drop_down_description_only then
          Result := utf8toansi(drop_down_description[i])
        else
          Result := Result + ' : ' + utf8toansi(drop_down_description[i]);
      end;

    end;

    if (not found) and drop_down_read_only and drop_down_description_only and
      display_as_drop_down_list_item and has_not_found_result then
      Result := notfoundresult;
  end;
end;

function t_memory_record.GetValue: string;
var
  br: PtrUInt;
  bufsize: integer;
  buf: pointer;
  pb: pbyte absolute buf;
  pba: pbytearray absolute buf;
  pw: pword absolute buf;
  pdw: pdword absolute buf;
  ps: psingle absolute buf;
  pd: pdouble absolute buf;
  pqw: PQWord absolute buf;

  wc: pwidechar absolute buf;
  c: pchar absolute buf;

  i: integer;
  e: boolean;

  f: single;
begin

  Result := '';
  if fis_group_header then exit;

  bufsize := getbytesize;
  if bufsize = 0 then exit;

  if vartype = vtString then
  begin
    Inc(bufsize);
    if Extra.stringData.unicode then
      Inc(bufsize);
  end;

  getmem(buf, bufsize);

  get_real_address;

  if ReadProcessMemory(processhandle, pointer(real_address), buf, bufsize, br) then
  begin
    f_is_readable_address := True;

    case vartype of
      vt_custom:
      begin
        if f_custom_type <> nil then
        begin
          if f_custom_type.script_uses_string then
          begin
            Result := f_custom_type.convert_data_to_string(buf, real_address);
          end
          else
          if f_custom_type.script_uses_float then
          begin
            if show_as_hex then
            begin
              f := f_custom_type.convert_data_to_float(buf, real_address);
              Result := inttohex(pdword(@f)^, 8);
            end
            else
              Result := FloatToStr(f_custom_type.convert_data_to_float(buf, real_address));
          end
          else
          if show_as_hex then Result :=
              inttohex(f_custom_type.convert_data_to_integer(buf, real_address), 8)
          else if show_as_signed then
            Result := IntToStr(integer(f_custom_type.convert_data_to_integer(buf, real_address)))
          else
            Result := IntToStr(dword(f_custom_type.convert_data_to_integer(buf, real_address)));
        end
        else
          Result := rsError;
      end;

      vt_byte: if show_as_hex then Result := inttohex(pb^, 2)
        else if show_as_signed then Result := IntToStr(shortint(pb^))
        else
          Result := IntToStr(pb^);
      vt_word: if show_as_hex then Result := inttohex(pw^, 4)
        else if show_as_signed then Result := IntToStr(smallint(pw^))
        else
          Result := IntToStr(pw^);
      vt_dword: if show_as_hex then Result := inttohex(pdw^, 8)
        else if show_as_signed then Result := IntToStr(integer(pdw^))
        else
          Result := IntToStr(pdw^);
      vtQWord: if show_as_hex then Result := inttohex(pqw^, 16)
        else if show_as_signed then Result := IntToStr(int64(pqw^))
        else
          Result := IntToStr(pqw^);
      vt_single: if show_as_hex then Result := inttohex(pdw^, 8)
        else
          Result := FloatToStr(ps^);
      vt_double: if show_as_hex then Result := inttohex(pqw^, 16)
        else
          Result := FloatToStr(pd^);
      vt_binary: Result := BinaryToString(buf, bufsize);

      vtString:
      begin
        pba[bufsize - 1] := 0;
        if Extra.stringData.unicode then
        begin
          pba[bufsize - 2] := 0;
          Result := UTF16ToUTF8(wc);
        end
        else
        if Extra.stringData.codepage then
        begin
          Result := WinCPToUTF8(c);
        end
        else
          Result := c;
      end;

      vt_byte_array:
      begin
        for i := 0 to bufsize - 1 do
          if show_as_hex then
            Result := Result + inttohex(pba[i], 2) + ' '
          else
            Result := Result + IntToStr(pba[i]) + ' ';

        if Result <> '' then
          Result := copy(Result, 1, length(Result) - 1);
      end;

    end;
  end
  else
  begin
    Result := '??';
    f_is_readable_address := False;

    if (baseaddress <> 0) then
    begin
      baseaddress := symhandler.get_address_from_name(interpretableaddress, False, e);
      if e then
        BaseAddress := 0;
    end;
  end;

  freememandnil(buf);

  if assigned(f_on_value_changed) and (Result <> last_seen_value) then
    f_on_value_changed(self, last_seen_value, Result);

  last_seen_value := Result;
end;

function t_memory_record.canUndo: boolean;
begin
  Result := undo_value <> '';
end;

procedure t_memory_record.undo_set_value;
begin
  if canUndo then
  begin
    try
      setvalue(undo_value, False);
    except
    end;
  end;
end;

procedure t_memory_record.SetValue(v: string);
begin
  SetValue(v, False);
end;

procedure t_memory_record.SetValue(v: string; is_freezer: boolean);
var
  buf: pointer;
  bufsize: integer;
  x: PtrUInt;
  i: integer;
  pb: pbyte absolute buf;
  pba: pbytearray absolute buf;
  pw: pword absolute buf;
  pdw: pdword absolute buf;
  ps: psingle absolute buf;
  pd: pdouble absolute buf;
  pqw: PQWord absolute buf;
  li: PLongInt absolute buf;
  li64: PQWord absolute buf;

  wc: pwidechar absolute buf;
  c: pchar absolute buf;
  originalprotection: dword;

  v64: qword;

  bts: TBytes;
  mask: qword;
  temp: qword;
  temps: string;

  tempsw: widestring;
  tempsa: ansistring;

  mr: t_memory_record;

  unparsedvalue, parsedvalue: string;
  check: boolean;

  oldluatop: integer;
  vpe: boolean = False;

  setvaluescript: TStringList;

  uses_math: boolean;
  last_brace_open: integer;
  f: single;

  newundovalue: string;

  suspended: boolean;
begin

  unparsedvalue := v;

  if vartype <> vtString then
  begin
    v := trim(v);

    {$IFNDEF jni}

    if vartype in [vt_byte..vt_double, vt_custom] then
    begin

      uses_math := False;

      if (length(v) > 1) and (v[1] <> '[') then
      begin
        last_brace_open := 0;
        parsedvalue := '';
        i := 1;
        while i <= length(v) do
        begin
          case v[i] of
            '(':
            begin
              if last_brace_open > 0 then uses_math := True;

              last_brace_open := i;
            end;

            ')':
            begin
              if last_brace_open > 0 then
              begin
                temps := copy(v, last_brace_open + 1, i - last_brace_open - 1);

                mr := TAddresslist(fOwner).get_record_with_description(temps);
                if mr <> nil then
                begin

                  temps := mr.getValue;
                  if mr.show_as_hex then
                  begin
                    if not show_as_hex then
                      temps := '0x' + temps;

                    if VarType in [vt_single, vt_double, vt_custom] then
                    begin
                      if (vartype <> vt_custom) or (f_custom_type.script_uses_float) then
                      begin

                        try
                          v64 := strtoint64(temps);
                          buf := @v64;

                          if vartype in [vt_single, vt_custom] then
                            temps := FloatToStr(ps^)
                          else
                            temps := FloatToStr(pd^);
                        except

                        end;
                      end;
                    end;
                  end;

                  v := copy(v, 1, last_brace_open - 1) + temps + copy(v, i + 1);
                  i := last_brace_open + length(temps);
                  last_brace_open := 0;
                  continue;
                end
                else
                  uses_math := True;

                last_brace_open := 0;
              end else
                uses_math := True;
            end;

            '-', '+', '/', '*': if i > 1 then uses_math := True;

          end;
          Inc(i);
        end;

        if uses_math then
          v := '[' + v + ']';
      end;
    end
    else
    begin

      if (length(v) > 2) and (v[1] = '(') and (v[length(v)] = ')') then
      begin

        temps := copy(v, 2, length(v) - 2);

        mr := TAddresslist(fOwner).get_record_with_description(temps);
        if mr <> nil then
          v := mr.GetValue;

      end;
    end;
    {$ENDIF}
  end;

  if (not is_freezer) then
    newundovalue := GetValue;

  real_address := get_real_address;

  {$IFNDEF jni}
  if (not is_freezer) and (mo_recursive_set_value in options) then
  begin
    for i := 0 to treenode.Count - 1 do
    begin
      try
        t_memory_record(treenode[i].Data).SetValue(v);
      except

      end;
    end;
  end;
  {$ENDIF}

  if fis_group_header then exit;

  currentValue := (v);

  if f_show_as_hex and (not (vartype in [vt_single, vt_double, vt_byte_array, vtString])) then
  begin
    if length(currentvalue) > 0 then
    begin
      currentvalue := trim(currentValue);
      if copy(currentvalue, 1, 3) = '-0x' then
        currentvalue := '-' + copy(currentvalue, 4)
      else
      if copy(currentvalue, 1, 2) = '0x' then
        currentvalue := copy(currentvalue, 3);

      if currentvalue[1] = '-' then
      begin
        currentvalue := '-$' + copy(currentvalue, 2, length(currentvalue));
      end
      else
        currentvalue := '$' + currentvalue;
    end;
  end;

  bufsize := 4 + getbytesize;

  if (vartype = vt_binary) and (bufsize = 3) then bufsize := 4;
  if (vartype = vt_binary) and (bufsize > 4) then bufsize := 8;

  getmem(buf, bufsize + 2);

  suspended := False;
  if system_supports_writable_executable_memory or skip_virtual_protect_ex then
  begin
    vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
      pointer(real_address), bufsize, PAGE_EXECUTE_READWRITE, originalprotection);
  end
  else
  begin
    if (not skip_virtual_protect_ex) and (not iswritable(real_address)) then
    begin

      if processid <> GetCurrentProcessId then
      begin
        ntsuspendProcess(processhandle);
        suspended := True;
      end;

      vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
        pointer(real_address), bufsize, PAGE_READWRITE, originalprotection);
    end;
  end;
  try

    check := ReadProcessMemory(processhandle, pointer(real_address), buf, bufsize, x);
    if vartype in [vt_binary, vt_byte_array] then
      if not check then exit;

    {$IFNDEF jni}
    if (Vartype in [vt_byte..vt_double, vt_custom]) then
    begin

      CurrentValue := trim(CurrentValue);
      if (length(CurrentValue) > 2) and (CurrentValue[1] = '[') and
        (currentValue[length(CurrentValue)] = ']') then
      begin

        oldluatop := lua_gettop(lua_vm);
        setvaluescript := TStringList.Create;

        try
          setvaluescript.Add('local oldvalue=' + getValue);
          setvaluescript.Add('local value=oldvalue');
          setvaluescript.Add('return ' + copy(CurrentValue, 2, length(CurrentValue) - 2));

          if lua_dostring(lua_vm, PChar(setvaluescript.Text)) = 0 then
            currentValue := lua_tostring(lua_vm, -1);
        finally
          lua_settop(lua_vm, oldluatop);

          FreeAndNil(setvaluescript);
        end;
      end;
    end;
    {$ENDIF}

    case VarType of
      vt_custom:
      begin
        if f_custom_type <> nil then
        begin
          if f_custom_type.script_uses_string then
          begin
            f_custom_type.convert_string_to_data(PChar(v), pb, real_address);
          end
          else
          if f_custom_type.script_uses_float then
          begin
            if not f_show_as_hex then
              f_custom_type.convert_float_to_data(str_to_float_ex(currentValue), ps, real_address)
            else
            begin
              v64 := str_to_q_word_ex(currentvalue);
              f_custom_type.convert_float_to_data(psingle(@v64)^, ps, real_address);
            end;
          end
          else
            f_custom_type.convert_integer_to_data(str_to_q_word_ex(currentValue),
              pdw, real_address);

        end;
      end;

      vt_byte: pb^ := str_to_q_word_ex(currentValue);
      vt_word: pw^ := str_to_q_word_ex(currentValue);
      vt_dword: pdw^ := str_to_q_word_ex(currentValue);
      vtQword: pqw^ := str_to_q_word_ex(currentValue);
      vt_single: if (not f_show_as_hex) or (not TryStrToInt('$' + currentvalue, li^)) then
          ps^ := str_to_float_ex(currentValue);

      vt_double: if (not f_show_as_hex) or (not TryStrToQWord('$' + currentvalue, li64^)) then
          pd^ := str_to_float_ex(currentValue);

      vt_binary:
      begin
        if not Extra.bit_data.showasbinary then
          temps := currentValue
        else
          temps := IntToStr(bin_to_int(currentValue));

        temp := str_to_q_word_ex(temps);
        temp := temp shl extra.bit_data.Bit;
        mask := qword($ffffffffffffffff) shl extra.bit_data.BitLength;
        mask := not mask;

        mask := mask shl extra.bit_data.Bit;
        temp := temp and mask;

        case bufsize of
          1: pb^ := (pb^ and (not mask)) or temp;
          2: pw^ := (pw^ and (not mask)) or temp;
          4: pdw^ := (pdw^ and (not mask)) or temp;
          8: pqw^ := (pqw^ and (not mask)) or temp;
        end;
      end;

      vtString:
      begin

        if extra.stringData.length < length(currentValue) then
        begin
          extra.stringData.length := length(currentValue);
          freememandnil(buf);
          bufsize := getbytesize + 2;
          getmem(buf, bufsize);
        end;

        x := bufsize;
        if extra.stringData.unicode then
          x := bufsize div 2;

        tempsw := currentvalue;
        tempsa := currentvalue;

        if extra.stringData.unicode then
        begin
          x := min(x, PtrUInt(length(tempsw)));
          if extra.stringData.zero_terminate then
            Inc(x);

          if length(tempsw) = 0 then
            zeromemory(buf, x * 2)
          else
            CopyMemory(buf, @tempsw[1], x * 2);
        end
        else
        begin
          if extra.stringData.codepage then
            tempsa := UTF8ToWinCP(tempsa);

          x := min(x, PtrUInt(length(tempsa)));
          if extra.stringData.zero_terminate then
            Inc(x);

          if length(tempsa) = 0 then
            zeromemory(buf, x)
          else
            CopyMemory(buf, @tempsa[1], x);
        end;

        if extra.stringData.unicode then
          bufsize := x * 2
        else
          bufsize := x;
      end;

      vt_byte_array:
      begin
        convert_string_to_bytes(currentValue, show_as_hex, bts, True);
        if length(bts) > bufsize then
        begin

          Extra.byteData.bytelength := length(bts);
          bufsize := length(bts);
          freememandnil(buf);
          getmem(buf, bufsize);
          if not ReadProcessMemory(processhandle, pointer(real_address), buf, bufsize, x) then exit;
        end;

        bufsize := min(length(bts), bufsize);
        for i := 0 to bufsize - 1 do
          if bts[i] >= 0 then
            pba[i] := bts[i]
          else
          begin
            if bts[i] = -1 then continue;

            if not show_as_hex then
              raise Exception.Create(rs_mr_nibble_support_is_only_for_hexadecimal_display);

            pba[i] := (((not (bts[i] shr 8)) and $ff) and pba[i]) or (bts[i] and $ff);
          end;
      end;
    end;

    WriteProcessMemory(processhandle, pointer(real_address), buf, bufsize, x);

  finally
    if vpe then
      VirtualProtectEx(processhandle, pointer(real_address), bufsize,
        originalprotection, originalprotection);

    if suspended then
      ntresumeProcess(processhandle);
  end;

  freememandnil(buf);

  frozen_value := unparsedvalue;

  if (not is_freezer) then
  begin
    if (GetValue <> newundovalue) then
      undo_value := newundovalue;

    if assigned(f_on_value_changed_by_user) then
      f_on_value_changed_by_user(self, newundovalue, last_seen_value);
  end;

end;

function t_memory_record.get_base_address: ptrUint;
var
  parent_mr: t_memory_record;
begin
  if f_is_offset and hasParent then
  begin
    parent_mr := parent;
    while ((parent_mr.interpretableaddress = '') or (parent_mr.interpretableaddress = '0')) and
      parent_mr.hasParent do parent_mr := parent_mr.parent;

    if not ((parent_mr.interpretableaddress = '') or (parent_mr.interpretableaddress = '0')) then
      Result := parent_mr.real_address + baseaddress
    else
      Result := BaseAddress;
  end
  else
    Result := BaseAddress;
end;

function t_memory_record.get_real_address: PtrUInt;
var
  check: boolean;
  real_address, realaddress2: PtrUInt;
  i: integer;
  Count: ptruint;
  o: integer;
begin
  real_address := 0;

  if is_pointer then
  begin
    realAddress2 := get_base_address;

    for i := offset_count - 1 downto 0 do
    begin
      check := readprocessmemory(processhandle, pointer(realaddress2), @real_address,
        processhandler.pointersize, Count);
      if check and (Count = processhandler.pointersize) then
      begin
        o := offsets[i].getOffset(real_address);
        if not offsets[i].invalid then
          realaddress2 := real_address + o
        else
        begin
          unreadable_pointer := True;
          self.real_address := 0;
          exit(0);
        end;
      end
      else
      begin
        unreadable_pointer := True;
        self.real_address := 0;
        exit(0);
      end;
    end;

    unreadable_pointer := False;
    Result := realaddress2;
  end
  else
    Result := get_base_address;

  self.real_address := Result;
end;

function t_memory_record.getlinked_drop_down_memrec: t_memory_record;
var
  leng: integer;
begin
  if linked_drop_down_memrec = nil then
  begin
    linked_drop_down_memrec := TAddresslist(fOwner).get_record_with_description(
      f_drop_down_linked_memrec);
    if (linked_drop_down_memrec <> nil) and
      (not linked_drop_down_memrec.getlinked_drop_down_memrec_loop_detected) then
    begin

      leng := length(linked_drop_down_memrec.memrecs_linked_to_me);
      setlength(linked_drop_down_memrec.memrecs_linked_to_me, leng + 1);
      linked_drop_down_memrec.memrecs_linked_to_me[leng] := self;

    end
    else
      linked_drop_down_memrec := nil;
  end;

  Result := linked_drop_down_memrec;
end;

function t_memory_record.getlinked_drop_down_memrec_loop_detected: boolean;
var
  mr_slow, mr_fast: t_memory_record;
begin
  Result := False;

  mr_slow := linked_drop_down_memrec;
  mr_fast := linked_drop_down_memrec;

  while (mr_slow <> nil) and (mr_fast <> nil) and (mr_fast.getlinked_drop_down_memrec <> nil) do
  begin
    mr_slow := mr_slow.getlinked_drop_down_memrec;
    mr_fast := mr_fast.getlinked_drop_down_memrec;
    mr_fast := mr_fast.getlinked_drop_down_memrec;
    if mr_slow = mr_fast then exit(True);
  end;
end;

function mem_rec_hotkey_action_to_text(action: t_memrec_hotkey_action): string;
begin
  Result := '';

  case action of
    mrh_toggle_activation: Result := 'Toggle Activation';
    mrh_toggle_activation_allow_increase: Result := 'Toggle Activation Allow Increase';
    mrh_toggle_activation_allow_decrease: Result := 'Toggle Activation Allow Decrease';
    mrh_activate: Result := 'Activate';
    mrh_deactivate: Result := 'Deactivate';
    mrh_set_value: Result := 'Set Value';
    mrh_increase_value: Result := 'Increase Value';
    mrh_decrease_value: Result := 'Decrease Value';
  end;
end;

function text_to_mem_rec_hotkey_action(Text: string): t_memrec_hotkey_action;
begin

  if Text = 'Toggle Activation' then Result := mrh_toggle_activation
  else
  if Text = 'Toggle Activation Allow Increase' then Result := mrh_toggle_activation_allow_increase
  else
  if Text = 'Toggle Activation Allow Decrease' then Result := mrh_toggle_activation_allow_decrease
  else
  if Text = 'Activate' then Result := mrh_activate
  else
  if Text = 'Deactivate' then Result := mrh_deactivate
  else
  if Text = 'Set Value' then Result := mrh_set_value
  else
  if Text = 'Increase Value' then Result := mrh_increase_value
  else
  if Text = 'Decrease Value' then Result := mrh_decrease_value
  else
    Result := mrh_toggle_activation;
end;

end.
