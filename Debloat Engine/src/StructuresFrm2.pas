unit StructuresFrm2;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows, win32proc,
  {$endif}
  Classes, LCLProc, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls, Math,
  StdCtrls, ComCtrls, Menus, lmessages, byteinterpreter, symbolhandler,
  symbolhandlerstructs, cefuncproc,
  newkernelhandler, frmSelectionlistunit, frmStructuresConfigUnit, registry, Valuechange, DOM,
  XMLRead, XMLWrite, Clipbrd, CustomTypeHandler, strutils, dotnetpipe, DotNetTypes, commonTypeDefs,
  contnrs, cvconst, frmStructuresNewStructureUnit, betterControls, scrollTreeView, Maps;

const
  structureversion = 2;

type
  tdisplay_method = (dt_unsigned_integer, dt_signed_integer, dt_hexadecimal);
  t_struct_operation = (so_add, so_delete, so_sort);

  t_dissected_struct = class;
  t_structelement = class;
  tfrm_structures2 = class;

  t_structure_dissect_override = function(structure: TObject; address: ptruint): boolean of object;
  t_structure_name_lookup = function(var address: ptruint; var Name: string): boolean of object;

  e_structure_exception = class(Exception);

  t_structure_tree_node = class(TTreenode)
  private
    felement: t_structelement;
    isroot: boolean;
    f_structure_form: tfrm_structures2;
    procedure setElement(e: t_structelement);
    function get_child_node_struct: t_dissected_struct;
  public
    property element: t_structelement read felement write setElement;
    property childnodestruct: t_dissected_struct read get_child_node_struct;
    property structure_form: tfrm_structures2 read f_structure_form;
    constructor Create(AnOwner: TTreeNodes); override;
    destructor Destroy; override;
  end;

  t_structelement = class
  private
    fparent: t_dissected_struct;
    foffset: integer;
    fbytesize: integer;
    fname: string;
    fvartype: t_variable_type;
    fbackgroundcolor: TColor;
    f_custom_type: t_custom_type;
    fdisplay_method: tdisplay_method;
    fchildstruct: t_dissected_struct;
    fchildstructstart: integer;
    f_expand_changes_address: boolean;
    {$ifdef NESTEDSTRUCTURES}
    f_nested_structure: boolean;
    {$endif}

    node_references: TList;

    procedure addNodeReference(f: t_structure_tree_node);
    procedure remove_node_reference(f: t_structure_tree_node);
  public
    delay_loaded_structname: string;
    constructor create_from_xml_element(parent: t_dissected_struct; element: TDOMElement);
    constructor Create(parent: t_dissected_struct);
    destructor Destroy; override;
    function getParent: t_dissected_struct;
    function getOffset: integer;
    procedure setOffset(newOffset: integer);
    function getName: string;
    procedure setName(newname: string);
    function get_var_type: t_variable_type;
    procedure set_var_type(new_vartype: t_variable_type);
    function get_custom_type: t_custom_type;
    procedure set_custom_type(new_customtype: t_custom_type);
    function get_display_method: tdisplay_method;
    procedure set_display_method(new_display_method: tdisplay_method);
    function getBytesize: integer;
    procedure setBytesize(new_byte_size: integer);
    function getBackgroundColor: integer;
    procedure setBackgroundColor(c: TColor);
    function getValue(address: ptruint; hashexprefix: boolean = False;
      show_as_hex_override: boolean = False): string;
    procedure setvalue(address: ptruint; Value: string);
    function get_value_from_base(baseaddress: ptruint): string;
    procedure set_value_from_base(baseaddress: ptruint; Value: string);
    {$ifdef NESTEDSTRUCTURES}
    procedure set_nested_structure(state: boolean);
    function get_nested_structure: boolean;
    {$endif}
    function is_pointer: boolean;
    function get_child_struct: t_dissected_struct;
    procedure set_child_struct(new_child_struct: t_dissected_struct);
    procedure set_child_struct_start(offset: integer);

    function getIndex: integer;

    procedure auto_create_child_struct(Name: string; address: ptruint);

    procedure write_to_xml_node(elementnodes: TDOMNode);
  published
    property Name: string read getName write setName;
    property VarType: t_variable_type read get_var_type write set_var_type;
    property CustomType: t_custom_type read get_custom_type write set_custom_type;
    property Offset: integer read getOffset write setOffset;
    property display_method: tdisplay_method read get_display_method write set_display_method;
    property Bytesize: integer read getByteSize write setByteSize;
    property BackgroundColor: TColor read getBackgroundColor write setBackgroundColor;
    property child_struct: t_dissected_struct read get_child_struct write set_child_struct;
    property child_struct_start: integer read fchildstructstart write set_child_struct_start;
    property index: integer read getIndex;
    property parent: t_dissected_struct read getParent;
    property expand_changes_address: boolean read f_expand_changes_address
      write f_expand_changes_address;
    {$ifdef NESTEDSTRUCTURES}
    property nested_structure: boolean read get_nested_structure write set_nested_structure;
    {$endif}
  end;

  t_dissected_struct = class
  private
    struct_name: string;
    structelementlist: TList;

    fAutoCreate: boolean;
    f_auto_create_structsize: integer;
    f_do_not_save_local: boolean;
    f_auto_destroy: boolean;
    fAutoFill: boolean;
    f_default_hex: boolean;
    f_rle_compression: boolean;

    f_update_counter: integer;
    fullstructupdate: boolean;

    updatecalled_sort: boolean;
    update_changed_information: boolean;
    updatedelements: TList;

    element_references: TList;

    function isUpdating: boolean;
    function get_structure_size: integer;
    procedure do_options_changed_notification;
    procedure do_full_struct_change_notification;
    procedure do_delete_struct_notification;
    procedure setup_default_settings;

    procedure set_do_not_save_local(state: boolean);
    procedure set_auto_create_structsize(size: integer);
    procedure set_auto_create(state: boolean);
    procedure set_auto_destroy(state: boolean);
    procedure setAutoFill(state: boolean);
    procedure set_default_hex(state: boolean);
    procedure set_rle_compression(state: boolean);
  public
    constructor Create(Name: string);
    constructor create_from_xml_node(structure: TDOMNode);
    constructor create_from_outdated_xml_node(structure: TDOMNode);

    procedure write_to_xml_node(node: TDOMNode);

    destructor Destroy; override;

    function getName: string;
    procedure setName(newname: string);
    function getElementCount: integer;
    function getElement(index: integer): t_structelement;
    procedure fill_delay_loaded_childstructs;

    procedure beginUpdate;
    procedure endUpdate;
    procedure do_element_change_notification(element: t_structelement);

    procedure on_delete_struct_notification(structtodelete: t_dissected_struct; path: TList);

    procedure sort_elements;
    function addElement(Name: string = ''; offset: integer = 0; vartype: t_variable_type = vt_byte;
      customtype: t_custom_type = nil; bytesize: integer = 0;
      child_struct: t_dissected_struct = nil): t_structelement;
    procedure removeElement(element: t_structelement);
    procedure Delete(index: integer);

    procedure fill_from_dot_net_address_data(const Data: t_address_data);

    procedure auto_guess_struct(baseaddress: ptruint; offset: integer; bytesize: integer);
    procedure fill_gaps(structbase: ptruint; askiftoobig: boolean);
    procedure add_to_global_struct_list;
    procedure remove_from_global_struct_list;
    function is_in_global_struct_list: boolean;
    function getIndexOf(element: t_structelement): integer;
    function get_index_of_offset(offset: dword): integer;

    procedure add_element_reference(element: t_structelement);
    procedure remove_element_reference(element: t_structelement);

    property structuresize: integer read get_structure_size;
    property Name: string read getName write setName;

    property do_not_save_local: boolean read f_do_not_save_local write set_do_not_save_local;
    property auto_create_structsize: integer read f_auto_create_structsize
      write set_auto_create_structsize;
    property AutoCreate: boolean read fAutoCreate write set_auto_create;
    property auto_destroy: boolean read f_auto_destroy write set_auto_destroy;
    property AutoFill: boolean read fAutoFill write setAutoFill;
    property Count: integer read getElementCount;
    property element[Index: integer]: t_structelement read getElement; default;
    property RLECompression: boolean read f_rle_compression write set_rle_compression;
  published
    property default_hex: boolean read f_default_hex write set_default_hex;
  end;

  p_dissected_struct = ^t_dissected_struct;

  t_struct_column = class;

  t_struct_group = class
  private
    parent: tfrm_structures2;
    fcolumns: TList;
    fgroupname: string;
    fMatches: boolean;
    fcurrentString: string;
    isempty: boolean;

    GroupBox: TGroupbox;
    refcount: integer;
    grouppopup: TPopupMenu;
    mi_rename: TMenuItem;
    miDelete: TMenuItem;

    function getColumnCount: integer;
    function getColumn(i: integer): t_struct_column;
    procedure rename_click(Sender: TObject);
    procedure delete_click(Sender: TObject);
    procedure setGroupName(newname: string);
    procedure groupboxresize(Sender: TObject);
  public
    function getParent: tfrm_structures2;
    function a_column_has_set_caption: boolean;
    procedure setPositions;
    constructor Create(parent: tfrm_structures2; GroupName: string);
    destructor Destroy; override;

    procedure Clear;
    property Matches: boolean read fMatches;
    procedure addString(s: string);

  published
    property currentString: string read fCurrentString;
    property groupname: string read fGroupName write setGroupName;
    property Name: string read fGroupName write setGroupName;
    property box: TGroupbox read GroupBox;
    property columnCount: integer read getColumnCount;
    property columns[index: integer]: t_struct_column read Getcolumn;
  end;

  t_struct_column = class
  private
    parent: t_struct_group;

    faddress: ptruint;
    fsavedstate: pointer;
    fsavedstatesize: integer;

    savedvalues: TStringList;

    fFocused: boolean;
    edt_address: TEdit;
    columneditpopupmenu: TPopupMenu;

    mi_toggle_lock: TMenuItem;
    mi_take_snapshot: TMenuItem;
    mi_create_new_structure_from_changes: TMenuItem;
    mi_create_new_structure_from_unchanged: TMenuItem;
    mi_stop_difference_watch: TMenuItem;
    mi_change_group: TMenuItem;
    miDelete: TMenuItem;
    miCut: TMenuItem;
    miCopy: TMenuItem;
    miPaste: TMenuItem;
    mi_spider: TMenuItem;
    mi_set_caption: TMenuItem;

    focused_shape: TShape;
    lblName: TLabel;

    fcompareValue: string;

    backlist: Tstack;

    procedure change_group_click(Sender: TObject);
    procedure delete_click(Sender: TObject);
    procedure toggle_lock_click(Sender: TObject);

    procedure cut_click(Sender: TObject);
    procedure copy_click(Sender: TObject);
    procedure paste_click(Sender: TObject);
    procedure spider_click(Sender: TObject);
    procedure set_caption_click(Sender: TObject);

    procedure take_snapshot_click(Sender: TObject);
    procedure create_new_structure_from_snapshot(Sender: TObject);
    procedure clear_snapshot_click(Sender: TObject);

    procedure MenuPopup(Sender: TObject);

    procedure edt_address_change(Sender: TObject);
    function getAddress: ptruint;
    procedure setAddress(address: ptruint);
    function get_address_text: string;
    procedure set_address_text(address: string);

    procedure setFocused(state: boolean);
    function getFocused: boolean;
    function get_global_index: integer;
    procedure setNewParent(group: t_struct_group);

    function getName: string;

    procedure set_anchors_for_pos(i: integer);
  public
    current_node_address: string;
    current_node_value: string;
    current_node_color: Tcolor;

    constructor Create(parent: t_struct_group);
    destructor Destroy; override;

    procedure focus;
    procedure edt_address_enter(Sender: TObject);
    procedure edtaddress_mousedown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);

    procedure clear_saved_state;
    function saveState: boolean;
    function getSavedState: ptruint;
    procedure set_saved_state(p: ptruint);
    function get_saved_state_size: integer;
    function lock_address(shownaddress: ptruint; memoryblock: pointer; size: integer): boolean;

    function get_edit_width: integer;
    function get_edit_left: integer;
    function is_x_in_column(x: integer): boolean;
    procedure set_proper_editbox_position;

    procedure push_address;
    procedure pop_address;
    function can_pop_address: boolean;
  published
    property PopupMenu: TPopupMenu read columneditpopupmenu;
    property EditWidth: integer read get_edit_width;
    property edit_left: integer read get_edit_left;
    property Address: ptruint read getAddress write setAddress;
    property Focused: boolean read getFocused write setFocused;
    property CompareValue: string read fcompareValue write fcompareValue;
    property global_index: integer read get_global_index;
    property address_text: string read get_address_text write set_address_text;
    property Name: string read getName;
    property SavedState: ptruint read getSavedState write set_saved_state;
    property SavedStateSize: integer read fsavedstatesize write fsavedstatesize;
  end;

  tfrm_structures2 = class(TForm)
    find_dialog1: TFindDialog;
    mi_change_type_separator1: TMenuItem;
    mi_change_type_separator2: TMenuItem;
    mi_change_type_separator3: TMenuItem;
    mi_change_type_separator4: TMenuItem;
    mi_change_row_all_values: TMenuItem;
    mi_collapse_all: TMenuItem;
    mi_open_in_new_window: TMenuItem;
    sd_image_list: TImageList;
    mi_commonality_scan: TMenuItem;
    MenuItem5: TMenuItem;
    mi_find_value: TMenuItem;
    mi_find_next: TMenuItem;
    mi_find_previous: TMenuItem;
    mi_go_to_offset: TMenuItem;
    MenuItem7: TMenuItem;
    MenuItem8: TMenuItem;
    mi_seperator_commonality_scanner: TMenuItem;
    mi_change_type_array_of_byte: TMenuItem;
    mi_change_type_pointer: TMenuItem;
    mi_change_type_unicode: TMenuItem;
    mi_change_type_string: TMenuItem;
    mi_change_type_double: TMenuItem;
    mi_change_type_float: TMenuItem;
    mi_change_type8_byte_hex: TMenuItem;
    mi_change_type4_byte_hex: TMenuItem;
    mi_change_type2_byte_hex: TMenuItem;
    mi_change_type_byte_hex: TMenuItem;
    mi_change_type8_byte: TMenuItem;
    mi_change_type4_byte: TMenuItem;
    mi_change_type2_byte: TMenuItem;
    mi_change_type_byte: TMenuItem;
    mi_change_type: TMenuItem;
    mi_define_new_structure_from_debug_data: TMenuItem;
    mi_back: TMenuItem;
    N5: TMenuItem;
    mi_expand_all: TMenuItem;
    mi_expand_all_defined: TMenuItem;
    mi_clear: TMenuItem;
    miCopy: TMenuItem;
    miPaste: TMenuItem;
    N4: TMenuItem;
    mi_export_all: TMenuItem;
    mi_everything_hex: TMenuItem;
    mi_generate_groupscan: TMenuItem;
    mi_default_hexadecimal: TMenuItem;
    mi_rle_compression: TMenuItem;
    mi_find_relations: TMenuItem;
    mi_show_type_for_entries_with_no_description: TMenuItem;
    mi_auto_destroy_local: TMenuItem;
    mi_auto_fill_gaps: TMenuItem;
    mi_fill_gaps: TMenuItem;
    mi_change_value: TMenuItem;
    mi_change_all_values_in_row: TMenuItem;
    mi_show_addresses: TMenuItem;
    mi_do_not_save_local: TMenuItem;
    mi_full_upgrade: TMenuItem;
    mi_add_child_element: TMenuItem;
    mi_add_element: TMenuItem;
    Addextraaddress1: TMenuItem;
    mi_add_to_addresslist: TMenuItem;
    mi_add_all_in_row_to_address_list: TMenuItem;
    mi_auto_guess: TMenuItem;
    mi_change_element: TMenuItem;
    mi_commands: TMenuItem;
    Definenewstructure1: TMenuItem;
    Deletecurrentstructure1: TMenuItem;
    mi_delete_element: TMenuItem;
    File1: TMenuItem;
    header_control1: THeaderControl;
    MainMenu1: TMainMenu;
    mi_browse_pointer: TMenuItem;
    mi_browse_address: TMenuItem;
    mi_view: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    mi_auto_create: TMenuItem;
    mi_autostructsize: TMenuItem;
    mi_change_colors: TMenuItem;
    mi_update_interval: TMenuItem;
    mi_update_offsets: TMenuItem;
    mi_seperator_struct_commands_and_list: TMenuItem;
    N2: TMenuItem;
    N3: TMenuItem;
    N7: TMenuItem;
    N8: TMenuItem;
    mi_new_window: TMenuItem;
    Open1: TMenuItem;
    OpenDialog1: TOpenDialog;
    pm_structure_view: TPopupMenu;
    mi_recalculate_address: TMenuItem;
    Renamestructure1: TMenuItem;
    Save1: TMenuItem;
    SaveDialog1: TSaveDialog;
    saveValues: TSaveDialog;
    pnl_groups: TScrollBox;
    sb_selection: TStatusBar;
    Structures1: TMenuItem;
    tm_fix_gui: TTimer;
    updatetimer: TTimer;
    tv_structure_view: TTreeView;
    procedure mi_collapse_all_click(Sender: TObject);
    procedure mi_open_in_new_window_click(Sender: TObject);
    procedure mi_commonality_scan_click(Sender: TObject);
    procedure menu_item8_click(Sender: TObject);
    procedure mi_view_click(Sender: TObject);
    procedure on_change_type_menu_item_click(Sender: TObject);
    procedure addextraaddress1_click(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure header_control1_section_resize(HeaderControl: TCustomHeaderControl;
      Section: THeaderSection);
    procedure header_control1_section_separator_dbl_click(HeaderControl: TCustomHeaderControl;
      Section: THeaderSection);
    procedure menu_item3_click(Sender: TObject);
    procedure menu_item5_click(Sender: TObject);
    procedure mi_find_value_click(Sender: TObject);
    procedure mi_find_next_click(Sender: TObject);
    procedure mi_find_previous_click(Sender: TObject);
    procedure mi_go_to_offset_click(Sender: TObject);
    procedure mi_back_click(Sender: TObject);
    procedure mi_define_new_structure_from_debug_data_click(Sender: TObject);
    procedure mi_expand_all_click(Sender: TObject);
    procedure mi_expand_all_defined_click(Sender: TObject);
    procedure mi_clear_click(Sender: TObject);
    procedure mi_copy_click(Sender: TObject);
    procedure mi_export_all_click(Sender: TObject);
    procedure mi_generate_groupscan_click(Sender: TObject);
    procedure mi_auto_create_click(Sender: TObject);
    procedure mi_auto_destroy_local_click(Sender: TObject);
    procedure mi_auto_fill_gaps_click(Sender: TObject);
    procedure mi_change_value_click(Sender: TObject);
    procedure mi_change_all_values_in_row_click(Sender: TObject);
    procedure mi_browse_address_click(Sender: TObject);
    procedure mi_browse_pointer_click(Sender: TObject);
    procedure mi_add_to_addresslist_click(Sender: TObject);
    procedure mi_add_all_in_row_to_address_list_click(Sender: TObject);
    procedure deletecurrentstructure1_click(Sender: TObject);
    procedure mi_auto_guess_click(Sender: TObject);
    procedure mi_autostructsize_click(Sender: TObject);
    procedure mi_change_colors_click(Sender: TObject);
    procedure mi_default_hexadecimal_click(Sender: TObject);
    procedure mi_rle_compression_click(Sender: TObject);
    procedure mi_do_not_save_local_click(Sender: TObject);
    procedure mi_fill_gaps_click(Sender: TObject);
    procedure mi_find_relations_click(Sender: TObject);
    procedure mi_full_upgrade_click(Sender: TObject);
    procedure mi_change_element_click(Sender: TObject);
    procedure definenewstructure1_click(Sender: TObject);
    procedure mi_delete_element_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure header_control1_section_track(HeaderControl: TCustomHeaderControl;
      Section: THeaderSection; Width: integer; State: TSectionTrackState);
    procedure mi_add_child_element_click(Sender: TObject);
    procedure mi_add_element_click(Sender: TObject);
    procedure miPasteClick(Sender: TObject);
    procedure mi_show_addresses_click(Sender: TObject);
    procedure mi_update_offsets_click(Sender: TObject);
    procedure open1_click(Sender: TObject);
    procedure pm_structure_view_popup(Sender: TObject);
    procedure mi_new_window_click(Sender: TObject);
    procedure mi_update_interval_click(Sender: TObject);
    procedure pnl_groups_click(Sender: TObject);
    procedure mi_recalculate_address_click(Sender: TObject);
    procedure pnl_groups_resize(Sender: TObject);
    procedure renamestructure1_click(Sender: TObject);
    procedure save1_click(Sender: TObject);
    procedure structures1_click(Sender: TObject);
    procedure tm_fix_gui_timer(Sender: TObject);
    procedure tv_structure_view_advanced_custom_draw_item(Sender: TCustomTreeView;
      Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
      var PaintImages, DefaultDraw: boolean);
    procedure tv_structure_view_create_node_class(Sender: TCustomTreeView;
      var NodeClass: TTreeNodeClass);
    procedure tv_structure_view_dbl_click(Sender: TObject);
    procedure tv_structure_view_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure tv_structure_view_selection_changed(Sender: TObject);
    procedure update_timer_timer(Sender: TObject);
    procedure tv_structure_view_collapsed(Sender: TObject; Node: TTreeNode);
    procedure tv_structure_view_collapsing(Sender: TObject; Node: TTreeNode;
      var AllowCollapse: boolean);
    procedure tv_structure_view_expanded(Sender: TObject; Node: TTreeNode);
    procedure tv_structure_view_expanding(Sender: TObject; Node: TTreeNode;
      var AllowExpansion: boolean);
  private
    loaded_position: boolean;
    fmain_struct: t_dissected_struct;
    fgroups: TList;

    fDefaultColor: TColor;
    f_no_match_color: TColor;
    fMatchColor: tcolor;
    f_all_match_color_same: TColor;
    f_all_match_color_diff: TColor;

    f_default_color_highlighted: TColor;
    f_no_match_color_highlighted: TColor;
    f_match_color_highlighted: tcolor;
    f_all_match_color_same_highlighted: TColor;
    f_all_match_color_diff_highlighted: TColor;

    frm_structures_new_structure: tfrm_structures_new_structure;

    f_on_statusbar_update: TNotifyEvent;

    go_to_offset_history: TStringList;

    procedure update_statusbar;
    procedure update_current_struct_options;
    procedure setupColors;

    procedure mi_select_structure_click(Sender: TObject);
    function get_horizontal_scrollbar_string: string;
    procedure setup_first_node_length;
    function initialize_first_node: t_structure_tree_node;
    procedure refresh_structure_list;
    procedure tree_view_h_scroll(Sender: TObject; scrolledleft, maxscrolledleft: integer);
    procedure tree_view_v_scroll(Sender: TObject);

    procedure removeColumn(columnid: integer);
    procedure fill_treenode_with_struct_data(currentnode: t_structure_tree_node);
    function get_displayed_description(se: t_structelement): string;
    procedure setup_node_with_element(node: t_structure_tree_node; element: t_structelement);
    procedure set_current_node_strings_in_columns(node: t_structure_tree_node;
      element: t_structelement; highlighted: boolean = False);

    procedure set_main_struct(struct: t_dissected_struct);
    function getColumn(i: integer): t_struct_column;
    function getColumnCount: integer;

    function getGroup(i: integer): t_struct_group;
    function getGroupCount: integer;

    procedure getValues(f: TStrings; column: t_struct_column = nil);
    function searchString(search: string; findoptions: TFindOptions): integer;

    procedure edit_value_of_selected_nodes(c: t_struct_column);
    procedure edit_all_values_in_row_of_selected_nodes(focusColumn: t_struct_column);
    procedure expandtree(all: boolean);
  public
    initialaddress: PtrUInt;
    lastresizecheck: dword;

    function define_new_structure_dialog(recommended_size: integer = 4096): t_dissected_struct;
    function define_new_structure(recommended_size: integer = 4096): t_dissected_struct;
    procedure add_locked_address(shownaddress: ptruint; memoryblock: pointer; size: integer);
    procedure refresh_visible_nodes;

    function addColumn: t_struct_column;
    function get_focused_column: t_struct_column;
    function get_column_at_x_pos(x: integer): t_struct_column;
    procedure change_nodes;
    procedure add_from_node(n: t_structure_tree_node; as_child: boolean = False);
    function get_struct_element_from_node(node: t_structure_tree_node): t_structelement;
    function get_struct_from_node(node: t_structure_tree_node): t_dissected_struct;
    function get_child_struct_from_node(node: t_structure_tree_node): t_dissected_struct;
    function get_main_struct: t_dissected_struct;

    procedure get_pointer_from_node(node: t_structure_tree_node; column: t_struct_column;
      var baseaddress: ptruint; var offsetlist: toffset_list);
    function get_address_from_node(node: t_structure_tree_node; column: t_struct_column;
      var hasError: boolean): ptruint;

    procedure on_struct_list_change;
    procedure on_added_to_struct_list(Sender: t_dissected_struct);
    procedure on_removed_from_struct_list(Sender: t_dissected_struct);

    procedure on_struct_options_change(Sender: t_dissected_struct);
    procedure on_structure_delete(Sender: t_dissected_struct);

    procedure FixPositions;
    procedure clear_saved_values;

    function get_node_section_width(const show_address: boolean;
      const node: t_structure_tree_node; var Section: THeaderSection): integer;
  published
    property DefaultColor: TColor read fDefaultColor;
    property MatchColor: TColor read fMatchColor;
    property no_match_color: Tcolor read f_no_match_color;
    property all_match_color_same: TColor read f_all_match_color_same;
    property all_match_color_diff: TColor read f_all_match_color_diff;

    property main_struct: t_dissected_struct read fmain_struct write set_main_struct;
    property columnCount: integer read getColumnCount;
    property columns[index: integer]: t_struct_column read Getcolumn;
    property groupcount: integer read getGroupCount;
    property group[index: integer]: t_struct_group read getGroup;
    property on_statusbar_update: TNotifyEvent read f_on_statusbar_update
      write f_on_statusbar_update;
  end;

var
  frm_structures2: TList;
  dissected_structs: TList;

function register_structure_dissect_override(m: t_structure_dissect_override): integer;
procedure unregister_structure_dissect_override(id: integer);
function lookup_structure_name(address: ptruint; defaultName: string): string;

function register_structure_name_lookup(m: t_structure_name_lookup): integer;
procedure unregister_structure_name_lookup(id: integer);

function register_global_structure_list_update_notification(m: TNotifyEvent): integer;
procedure unregister_global_structure_list_update_notification(id: integer);

implementation

{$R *.lfm}

uses MainUnit, mainunit2, frmStructures2ElementInfoUnit, MemoryBrowserFormUnit,
  frmStructureLinkerUnit, frmgroupscanalgoritmgeneratorunit, frmStringPointerScanUnit,
  ProcessHandlerUnit, Parsers, LuaCaller, frmRearrangeStructureListUnit,
  frmstructurecompareunit, frmDebugSymbolStructureListUnit, rttihelper, inputboxtopunit;

resourcestring
  rs_address_value = 'Address: Value';
  rs_undefined = 'undefined';

  rs_goto_offset = 'Go to Offset';
  rs_fill_in_the_offset_you_want_to_go_to = 'Fill in the Offset you want to go to';

  rs_this_is_quite_a_big_structure_how_many_bytes_do_you_want_to_sav =
    'This is quite a big ' + 'structure. How many bytes do you want to save?';
  rs_structure_view_lock = 'Structure view lock';
  rs_pointer_to = 'Pointer';
  rs_unnamed_structure = 'unnamed structure';
  rs_structure_define = 'Structure define';
  rs_struct_already_exists =
    'This is detected as structure named %s which already exists. Define a new version of this structure? (Click no to go to the existing one)';
  rs_give_the_name_for_this_structure = 'Give the name for this structure';
  rs_do_you_want_debloat_engine_to_try_and_fill_in_the_most_basic_type =
    'Do you want Cheat ' + 'Engine to try and fill in the most basic types of the struct using the '
    + 'current address?';
  rs_please_give_a_starting_size_of_the_struct_you_can_change_this =
    'Please give a ' + 'starting size of the struct (You can change this later if needed)';

  rs_memory_dissect = 'Memory dissect';
  rs_first_select_a_structure_you_want_to_modify_or_define =
    'First select a structure ' + 'you want to modify or define one first';
  rs_update_interval = 'Update interval';
  rs_new_interval = 'New interval';
  rs_dissect_data = 'Dissect Data';
  rs_how_many_bytes_do_you_want_to_shift_this_and_following_offset =
    'How many bytes do ' + 'you want to shift this and following offsets? (Decimal)';
  rs_are_you_sure_you_want_to_delete = 'Are you sure you want to delete %s?';
  rs_this_is_not_a_valid_structure_file = 'This is not a valid structure file';
  rs_wrong_version = 'This structure file was generated with a newer version of '
    + strDebloatEngine + '. (That means there''s more than likely a new version so '
    + 'please update....)';
  rs_unkown_file_extension = 'Unknown file extension';
  rs_are_you_sure_you_want_to_remove_all_structures =
    'Are you sure you want to remove ' + 'all structures?';
  rs_recalculate_base_of_structure = 'Recalculate base of structure';
  rs_give_the_address_of_this_element = 'Give the address of this element';
  rs_i_have_no_idea_what_means = 'I have no idea what %s means';
  rs_change_group = 'Change group';
  rs_lock_memory = 'Lock memory';
  rs_unlock_memory = 'Unlock memory';
  rs_rename_structure = 'Rename structure';
  rs_give_the_new_name_of_this_structure = 'Give the new name of this structure';
  rs_please_give_a_starting_offset_to_evaluate =
    'Please give a starting offset to ' + 'evaluate';
  rs_please_give_the_size_of_the_block_to_evaluate =
    'Please give the size of the ' + 'block to evaluate';
  rs_structure_definer = 'Structure definer';
  rs_which_group_do_you_want_to_set_this_address_to =
    'Which group do you want to set ' + 'this address to?';
  rs_autogenerated_for = 'Autogenerated for %s';
  rs_structure_dissect = 'Structure dissect';
  rs_lock = 'Lock';
  rs_change_group2 = 'Change Group';
  rs_delete_address = 'Delete address';

  rs_cut = 'Cut';
  rs_copy = 'Copy';
  rs_paste = 'Paste';
  rs_spider = 'Spider';
  rs_sf2_give_the_new_name_for_this_structure = 'Give the new name for this structure';
  rs_sf2_structure_rename = 'Structure rename';
  rs_sf2_are_you_sure_you_want_to_delete_the_structure_named =
    'Are you sure you want to delete the structure named :';
  rs_sf2_are_you_sure_you_want_to_delete_all_the_defined_structures =
    'Are you sure you want to delete all the defined structures ?';
  rs_sf2_autocreate_structure_size = 'Autocreate structure size: ';
  rs_sf2_change_value = 'Change Value';
  rs_sf2_new_value_for_this_address = 'New value for this address:';
  rs_sf2_group1 = 'Group 1';
  rs_sf2_group = 'Group ';
  rs_sf2_group2 = 'Group ';
  rs_sf2_rename = 'Rename';
  rs_sf2_delete_group = 'Delete group';
  rs_sf2_the_gap_between_offset =
    'The gap between offset %x and %x is %d bytes long. Autofill this?';
  rs_sf2_new_group = '<New group>';
  rs_sf2_group_picker = 'Group picker';
  rs_sf2_seclet_the_group_this_column_should_become_part_of =
    'Select the group this column should become part of';
  rs_sf2_new_group2 = 'New group';
  rs_sf2_give_the_new_name = 'Give the new name';
  rs_sf2_shadowcopy_at = 'Lock ( Shadowcopy at %s)';
  rs_sf2_new_column_name = 'New column name';
  rs_sf2_what_name_should_this_column_have = 'What name should this column have?';
  rs_sf2t_struct_column_create_error = 'TStructColumn.create Error';
  rs_sf2_set_name_rename = 'Set name/Rename';
  rs_sf2_rename_group = 'Rename group';
  rs_sf2_give_the_new_name_for_the_group = 'Give the new name for the group';
  rs_sf2_autocreated_from = 'Autocreated from ';
  rs_sf2_name_for_this_group = 'Name for this group';
  rs_fs2_structure_define = 'Structure define';
  rs_sf2_the_groupscan_command_has_been_copied_to_the_clipboard =
    'The groupscan command has been copied to the clipboard';
  rs_sf2_autocreate_structure = 'Autocreate structure';
  rs_sf2_default_size = 'Default size:';
  rs_sf2_unknown_custom_type = 'Unknown custom type';
  rs_sf2_hex = ' (Hex)';
  rs_sf2_signed = ' (Signed)';
  rs_sf2_to = ' to ';
  rsP = 'P->';
  rs_unsigned_integer = 'Unsigned Integer';
  rs_signed_integer = 'Signed Integer';
  rs_hexadecimal = 'Hexadecimal';
  rs_define_pointer = 'Define pointer';
  rs_upgrade_pointer = 'Upgrade child structure to full structure';
  rs_hex = '(Hex)';
  rs_unicode_string = 'Unicode';
  rs_array_of_byte = 'Array of Byte';
  rs_pointer = 'Pointer';
  rs_byte_with_value = 'Byte: %s';
  rs2_byte_with_value2 = '2 Byte: %s';
  rs_warn_about_less_than2_addresses =
    'It''s not recommended to run the structure ' + 'compare with just one address in a group';
  rs_pointer_to_instance_of_classname = 'Pointer to instance of %s';
  rs_changes = 'Changes';
  rs_unchanged = 'Unchanged';
  rs_name_the_new_structure = 'Name the new structure';
  rs_structure_name = 'Structure name';
  rs_the_structure_got_changed = 'The structure got changed. Aborting';
  rs_was_old_value = '(was %s)';
  rs_watch_for_changes = 'Watch for changes';
  rs_create_new_structure_from_changed = 'Create new structure from changed';
  rs_create_new_structure_from_unchanged = 'Create new structure from unchanged';
  rs_stop_watch_for_changes = 'Stop watch for changes';
  rs_structure_access_outside_main_thread =
    'Structure access outside of main thread is not allowed. Synchronize first';

var
  structure_dissect_overrides: array of t_structure_dissect_override;
  structure_name_lookups: array of t_structure_name_lookup;
  global_structure_list_update_notifications: array of TNotifyEvent;

function register_global_structure_list_update_notification(m: TNotifyEvent): integer;
var
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  for i := 0 to length(global_structure_list_update_notifications) - 1 do
  begin
    if not assigned(global_structure_list_update_notifications[i]) then
    begin
      global_structure_list_update_notifications[i] := m;
      exit(i);
    end;
  end;

  Result := length(global_structure_list_update_notifications);
  setlength(global_structure_list_update_notifications, Result + 1);
  global_structure_list_update_notifications[Result] := m;
end;

procedure unregister_global_structure_list_update_notification(id: integer);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if id < length(global_structure_list_update_notifications) then
  begin
    cleanup_lua_call(TMethod(global_structure_list_update_notifications[id]));
    global_structure_list_update_notifications[id] := nil;
  end;
end;

procedure call_global_structure_list_update_notifications(Sender: TObject);
var
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  for i := 0 to length(global_structure_list_update_notifications) - 1 do
    if assigned(global_structure_list_update_notifications) then
      global_structure_list_update_notifications[i](Sender);
end;

function register_structure_name_lookup(m: t_structure_name_lookup): integer;
var
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  for i := 0 to length(structure_name_lookups) - 1 do
  begin
    if not assigned(structure_name_lookups[i]) then
    begin
      structure_name_lookups[i] := m;
      Result := i;
      exit;
    end;
  end;

  Result := length(structure_name_lookups);
  setlength(structure_name_lookups, Result + 1);
  structure_name_lookups[Result] := m;
end;

procedure unregister_structure_name_lookup(id: integer);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if id < length(structure_name_lookups) then
  begin
    cleanup_lua_call(TMethod(structure_name_lookups[id]));
    structure_name_lookups[id] := nil;
  end;
end;

function register_structure_dissect_override(m: t_structure_dissect_override): integer;
var
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  for i := 0 to length(structure_dissect_overrides) - 1 do
  begin
    if not assigned(structure_dissect_overrides[i]) then
    begin
      structure_dissect_overrides[i] := m;
      Result := i;
      exit;
    end;
  end;

  Result := length(structure_dissect_overrides);
  setlength(structure_dissect_overrides, Result + 1);
  structure_dissect_overrides[Result] := m;
end;

procedure unregister_structure_dissect_override(id: integer);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if id < length(structure_dissect_overrides) then
  begin
    cleanup_lua_call(TMethod(structure_dissect_overrides[id]));
    structure_dissect_overrides[id] := nil;
  end;
end;

function lookup_structure_name(address: ptruint; defaultName: string): string;
var
  struct_name: string;
  i: integer;
  found: boolean;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  found := False;
  for i := 0 to length(structure_name_lookups) - 1 do
  begin
    if assigned(structure_name_lookups[i]) then
    begin
      found := structure_name_lookups[i](address, struct_name);
      if found then break;
    end;
  end;
  if not found then struct_name := defaultName;
  Result := struct_name;
end;

function displaymethod_to_string(d: tdisplay_method): string;
begin
  Result := '';
  case d of
    dt_unsigned_integer: Result := 'unsigned integer';
    dt_signed_integer: Result := 'signed integer';
    dt_hexadecimal: Result := 'hexadecimal';
  end;
end;

function string_to_display_method(s: string): tdisplay_method;
begin
  s := LowerCase(s);
  Result := dt_unsigned_integer;

  if s = 'unsigned integer' then Result := dt_unsigned_integer
  else
  if s = 'signed integer' then Result := dt_signed_integer
  else
  if s = 'hexadecimal' then Result := dt_hexadecimal;
end;

procedure t_structure_tree_node.setElement(e: t_structelement);
begin
  if felement <> nil then
    felement.remove_node_reference(self);

  felement := e;
  e.addNodeReference(self);
end;

function t_structure_tree_node.get_child_node_struct: t_dissected_struct;
begin
  if felement = nil then exit(nil);
  exit(felement.child_struct);
end;

constructor t_structure_tree_node.Create(AnOwner: TTreeNodes);
var
  tv: TCustomTreeview;
  p: twincontrol;
begin
  inherited Create(AnOwner);
  tv := AnOwner.Owner;

  p := tv.parent;
  while (p <> nil) and (not (p is tfrm_structures2)) do
  begin
    p := p.Parent;
  end;

  f_structure_form := tfrm_structures2(p);
end;

destructor t_structure_tree_node.Destroy;
var
  auto_destroy: boolean;
  n: t_structure_tree_node;
begin

  if element <> nil then
  begin
    if childnodestruct <> nil then
    begin
      n := self;
      auto_destroy := False;
      while (n <> nil) and (n.element <> nil) and (n.element.parent <> nil) do
      begin
        auto_destroy := auto_destroy or n.element.parent.auto_destroy;
        n := t_structure_tree_node(n.Parent);
      end;

      if auto_destroy then
      begin
        if (not childnodestruct.is_in_global_struct_list) then
          childnodestruct.Free;

        if childnodestruct <> nil then
          MessageDlg('childnodestruct deletion did not clear childstruct', mtError, [mbOK], 0);
      end;

    end;

    if felement <> nil then
      felement.remove_node_reference(self);

  end;

  inherited Destroy;
end;

procedure t_structelement.write_to_xml_node(elementnodes: TDOMNode);
var
  doc: TDOMDocument;
  elementnode: TDOMElement;
begin
  doc := elementnodes.OwnerDocument;
  elementnode := TDOMElement(elementnodes.AppendChild(doc.CreateElement('Element')));

  elementnode.SetAttribute('Offset', IntToStr(self.Offset));

  elementnode.SetAttribute('OffsetHex', IntToHex(self.Offset, 8));

  if self.Name <> '' then
    elementnode.SetAttribute('Description', utf8toansi(self.Name));

  if expand_changes_address then
    elementnode.SetAttribute('ExpandChangesAddress', '1');

  elementnode.SetAttribute('Vartype', variable_type_to_string(self.VarType));
  if self.CustomType <> nil then
    elementnode.SetAttribute('Customtype', self.CustomType.Name);

  elementnode.SetAttribute('Bytesize', IntToStr(self.Bytesize));
  elementnode.SetAttribute('DisplayMethod', displaymethod_to_string(self.display_method));

  if self.child_struct_start <> 0 then
    elementnode.SetAttribute('ChildStructStart', IntToStr(self.child_struct_start));

  if backgroundcolor <> clWindow then
    elementnode.SetAttribute('BackgroundColor', IntToHex(backgroundcolor, 6));

  if (self.is_pointer) and (self.child_struct <> nil) then
  begin
    if (self.child_struct.is_in_global_struct_list) then
    begin

      elementnode.SetAttribute('ChildStruct', utf8toansi(self.child_struct.Name));
      if self.nested_structure then
        elementnode.SetAttribute('Nested', '1');

    end
    else
    begin

      if (parent <> nil) and (not parent.do_not_save_local) then
      begin
        child_struct.f_rle_compression := parent.f_rle_compression;
        child_struct.write_to_xml_node(elementnode);
      end;
    end;
  end;

end;

function t_structelement.getParent: t_dissected_struct;
begin
  Result := fParent;
end;

function t_structelement.getOffset: integer;
begin
  Result := fOffset;
end;

procedure t_structelement.setOffset(newOffset: integer);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if newOffset <> fOffset then
  begin
    fOffset := newOffset;
    parent.sort_elements;
  end;
end;

function t_structelement.getName: string;
begin
  Result := fname;
end;

procedure t_structelement.setName(newname: string);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if newname <> fname then
  begin
    fname := newname;
    parent.do_element_change_notification(Self);
  end;
end;

function t_structelement.get_var_type: t_variable_type;
begin
  Result := fVartype;
end;

procedure t_structelement.set_var_type(new_vartype: t_variable_type);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if new_vartype <> fVartype then
  begin
    fVartype := new_vartype;
    if fvartype in [vt_single, vt_double] then
      fdisplay_method := dt_unsigned_integer;

    parent.do_element_change_notification(self);
  end;
end;

function t_structelement.get_custom_type: t_custom_type;
begin
  Result := f_custom_type;
end;

procedure t_structelement.set_custom_type(new_customtype: t_custom_type);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if new_customtype <> f_custom_type then
  begin
    f_custom_type := new_customtype;
    parent.do_element_change_notification(self);
  end;
end;

function t_structelement.get_display_method: tdisplay_method;
begin
  Result := fdisplay_method;
end;

procedure t_structelement.set_display_method(new_display_method: tdisplay_method);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if new_display_method <> fdisplay_method then
  begin

    fdisplay_method := new_display_method;
  end;

  parent.do_element_change_notification(self);
end;

function t_structelement.getBytesize: integer;
begin
  if vartype in [vt_byte_array, vtString, vtUnicodeString] then
    Result := fbytesize
  else
  begin
    Result := 1;
    case vartype of
      vt_byte: Result := 1;
      vt_word: Result := 2;
      vt_dword: Result := 4;
      vtQword: Result := 8;
      vt_single: Result := 4;
      vt_double: Result := 8;
      vtPointer: Result := processhandler.pointersize;
      vt_custom: if customtype <> nil then Result := CustomType.bytesize;
    end;
  end;
end;

procedure t_structelement.setBytesize(new_byte_size: integer);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if new_byte_size <> fbytesize then
  begin
    fbytesize := max(1, new_byte_size);
    parent.do_element_change_notification(self);
  end;
end;

function t_structelement.getBackgroundColor: integer;
begin
  Result := fBackgroundColor;
end;

procedure t_structelement.setBackgroundColor(c: TColor);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  fBackgroundColor := c;
  parent.do_element_change_notification(self);
end;

function t_structelement.getValue(address: ptruint; hashexprefix: boolean = False;
  show_as_hex_override: boolean = False): string;
var
  vt: t_variable_type;
  ashex: boolean;
begin
  if vartype = vtPointer then
  begin
    ashex := True;
    Result := rsP;

    if processhandler.is64Bit then
      vt := vtQword
    else
      vt := vt_dword;
  end
  else
  begin
    Result := '';
    vt := vartype;
    ashex := display_method = dt_hexadecimal;
  end;

  if show_as_hex_override then
    ashex := True;

  if hashexprefix and ashex then
    Result := '0x';

  Result := Result + read_and_parse_address(address, vt, f_custom_type, ashex,
    display_method = dt_signed_integer, bytesize);
end;

procedure t_structelement.setvalue(address: ptruint; Value: string);
var
  hex: boolean;
  vt: t_variable_type;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if vartype = vtPointer then
  begin
    if processhandler.is64Bit then
      vt := vtQword
    else
      vt := vt_dword;
    hex := True;

    if copy(Value, 1, 3) = rsP then
      Value := copy(Value, 4, length(Value) - 3);
  end
  else
  begin
    vt := vartype;
    hex := display_method = dt_hexadecimal;
  end;

  try
    parse_string_and_write_to_address(Value, address, vt, hex, f_custom_type);
    parent.do_element_change_notification(self);
  except
  end;
end;

function t_structelement.get_value_from_base(baseaddress: ptruint): string;
begin
  Result := getvalue(baseaddress + offset);
end;

procedure t_structelement.set_value_from_base(baseaddress: ptruint; Value: string);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  setvalue(baseaddress + offset, Value);
end;

{$ifdef NESTEDSTRUCTURES}
procedure t_structelement.set_nested_structure(state: boolean);
begin
  if MainThreadID<>GetCurrentThreadId then
    raise e_structure_exception.create(rs_structure_access_outside_main_thread);

  f_nested_structure:=state;
  parent.do_element_change_notification(self);
end;

function t_structelement.get_nested_structure: boolean;
begin
  result:=f_nested_structure and (vartype=vtPointer);
end;

{$endif}

function t_structelement.is_pointer: boolean;
begin
  Result := vartype = vtPointer;
end;

function t_structelement.get_child_struct: t_dissected_struct;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  Result := fchildstruct;
end;

procedure t_structelement.set_child_struct(new_child_struct: t_dissected_struct);
var
  node: t_structure_tree_node;
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if new_child_struct = fchildstruct then exit;

  if fchildstruct <> nil then
    fchildstruct.remove_element_reference(self);

  if new_child_struct <> nil then
    new_child_struct.add_element_reference(self);

  fchildstruct := new_child_struct;

  i := 0;
  while i < node_references.Count do
  begin
    node := node_references[i];
    node.DeleteChildren;
    node.HasChildren := self.is_pointer;
    Inc(i);
  end;

  if parent <> nil then
    parent.do_element_change_notification(self);
end;

procedure t_structelement.set_child_struct_start(offset: integer);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  fchildstructstart := offset;
  parent.do_element_change_notification(self);
end;

function t_structelement.getIndex: integer;
begin
  Result := parent.getIndexOf(self);
end;

procedure t_structelement.auto_create_child_struct(Name: string; address: ptruint);
var
  c: t_dissected_struct;
  {$ifdef windows}
  addressdata: t_address_data;
  {$endif}
  used_override: boolean;
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if is_pointer and (child_struct = nil) then
  begin
    c := t_dissected_struct.Create(Name);

    {$ifdef windows}
    if symhandler.get_layout_from_address(address, addressdata) then
    begin
      c.fill_from_dot_net_address_data(addressdata);
      c.name:=addressdata.typedata.classname;
      if c.count>0 then
      begin
        child_struct:=c;
        child_struct_start:=address-addressdata.startaddress;
      end
      else
      begin
        freeandnil(c);
      end;
    end
    else
    {$endif}
    begin
      used_override := False;
      for i := 0 to length(structure_dissect_overrides) - 1 do
      begin
        if assigned(structure_dissect_overrides[i]) then
        begin
          used_override := structure_dissect_overrides[i](c, address);
          if used_override then break;
        end;
      end;

      if not used_override then
        c.auto_guess_struct(address, 0, parent.auto_create_structsize);

      if c.Count > 0 then
        child_struct := c
      else
        FreeAndNil(c);
    end;

  end;
end;

procedure t_structelement.addNodeReference(f: t_structure_tree_node);
begin
  node_references.add(f);
end;

procedure t_structelement.remove_node_reference(f: t_structure_tree_node);
begin
  node_references.remove(f);
end;

destructor t_structelement.Destroy;
begin
  if fchildstruct <> nil then
    fchildstruct.remove_element_reference(self);

  parent.removeElement(self);

  FreeAndNil(node_references);

  inherited Destroy;
end;

constructor t_structelement.Create(parent: t_dissected_struct);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  fparent := parent;
  fbytesize := 1;
  fbackgroundcolor := clWindow;
  node_references := TList.Create;
end;

constructor t_structelement.create_from_xml_element(parent: t_dissected_struct;
  element: tdomelement);
var
  child_struct_start_s: string;
  childnode: TDOMElement;
  childname: string;

  s: string;

  e: TDOMAttr;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  node_references := TList.Create;

  fparent := parent;
  fbackgroundcolor := clWindow;
  self.foffset := StrToInt(element.GetAttribute('Offset'));
  self.fname := AnsiToUtf8(element.GetAttribute('Description'));
  self.fvartype := string_to_variable_type(element.GetAttribute('Vartype'));
  self.f_custom_type := get_custom_type_from_name(element.GetAttribute('Customtype'));
  self.fdisplay_method := string_to_display_method(element.GetAttribute('DisplayMethod'));
  self.fbytesize := StrToInt(element.GetAttribute('Bytesize'));
  s := element.GetAttribute('BackgroundColor');
  if s <> '' then
    self.fbackgroundcolor := hex_str_to_int(s);

  self.f_expand_changes_address := element.GetAttribute('ExpandChangesAddress') = '1';

  child_struct_start_s := element.GetAttribute('ChildStructStart');
  if child_struct_start_s <> '' then
    fChildStructStart := StrToInt(child_struct_start_s)
  else
    fChildStructStart := 0;

  if fvartype = vtPointer then
  begin

    childnode := TDOMElement(element.FindNode('Structure'));
    if childnode <> nil then
      fchildstruct := t_dissected_struct.create_from_xml_node(childnode)
    else
      delay_loaded_structname := AnsiToUtf8(element.GetAttribute('ChildStruct'));

    nested_structure := element.GetAttribute('Nested') = '1';
  end;

end;

function t_dissected_struct.getName: string;
begin
  Result := struct_name;
end;

procedure t_dissected_struct.setName(newname: string);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  struct_name := newname;
  do_full_struct_change_notification;
  if is_in_global_struct_list then
    call_global_structure_list_update_notifications(self);

end;

function t_dissected_struct.getElementCount: integer;
begin
  if structelementlist <> nil then
    Result := structelementlist.Count
  else
    Result := 0;
end;

function t_dissected_struct.getElement(index: integer): t_structelement;
begin

  if (structelementlist <> nil) and ((index >= 0) and (index < structelementlist.Count)) then
    Result := t_structelement(structelementlist.Items[index])
  else
    Result := nil;
end;

function t_dissected_struct.isUpdating: boolean;
begin

  Result := f_update_counter > 0;
end;

function elementsort(Item1, Item2: Pointer): integer;
begin
  Result := CompareValue(t_structelement(item1).offset, t_structelement(item2).offset);
end;

procedure t_dissected_struct.sort_elements;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if not isUpdating then
  begin
    structelementlist.Sort(elementsort);
    do_full_struct_change_notification;
  end
  else
    updatecalled_sort := True;

end;

procedure t_dissected_struct.do_options_changed_notification;
var
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  for i := 0 to frm_structures2.Count - 1 do
    tfrm_structures2(frm_structures2[i]).on_struct_options_change(self);

end;

procedure t_dissected_struct.do_full_struct_change_notification;
var
  i, j: integer;
  n: t_structure_tree_node;
  e: t_structelement;
begin

  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if not isUpdating then
  begin

    i := 0;
    while i < element_references.Count do
    begin
      e := t_structelement(element_references[i]);

      j := 0;
      while j < e.node_references.Count do
      begin
        n := t_structure_tree_node(e.node_references[j]);
        n.structure_form.clear_saved_values;

        n.structure_form.tv_structure_view.BeginUpdate;
        if (n.Expanded or (n.level = 0)) then
          n.structure_form.fill_treenode_with_struct_data(n)
        else
        begin
          n.DeleteChildren;
          n.HasChildren := True;
        end;

        n.structure_form.tv_structure_view.EndUpdate;
        Inc(j);
      end;
      Inc(i);
    end;

  end
  else
    fullstructupdate := True;
end;

procedure t_dissected_struct.do_element_change_notification(element: t_structelement);
var
  i: integer;
  n: t_structure_tree_node;
begin
  if not isUpdating then
  begin
    for i := 0 to element.node_references.Count - 1 do
    begin
      n := t_structure_tree_node(element.node_references[i]);

      n.structure_form.setup_node_with_element(n, element);
    end;
  end
  else
  begin
    if updatedelements.IndexOf(element) = -1 then
      updatedelements.Add(element);

    update_changed_information := True;
  end;
end;

procedure t_dissected_struct.beginUpdate;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if self = nil then
    raise e_structure_exception.Create('Nil structure getting an update');

  Inc(f_update_counter);
  updatecalled_sort := False;
  update_changed_information := False;
  fullstructupdate := False;

  if updatedelements = nil then
    updatedelements := TList.Create;

  updatedelements.Clear;
end;

procedure t_dissected_struct.endUpdate;
var
  i, j: integer;
begin
  if f_update_counter > 0 then
    Dec(f_update_counter);

  if f_update_counter = 0 then
  begin
    if updatecalled_sort then
    begin
      sort_elements;
      updatecalled_sort := False;
    end
    else
    if fullstructupdate then
    begin
      do_full_struct_change_notification;
      fullstructupdate := False;
    end
    else
    if update_changed_information then
    begin
      for i := 0 to updatedelements.Count - 1 do
        do_element_change_notification(t_structelement(updatedelements[i]));

      updatedelements.Clear;
      update_changed_information := False;
    end;

  end;
end;

function t_dissected_struct.addElement(Name: string = ''; offset: integer = 0;
  vartype: t_variable_type = vt_byte; customType: t_custom_type = nil; bytesize: integer = 0;
  child_struct: t_dissected_struct = nil): t_structelement;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  beginUpdate;
  Result := t_structelement.Create(self);
  structelementlist.Add(Result);

  Result.Name := Name;
  Result.offset := offset;
  Result.vartype := vartype;
  Result.CustomType := customType;
  Result.child_struct := child_struct;
  Result.bytesize := bytesize;

  sort_elements;
  endUpdate;
end;

procedure t_dissected_struct.removeElement(element: t_structelement);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  structelementlist.Remove(element);

  do_full_struct_change_notification;
end;

procedure t_dissected_struct.Delete(index: integer);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  removeElement(element[index]);
end;

procedure t_dissected_struct.fill_gaps(structbase: ptruint; askiftoobig: boolean);
var
  i, j: integer;
  size: integer;
  smallestacceptedsize: integer;
  v: t_variable_type;

  newoffset: integer;
  e: t_structelement;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  i := 1;
  smallestacceptedsize := 512;
  while i < Count do
  begin
    size := element[i].Offset - (element[i - 1].Offset + element[i - 1].Bytesize);
    if size > 0 then
    begin
      if size > smallestacceptedsize then
      begin
        if (not askiftoobig) or (MessageDlg(format(rs_sf2_the_gap_between_offset,
          [element[i - 1].Offset, element[i - 1].Offset, size]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
        begin
          Inc(i);
          continue;
        end;
      end;
      smallestacceptedsize := max(smallestacceptedsize, size);

      v := element[i - 1].VarType;
      newoffset := element[i - 1].Offset + element[i - 1].Bytesize;
      if (v in [vt_dword, vt_single]) and (size in [4, 8, 12, 16, 20, 24, 32]) then
      begin
        for j := 0 to (size div 4) - 1 do
        begin
          e := addElement('', newOffset, v);

          if f_default_hex and (v in [vt_byte..vtQword]) then
            e.display_method := dt_hexadecimal;

          Inc(newOffset, 4);
        end;
      end
      else
      begin

        auto_guess_struct(structbase + newoffset, newoffset, size);
      end;
    end;

    Inc(i);
  end;
end;

procedure t_dissected_struct.fill_from_dot_net_address_data(const Data: t_address_data);
var
  i, j: integer;
  x: ptruint;
  e: t_structelement;
  buf: pbytearray;
  bufsize: integer;
  ctp: p_custom_type;
  customtype: t_custom_type;

  vt: t_variable_type;

  offset: integer;
  elemsize: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if (frm_structures_config <> nil) and frm_structures_config.cb_auto_guess_custom_types.Checked then
    ctp := @customtype
  else
    ctp := nil;

  e := addElement('Vtable', 0, vtPointer);

  if (Data.typedata.objecttype = ELEMENT_TYPE_ARRAY) or
    (Data.typedata.objecttype = ELEMENT_TYPE_SZARRAY) then
  begin
    readprocessmemory(processhandle, pointer(Data.startaddress + Data.typedata.countoffset),
      @j, sizeof(j), x);
    addElement('Number of Elements', Data.typedata.countoffset, vt_dword);

    if j > 100 then
      j := 100;
    for i := 0 to j - 1 do
    begin

      e := addElement(Data.typedata.ClassName + '[' + IntToStr(i) + ']',
        Data.typedata.firstelementoffset + i * Data.typedata.elementsize, vtPointer);
      case Data.typedata.elementtype of
        ELEMENT_TYPE_END: e.VarType := vt_dword;
        ELEMENT_TYPE_VOID: e.VarType := vt_dword;
        ELEMENT_TYPE_BOOLEAN: e.VarType := vt_byte;
        ELEMENT_TYPE_CHAR: begin
          e.VarType := vtUnicodeString;
          e.setBytesize(256);
        end;
        ELEMENT_TYPE_I1: begin
          e.display_method := dt_signed_integer;
          e.VarType := vt_byte;
        end;
        ELEMENT_TYPE_U1: e.VarType := vt_byte;
        ELEMENT_TYPE_I2: begin
          e.display_method := dt_signed_integer;
          e.VarType := vt_word;
        end;
        ELEMENT_TYPE_U2: e.VarType := vt_word;
        ELEMENT_TYPE_I4: begin
          e.display_method := dt_signed_integer;
          e.VarType := vt_dword;
        end;
        ELEMENT_TYPE_U4: e.VarType := vt_dword;
        ELEMENT_TYPE_I8: begin
          e.display_method := dt_signed_integer;
          e.VarType := vtQWord;
        end;
        ELEMENT_TYPE_U8: e.VarType := vtQWord;
        ELEMENT_TYPE_R4: e.VarType := vt_single;
        ELEMENT_TYPE_R8: e.VarType := vt_double;
      end;
    end;
  end;

  if length(Data.typedata.fields) > 0 then
  begin
    bufsize := Data.typedata.fields[length(Data.typedata.fields) - 1].offset + 16;
    getmem(buf, bufsize);
    readprocessmemory(processhandle, pointer(Data.startaddress), @buf[0], bufsize, x);

    beginupdate;
    try
      for i := 0 to length(Data.typedata.fields) - 1 do
      begin
        if Data.typedata.fields[i].isStatic then continue;

        e := addElement(Data.typedata.fields[i].Name, Data.typedata.fields[i].offset);

        e.display_method := dt_unsigned_integer;

        case Data.typedata.fields[i].fieldtype of
          ELEMENT_TYPE_END: e.VarType := vt_dword;
          ELEMENT_TYPE_VOID: e.VarType := vt_dword;
          ELEMENT_TYPE_BOOLEAN: e.VarType := vt_byte;
          ELEMENT_TYPE_CHAR: begin
            e.VarType := vtUnicodeString;
            e.setBytesize(256);
          end;
          ELEMENT_TYPE_I1: begin
            e.display_method := dt_signed_integer;
            e.VarType := vt_byte;
          end;
          ELEMENT_TYPE_U1: e.VarType := vt_byte;
          ELEMENT_TYPE_I2: begin
            e.display_method := dt_signed_integer;
            e.VarType := vt_word;
          end;
          ELEMENT_TYPE_U2: e.VarType := vt_word;
          ELEMENT_TYPE_I4: begin
            e.display_method := dt_signed_integer;
            e.VarType := vt_dword;
          end;
          ELEMENT_TYPE_U4: e.VarType := vt_dword;
          ELEMENT_TYPE_I8: begin
            e.display_method := dt_signed_integer;
            e.VarType := vtQWord;
          end;
          ELEMENT_TYPE_U8: e.VarType := vtQWord;
          ELEMENT_TYPE_R4: e.VarType := vt_single;
          ELEMENT_TYPE_R8: e.VarType := vt_double;
          ELEMENT_TYPE_STRING: e.VarType := vtPointer;
          ELEMENT_TYPE_PTR: e.VarType := vtPointer;
          ELEMENT_TYPE_BYREF: e.VarType := vtPointer;

          ELEMENT_TYPE_CLASS: e.VarType := vtPointer;
          ELEMENT_TYPE_VAR: e.VarType := vtPointer;
          ELEMENT_TYPE_ARRAY: e.VarType := vtPointer;
          ELEMENT_TYPE_GENERICINST: e.VarType := vtPointer;
          ELEMENT_TYPE_TYPEDBYREF: e.VarType := vtPointer;
          ELEMENT_TYPE_FNPTR: e.VarType := vtPointer;
          ELEMENT_TYPE_OBJECT: e.VarType := vtPointer;
          ELEMENT_TYPE_SZARRAY: e.VarType := vtPointer;
          else
          begin

            offset := Data.typedata.fields[i].offset;

            if i < length(Data.typedata.fields) - 1 then
              elemsize := Data.typedata.fields[i + 1].offset - Data.typedata.fields[i].offset
            else
              elemsize := bufsize - offset;

            j := 1;
            while elemsize > 0 do
            begin

              vt := find_type_of_data(Data.startaddress + offset,
                @buf[Data.typedata.fields[i].offset], elemsize, ctp, [bi_no_string]);
              e.vartype := vt;
              if vt = vt_custom then
                e.CustomType := customtype;

              Inc(offset, e.Bytesize);
              Dec(elemsize, e.bytesize);
              Inc(j);

              if elemsize > 0 then
                e := addElement(Data.typedata.fields[i].Name + '_' + IntToStr(j), offset);

            end;

          end;

        end;

      end;

    finally
      endUpdate;
    end;

  end;
  do_full_struct_change_notification;
end;

procedure t_dissected_struct.auto_guess_struct(baseaddress: ptruint; offset: integer;
  bytesize: integer);
var
  buf: pbytearray;

  currentOffset: integer;
  x, o: ptruint;
  i, j: integer;
  bs: integer;
  vt: t_variable_type;

  e: t_structelement;

  customtype: t_custom_type;
  ctp: p_custom_type;

  s: boolean;
  isclasspointer: boolean;
  ClassName: string;
  reg: tregistry;
  use_custom_types: boolean;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  ctp := nil;
  use_custom_types := False;
  if frm_structures_config <> nil then
  begin
    use_custom_types := frm_structures_config.cb_auto_guess_custom_types.Checked;
  end
  else
  begin

    reg := tregistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData', True) then
      begin
        if reg.ValueExists('Autoguess Custom Types') then
          use_custom_types := reg.readBool('Autoguess Custom Types');

        ctp := nil;
      end;

    finally
      reg.Free;
    end;
  end;

  if use_custom_types then
    ctp := @customtype;

  getmem(buf, bytesize);

  try
    beginUpdate;

    x := 0;
    s := readprocessmemory(processhandle, pointer(baseaddress), @buf[0], bytesize, x);

    if not s then beep;

    if (x = 0) or (x > bytesize) then
    begin
      if x > bytesize then bytesize := 0;

      Dec(bytesize, baseaddress mod 4096);
      readprocessmemory(processhandle, pointer(baseaddress), @buf[0], bytesize, x);

      if x = 0 then
      begin
        o := 0;
        while o < bytesize do
        begin
          i := 4096 - ((baseaddress + o) and $fff);

          i := min(i, bytesize - integer(o));

          readprocessmemory(processhandle, pointer(baseaddress + o), @buf[o], i, x);
          Inc(o, x);
          if x = 0 then break;
        end;

        x := o;
      end;
    end;

    if (x > 0) and (x <= bytesize) then
    begin
      currentOffset := offset;

      i := 0;
      while i < x do
      begin
        isclasspointer := False;
        if (x - i > processhandler.pointersize) and
          (((baseAddress + i) mod processhandler.pointersize) = 0) then
        begin
          if processhandler.is64Bit then
            isclasspointer := get_rtti_class_name(pqword(@buf[i])^, ClassName)
          else
            isclasspointer := get_rtti_class_name(pdword(@buf[i])^, ClassName);
        end;

        if not isclasspointer then
          vt := find_type_of_data(baseAddress + i, @buf[i], bytesize - i, ctp)
        else
          vt := vtPointer;

        e := addElement();

        if isclasspointer then
        begin
          e.Name := format(rs_pointer_to_instance_of_classname, [ClassName]);

          for j := 0 to dissected_structs.Count - 1 do
          begin
            if t_dissected_struct(dissected_structs[j]).Name = ClassName then
              e.child_struct := t_dissected_struct(dissected_structs[j]);
          end;
        end;

        e.Offset := currentOffset;
        e.vartype := vt;
        if vt = vt_custom then
          e.CustomType := customtype;

        if vt in [vt_byte..vtQword] then
        begin
          if f_default_hex or ((vt = vt_dword) and
            (not is_human_readable_integer(pinteger(@buf[i])^))) then
            e.display_method := dt_hexadecimal;

        end
        else
        if vt in [vtString, vtUnicodeString] then
        begin

          bs := 0;
          j := i;

          while (j < bytesize) and (buf[j] >= 32) and (buf[j] <= 127) do
          begin
            if vt = vtString then
              Inc(j)
            else
              Inc(j, 2);

            Inc(bs);
          end;

          if (j < bytesize - 1) and (buf[j] = 0) then
            Inc(bs);

          e.Bytesize := bs;
        end;

        Inc(i, e.Bytesize);
        Inc(currentOffset, e.ByteSize);
      end;
    end;
  finally
    endUpdate;
    do_full_struct_change_notification;
    FreeMemAndNil(buf);
  end;
end;

function t_dissected_struct.get_structure_size: integer;
var
  e: t_structelement;
begin
  Result := 0;
  if getElementCount > 0 then
  begin
    e := getElement(getElementCount - 1);
    Result := e.Offset + e.Bytesize;
  end;
end;

procedure t_dissected_struct.add_to_global_struct_list;
var
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if not is_in_global_struct_list then
  begin
    dissected_structs.Add(self);

    for i := 0 to frm_structures2.Count - 1 do
      tfrm_structures2(frm_structures2[i]).on_added_to_struct_list(self);
  end;
end;

procedure t_dissected_struct.remove_from_global_struct_list;
var
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if is_in_global_struct_list then
  begin
    dissected_structs.Remove(self);

    for i := 0 to frm_structures2.Count - 1 do
      tfrm_structures2(frm_structures2[i]).on_removed_from_struct_list(self);
  end;
end;

function t_dissected_struct.is_in_global_struct_list: boolean;
begin
  Result := dissected_structs.IndexOf(self) <> -1;
end;

function t_dissected_struct.getIndexOf(element: t_structelement): integer;
begin
  Result := structelementlist.IndexOf(element);
end;

function t_dissected_struct.get_index_of_offset(offset: dword): integer;
begin
  Result := 0;
  while Result < Count do
  begin
    if element[Result].Offset >= offset then break;
    Inc(Result);
  end;

end;

procedure t_dissected_struct.add_element_reference(element: t_structelement);
begin
  if element_references.IndexOf(element) <> -1 then
    raise e_structure_exception.Create('addReferenceFromElement duplicate detected');
  element_references.Add(element);
end;

procedure t_dissected_struct.remove_element_reference(element: t_structelement);
begin
  if element_references.Remove(element) = -1 then
    raise e_structure_exception.Create('removeReferenceFromElement non-existant entry');
end;

procedure t_dissected_struct.on_delete_struct_notification(structtodelete: t_dissected_struct;
  path: TList);
var
  i: integer;
  s: t_dissected_struct;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  if structtodelete = self then exit;

  if structelementlist = nil then exit;

  beginUpdate;

  try

    for i := 0 to Count - 1 do
    begin
      s := element[i].child_struct;

      if s <> nil then
      begin
        if element[i].child_struct = structtodelete then
          element[i].child_struct := nil
        else
        begin

          if (not s.is_in_global_struct_list) and (path.IndexOf(self) = -1) then
          begin
            path.Add(self);
            s.on_delete_struct_notification(structtodelete, path);
            path.Remove(self);
          end;
        end;
      end;
    end;

  finally
    endUpdate;
  end;
end;

procedure t_dissected_struct.do_delete_struct_notification;
var
  i: integer;
  infinite_loop_protection: TList;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  for i := 0 to dissected_structs.Count - 1 do
  begin
    if dissected_structs[i] <> self then
    begin
      infinite_loop_protection := TList.Create;
      try
        t_dissected_struct(dissected_structs[i]).on_delete_struct_notification(self,
          infinite_loop_protection);
      finally
        FreeAndNil(infinite_loop_protection);
      end;
    end;
  end;

  for i := 0 to frm_structures2.Count - 1 do
    tfrm_structures2(frm_structures2[i]).on_structure_delete(self);

end;

procedure t_dissected_struct.write_to_xml_node(node: TDOMNode);
var
  i, j: integer;
  rle_count: integer;
  doc: TDOMDocument;

  structnode: TDOMElement;
  elementnodes: TDOMElement;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  doc := node.OwnerDocument;

  structnode := TDOMElement(node.AppendChild(doc.CreateElement('Structure')));
  TDOMElement(structnode).SetAttribute('Name', Utf8ToAnsi(Name));

  TDOMElement(structnode).SetAttribute('DoNotSaveLocal', BoolToStr(f_do_not_save_local, '1', '0'));
  TDOMElement(structnode).SetAttribute('AutoCreate', BoolToStr(fAutoCreate, '1', '0'));
  TDOMElement(structnode).SetAttribute('AutoCreateStructsize', IntToStr(f_auto_create_structsize));
  TDOMElement(structnode).SetAttribute('AutoDestroy', BoolToStr(f_auto_destroy, '1', '0'));
  TDOMElement(structnode).SetAttribute('AutoFill', BoolToStr(fAutoFill, '1', '0'));
  TDOMElement(structnode).SetAttribute('DefaultHex', BoolToStr(f_default_hex, '1', '0'));
  TDOMElement(structnode).SetAttribute('RLECompression', BoolToStr(f_rle_compression, '1', '0'));

  elementnodes := TDOMElement(structnode.AppendChild(TDOMNode(doc.CreateElement('Elements'))));

  rle_count := 0;
  for i := 0 to Count - 1 do
  begin
    if rle_count > 0 then begin
      Dec(rle_count);
      Continue;
    end;

    if f_rle_compression then
      for j := i to Count - 2 do
        if (element[j].Bytesize = element[j + 1].Bytesize) and
          (element[j].Name = element[j + 1].Name) and
          (element[j].display_method = element[j + 1].display_method) and
          (element[j].BackgroundColor = element[j + 1].BackgroundColor) and
          ((element[j].Bytesize + element[j].Offset) = element[j + 1].Offset) and
          (element[j].VarType = element[j + 1].VarType) and (element[j].child_struct = nil) and
          (element[j + 1].child_struct = nil) and (((element[j].CustomType = nil) and
          (element[j + 1].CustomType = nil)) or ((element[j].CustomType <> nil) and
          (element[j + 1].CustomType <> nil) and (element[j].CustomType.Name =
          element[j + 1].CustomType.Name))) then Inc(rle_count)
        else
          break;

    element[i].write_to_xml_node(elementnodes);

    if rle_count <> 0 then
      TDOMElement(elementnodes.LastChild).SetAttribute('RLECount', IntToStr(rle_count + 1));
  end;
end;

procedure t_dissected_struct.fill_delay_loaded_childstructs;
var
  i, j: integer;
  sn: string;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  beginUpdate;
  for i := 0 to Count - 1 do
  begin
    sn := element[i].delay_loaded_structname;
    if sn <> '' then
    begin

      for j := 0 to dissected_structs.Count - 1 do
      begin
        if t_dissected_struct(dissected_structs[j]).Name = sn then
        begin

          element[i].child_struct := t_dissected_struct(dissected_structs[j]);
          break;
        end;
      end;
    end
    else
    begin
      if (element[i].is_pointer) and (element[i].child_struct <> nil) and
        (not element[i].child_struct.is_in_global_struct_list) then
        element[i].child_struct.fill_delay_loaded_childstructs;
    end;
  end;
  endUpdate;
end;

procedure t_dissected_struct.set_do_not_save_local(state: boolean);
begin
  f_do_not_save_local := state;
  do_options_changed_notification;
end;

procedure t_dissected_struct.set_auto_create_structsize(size: integer);
begin
  f_auto_create_structsize := size;
  do_options_changed_notification;
end;

procedure t_dissected_struct.set_auto_create(state: boolean);
begin
  fAutoCreate := state;
  do_options_changed_notification;
end;

procedure t_dissected_struct.set_auto_destroy(state: boolean);
begin
  f_auto_destroy := state;
  do_options_changed_notification;
end;

procedure t_dissected_struct.setAutoFill(state: boolean);
begin
  fAutoFill := state;
  do_options_changed_notification;
end;

procedure t_dissected_struct.set_default_hex(state: boolean);
begin
  f_default_hex := state;
  do_options_changed_notification;
end;

procedure t_dissected_struct.set_rle_compression(state: boolean);
begin
  f_rle_compression := state;
  do_options_changed_notification;
end;

procedure t_dissected_struct.setup_default_settings;
var
  reg: Tregistry;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  fAutoCreate := True;
  f_auto_create_structsize := 4096;
  f_rle_compression := True;

  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData', False) then
    begin
      if reg.ValueExists('Autocreate') then fAutoCreate := reg.ReadBool('Autocreate');
      if reg.ValueExists('Autocreate Size') then
        f_auto_create_structsize := reg.ReadInteger('Autocreate Size');
      if reg.ValueExists('Autodestroy') then f_auto_destroy := reg.ReadBool('Autodestroy');
      if reg.ValueExists('Don''t save local') then
        f_do_not_save_local := reg.ReadBool('Don''t save local');
      if reg.ValueExists('Autofill') then fAutoFill := reg.ReadBool('Autofill');
      if reg.ValueExists('DefaultHex') then f_default_hex := reg.ReadBool('DefaultHex');

    end;
  finally
    FreeAndNil(reg);
  end;

end;

constructor t_dissected_struct.create_from_outdated_xml_node(structure: TDOMNode);
var
  tempnode: TDOMNode;
  elements: TDOMNode;
  element, tempelement: TDOMNode;
  i: integer;
  currentOffset: dword;
  find_offset: boolean;

  offset: integer;
  description: string;
  vartype: t_variable_type;
  bytesize: integer;
  display_method: tdisplay_method;
  child_struct: string;
  is_pointer: boolean;
  structurenr: integer;

  se: t_structelement;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  element_references := TList.Create;
  currentoffset := 0;

  self.Name := '';
  structelementlist := TList.Create;
  auto_create_structsize := 4096;
  setup_default_settings;

  beginupdate;
  try
    if structure.NodeName = 'Structure' then
    begin
      tempnode := structure.FindNode('Name');
      if tempnode <> nil then
        self.Name := tempnode.TextContent;

      elements := structure.FindNode('Elements');
      for i := 0 to elements.childnodes.Count - 1 do
      begin
        element := elements.ChildNodes[i];

        child_struct := '';
        find_offset := True;
        tempnode := element.FindNode('Offset');
        if tempnode <> nil then
        begin
          try
            offset := StrToInt(tempnode.textcontent);
            find_offset := False;
          except

          end;
        end;

        if find_offset then
          offset := currentoffset;

        tempnode := element.FindNode('Description');
        if tempnode <> nil then
          description := tempnode.TextContent;

        tempnode := element.FindNode('Structurenr');
        if tempnode <> nil then
        begin
          display_method := dt_unsigned_integer;
          structurenr := StrToInt(tempnode.TextContent);
          case structurenr of
            -1, -2, -3:
            begin
              vartype := vt_byte;
              bytesize := 1;

              if structurenr = -2 then
                display_method := dt_signed_integer
              else
              if structurenr = -3 then
                display_method := dt_hexadecimal;
            end;
            -4, -5, -6:
            begin
              vartype := vt_word;
              bytesize := 2;

              if structurenr = -5 then
                display_method := dt_signed_integer
              else
              if structurenr = -6 then
                display_method := dt_hexadecimal;
            end;
            -7, -8, -9:
            begin
              vartype := vt_dword;
              bytesize := 4;

              if structurenr = -8 then
                display_method := dt_signed_integer
              else
              if structurenr = -9 then
                display_method := dt_hexadecimal;
            end;
            -10, -11:
            begin
              vartype := vtQWord;
              bytesize := 8;

              if structurenr = -11 then
                display_method := dt_hexadecimal;
            end;
            -12:
            begin
              vartype := vt_single;
              bytesize := 4;
            end;
            -13:
            begin
              vartype := vt_double;
              bytesize := 8;
            end;
            -14:
            begin
              vartype := vtString;
            end;
            -15:
            begin
              vartype := vtUnicodeString;
            end;
          end;
        end;

        tempnode := element.FindNode('Bytesize');
        if tempnode <> nil then
          bytesize := StrToInt(tempnode.TextContent);

        se := addElement(description, offset, vartype, nil, bytesize, nil);
        se.display_method := display_method;

        currentoffset := offset + Bytesize;
      end;

    end;
  finally
    endupdate;
  end;
end;

constructor t_dissected_struct.create_from_xml_node(structure: TDOMNode);
var
  elementnodes, elementnode: TDOMElement;
  childnode: TDOMElement;
  i, j: integer;
  se: t_structelement;

  offset: integer;
  description: string;
  vartype: t_variable_type;
  customtype: t_custom_type;
  bytesize: integer;
  display_method: tdisplay_method;

  child_struct: t_dissected_struct;
  childname: string;
  child_struct_start_s: string;
  child_struct_start: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  element_references := TList.Create;

  self.Name := '';
  structelementlist := TList.Create;
  auto_create_structsize := 4096;
  setup_default_settings;

  beginUpdate;
  try
    if structure.NodeName = 'Structure' then
    begin
      self.Name := TDOMElement(structure).GetAttribute('Name');

      f_do_not_save_local := TDOMElement(structure).GetAttribute('DoNotSaveLocal') = '1';
      fAutoCreate := TDOMElement(structure).GetAttribute('AutoCreate') = '1';
      f_auto_create_structsize := StrToIntDef(TDOMElement(structure).GetAttribute(
        'AutoCreateStructsize'), 4096);
      f_auto_destroy := TDOMElement(structure).GetAttribute('AutoDestroy') = '1';
      fAutoFill := TDOMElement(structure).GetAttribute('AutoFill') = '1';
      f_default_hex := TDOMElement(structure).GetAttribute('DefaultHex') = '1';
      f_rle_compression := TDOMElement(structure).GetAttribute('RLECompression') = '1';

      elementnodes := TDOMElement(structure.FindNode('Elements'));
      if elementnodes <> nil then
      begin
        for i := 0 to elementnodes.ChildNodes.Count - 1 do
        begin
          elementnode := TDOMELement(elementnodes.ChildNodes[i]);

          if elementnode.Attributes.GetNamedItem('RLECount') = nil then
            structelementlist.Add(t_structelement.create_from_xml_element(self, elementnode))
          else
          begin
            for j := 1 to StrToInt(elementnode.GetAttribute('RLECount')) do
            begin
              se := t_structelement.create_from_xml_element(self, TDOMELement(elementnode));
              se.Offset := se.Offset + se.fbytesize * (j - 1);
              structelementlist.Add(se);
            end;
          end;

        end;

        sort_elements;
      end;
    end;
  finally
    endUpdate;
  end;
end;

constructor t_dissected_struct.Create(Name: string);
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  element_references := TList.Create;

  self.Name := Name;
  structelementlist := TList.Create;

  auto_create_structsize := 4096;
  setup_default_settings;

end;

destructor t_dissected_struct.Destroy;
var
  i, j: integer;
  se: t_structelement;
  node: t_structure_tree_node;
begin
  if MainThreadID <> GetCurrentThreadId then
    raise e_structure_exception.Create(rs_structure_access_outside_main_thread);

  beginUpdate;

  if element_references <> nil then
  begin

    while element_references.Count > 0 do
    begin
      se := t_structelement(element_references[0]);
      se.child_struct := nil;
    end;
    FreeAndNil(element_references);
  end;

  do_delete_struct_notification;

  if structelementlist <> nil then
  begin
    while structelementlist.Count > 0 do
      t_structelement(structelementlist.Items[0]).Free;

    FreeAndNil(structelementlist);
  end;

  remove_from_global_struct_list;

  if updatedelements <> nil then
    FreeAndNil(updatedelements);

  inherited Destroy;
end;

procedure t_struct_column.push_address;
begin
  backlist.Push(pointer(faddress));
end;

procedure t_struct_column.pop_address;
begin
  if can_pop_address then
    Address := ptruint(backlist.Pop);
end;

function t_struct_column.can_pop_address: boolean;
begin
  Result := backlist.Count > 0;
end;

procedure t_struct_column.setNewParent(group: t_struct_group);
var
  i: integer;
  oldparent: t_struct_group;
begin
  if group = parent then exit;

  oldparent := parent;
  i := parent.fcolumns.IndexOf(self);

  parent.fcolumns.Remove(self);

  if i < parent.fcolumns.Count then
    t_struct_column(parent.fcolumns[i]).set_anchors_for_pos(i);

  if parent.fcolumns.Count = 0 then
    parent.Free;

  parent := group;
  i := parent.fcolumns.Add(self);

  edt_address.parent := group.box;
  focused_shape.parent := group.box;
  if lblname <> nil then
    lblName.parent := group.box;

  set_anchors_for_pos(i);

  group.setPositions;
end;

procedure t_struct_column.delete_click(Sender: TObject);
begin
  if parent.parent.columnCount > 1 then
    Free;
end;

procedure t_struct_column.change_group_click(Sender: TObject);
var
  grouplist: TStringList;
  l: tfrm_selection_list;
  i: integer;

  g: t_struct_group;
  newname: string;
begin

  grouplist := TStringList.Create;
  for i := 0 to parent.parent.groupcount - 1 do
    grouplist.AddObject(parent.parent.group[i].groupname, parent.parent.group[i]);

  grouplist.AddObject(rs_sf2_new_group, nil);

  l := tfrm_selection_list.Create(parent.parent, grouplist);
  l.Caption := rs_sf2_group_picker;
  l.label1.Caption := rs_sf2_seclet_the_group_this_column_should_become_part_of;
  l.ItemIndex := 0;

  if (l.showmodal = mrOk) and (l.ItemIndex <> -1) then
  begin

    if grouplist.Objects[l.ItemIndex] = nil then
    begin
      newname := rs_sf2_group2 + IntToStr(parent.parent.groupcount + 1);
      if inputquery(rs_sf2_new_group2, rs_sf2_give_the_new_name, newname) then
        g := t_struct_group.Create(parent.parent, newname)
      else
        exit;
    end
    else
      g := t_struct_group(grouplist.Objects[l.ItemIndex]);

    setNewParent(g);
  end;
  FreeAndNil(l);
  FreeAndNil(grouplist);

end;

function t_struct_column.get_global_index: integer;
var
  i: integer;
begin

  Result := -1;
  for i := 0 to parent.parent.columnCount - 1 do
    if parent.parent.columns[i] = self then
    begin
      Result := i;
      exit;
    end;
end;

function t_struct_column.is_x_in_column(x: integer): boolean;
var
  i: integer;
  hsection: Theadersection;
begin

  i := get_global_index;
  hsection := parent.parent.header_control1.Sections[i + 1];
  Result := InRange(x, hsection.left, hsection.Right);
end;

procedure t_struct_column.focus;
begin
  focused := True;
end;

procedure t_struct_column.edt_address_enter(Sender: TObject);
begin
  focus;
end;

procedure t_struct_column.edtaddress_mousedown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  focus;
end;

function t_struct_column.getFocused: boolean;
begin
  Result := fFocused;
end;

procedure t_struct_column.setFocused(state: boolean);
var
  i, x: integer;
begin
  if fFocused = state then exit;

  if state then
  begin
    for i := 0 to parent.parent.columncount - 1 do
      if parent.parent.columns[i] <> self then
      begin
        parent.parent.columns[i].focused := False;
      end
      else
      begin
        if state and parent.parent.pnl_groups.HorzScrollBar.IsScrollBarVisible then
        begin

          x := parent.parent.columns[i].edit_left + parent.parent.columns[i].parent.GroupBox.left;

          if not InRange(x + parent.parent.columns[i].EditWidth div 2,
            parent.parent.pnl_groups.HorzScrollBar.Position, parent.parent.pnl_groups.ClientWidth) then
          begin
            parent.parent.pnl_groups.HorzScrollBar.Position := x - 5;
          end;

        end;
      end;
  end;

  focused_shape.Visible := state;
  fFocused := state;

  parent.parent.update_statusbar;
end;

procedure t_struct_column.clear_saved_state;
begin

  if fsavedstate <> nil then
  begin
    VirtualFreeEx(processhandle, fsavedstate, 0, MEM_RELEASE);
    fsavedstatesize := 0;
    fsavedstate := nil;
  end;

  mi_toggle_lock.Checked := False;
  mi_toggle_lock.Caption := rs_lock;

end;

function t_struct_column.getAddress: ptruint;
begin
  Result := faddress;
end;

procedure t_struct_column.setAddress(address: ptruint);
begin
  clear_saved_state;
  faddress := address;

  edt_address.Text := IntToHex(faddress, 8);
end;

function t_struct_column.get_address_text: string;
begin
  Result := edt_address.Text;
end;

procedure t_struct_column.set_address_text(address: string);
begin
  clear_saved_state;
  edt_address.Text := address;
  edt_address_change(nil);
end;

function t_struct_column.getName: string;
begin
  if lblname <> nil then
    Result := lblName.Caption
  else
    Result := '';
end;

procedure t_struct_column.take_snapshot_click(Sender: TObject);
begin
  if savedvalues = nil then
    savedvalues := TStringList.Create;

  parent.parent.getValues(savedvalues, self);
end;

procedure t_struct_column.clear_snapshot_click(Sender: TObject);
begin
  FreeAndNil(savedvalues);
end;

procedure t_struct_column.create_new_structure_from_snapshot(Sender: TObject);
var
  i: integer;
  newnameextra: string;
  newname: string;
  new_struct: t_dissected_struct;

  current_struct: t_dissected_struct;

  currentvalues: TStringList;
  node: t_structure_tree_node;

  oldse: t_structelement;
  newse: t_structelement;

  child_struct: t_dissected_struct;

  old_struct_to_new_struct_lookup: TMap;

  mi: TMapIterator;
begin
  newname := parent.parent.main_struct.Name + ' ';
  if tmenuitem(Sender).tag = 0 then
    newnameextra := rs_changes
  else
    newnameextra := rs_unchanged;

  newname := newname + ' ' + newnameextra;

  if InputQuery(rs_name_the_new_structure, rs_structure_name, newname) then
  begin
    currentvalues := TStringList.Create;
    parent.parent.getValues(currentvalues, self);

    if currentvalues.Count = savedvalues.Count then
    begin
      new_struct := t_dissected_struct.Create(newname);
      current_struct := new_struct;

      old_struct_to_new_struct_lookup := tmap.Create(ituPtrSize, sizeof(t_dissected_struct));
      old_struct_to_new_struct_lookup.Add(parent.parent.main_struct, new_struct);

      for i := 1 to savedvalues.Count - 1 do
      begin
        node := t_structure_tree_node(parent.parent.tv_structure_view.Items[i]);
        oldse := parent.parent.get_struct_element_from_node(node);

        if ((tmenuitem(Sender).tag = 0) and (savedvalues[i] <> currentvalues[i])) or
          ((tmenuitem(Sender).tag <> 0) and (savedvalues[i] = currentvalues[i])) or
          (oldse.child_struct <> nil) then
        begin

          if old_struct_to_new_struct_lookup.GetData(oldse.parent, current_struct) then
          begin
            if oldse.child_struct <> nil then
            begin
              if not old_struct_to_new_struct_lookup.GetData(oldse.child_struct, child_struct) then
              begin

                child_struct := t_dissected_struct.Create(oldse.child_struct.Name + ' ' + newnameextra);
                old_struct_to_new_struct_lookup.Add(oldse.child_struct, child_struct);
              end;
            end
            else
              child_struct := nil;

            current_struct.addElement(oldse.Name, oldse.Offset, oldse.VarType,
              oldse.CustomType, oldse.Bytesize, child_struct);
          end;
        end;
      end;

      new_struct.add_to_global_struct_list;
      FreeAndNil(old_struct_to_new_struct_lookup);

      with tfrm_structures2.Create(application) do
      begin
        initialaddress := Address;
        main_struct := new_struct;
        initialize_first_node;
        Show;
      end;
    end
    else
      MessageDlg(rs_the_structure_got_changed, mtError, [mbOK], 0);

    FreeAndNil(currentvalues);
  end;
end;

function t_struct_column.lock_address(shownaddress: ptruint; memoryblock: pointer;
  size: integer): boolean;
var
  x: ptruint;
begin
  Result := False;

  address := shownaddress;

  fsavedstatesize := size;
  fsavedstate := VirtualAllocEx(processhandle, nil, fsavedstatesize + 1, MEM_COMMIT or
    MEM_RESERVE, PAGE_READWRITE);
  if fsavedstate <> nil then
  begin

    x := 0;
    if WriteProcessMemory(processhandle, pointer(fsavedstate), memoryblock,
      fsavedstatesize, x) then
      Result := True
    else
    begin
      if x = 0 then
        VirtualFreeEx(processhandle, fsavedstate, 0, MEM_RELEASE)
      else
      begin
        Result := True;
        fsavedstatesize := x;
      end;
    end;
  end;

  mi_toggle_lock.Checked := Result;
  mi_toggle_lock.Caption := format(rs_sf2_shadowcopy_at, [inttohex(qword(fsavedstate), 8)]);
end;

function t_struct_column.saveState: boolean;
var
  buf: pointer;
  size: integer;
  x: ptruint;
begin
  clear_saved_state;
  Result := False;

  if parent.parent.main_struct <> nil then
    size := max(8192, parent.parent.main_struct.get_structure_size)
  else
    size := 8192;

  getmem(buf, size);
  try
    if readprocessmemory(processhandle, pointer(faddress), buf, size, x) then
      Result := lock_address(faddress, buf, x);
  finally
    FreeMemAndNil(buf);
  end;
end;

function t_struct_column.getSavedState: ptruint;
begin
  Result := ptruint(fsavedstate);
end;

function t_struct_column.get_saved_state_size: integer;
begin
  if fsavedstate <> nil then
    Result := fsavedstatesize
  else
    Result := 0;
end;

function t_struct_column.get_edit_width: integer;
begin
  if edt_address <> nil then
    Result := edt_address.Width
  else
    Result := 0;
end;

function t_struct_column.get_edit_left: integer;
begin
  if edt_address <> nil then
    Result := edt_address.left
  else
    Result := 0;
end;

procedure t_struct_column.edt_address_change(Sender: TObject);
var
  invalid_address: boolean;
  a: ptruint;
begin

  a := symhandler.get_address_from_name(edt_address.Text, False, invalid_address);

  if invalid_address then
    edt_address.Font.Color := clred
  else
  begin
    faddress := a;
    edt_address.Font.Color := clWindowText;
  end;

  parent.parent.tv_structure_view.Refresh;
end;

procedure t_struct_column.toggle_lock_click(Sender: TObject);
begin

  if not mi_toggle_lock.Checked then
    saveState
  else
    clear_saved_state;

  parent.parent.tv_structure_view.Refresh;
end;

procedure t_struct_column.cut_click(Sender: TObject);
begin
  edt_address.CutToClipboard;
end;

procedure t_struct_column.copy_click(Sender: TObject);
begin
  edt_address.CopyToClipboard;
end;

procedure t_struct_column.paste_click(Sender: TObject);
begin
  edt_address.PasteFromClipboard;
end;

procedure t_struct_column.spider_click(Sender: TObject);
var
  f: tfrm_string_pointer_scan;
  ss: ptruint;
begin
  f := tfrm_string_pointer_scan.Create(application);

  f.rb_datascan.Checked := True;
  f.edt_base.Text := edt_address.Text;
  ss := ptruint(getSavedState);

  f.cb_has_shadow.Checked := ss <> 0;

  if ss <> 0 then
  begin
    f.edt_shadow_address.Text := inttohex(ss, 8);
    f.edt_shadow_size.Text := IntToStr(get_saved_state_size);
  end;

  f.Show;
end;

procedure t_struct_column.set_caption_click(Sender: TObject);
var
  i: integer;
  newname: string;
begin
  parent.parent.AutoSize := False;

  newname := lblname.Caption;
  if InputQuery(rs_sf2_new_column_name, rs_sf2_what_name_should_this_column_have, newname) then
    lblname.Caption := newname;

  lblname.Visible := lblname.Caption <> '';

  if lblname.Width + 4 > edt_address.Width then
  begin
    edt_address.Width := lblname.Width + 4;
    focused_shape.Width := edt_address.Width + 2 * (focused_shape.Pen.Width);
  end;

  for i := 0 to parent.parent.columnCount - 1 do
    if parent.parent.columns[i] = self then
    begin
      parent.parent.header_control1.Sections[i + 1].Text := newname;
      break;
    end;

end;

procedure t_struct_column.MenuPopup(Sender: TObject);
begin
  miCut.Enabled := edt_address.SelLength > 0;
  miCopy.Enabled := edt_address.SelLength > 0;
  miPaste.Enabled := Clipboard.HasFormat(CF_TEXT);

  mi_take_snapshot.Visible := savedvalues = nil;
  mi_create_new_structure_from_changes.Visible := savedvalues <> nil;
  mi_create_new_structure_from_unchanged.Visible := savedvalues <> nil;
  mi_stop_difference_watch.Visible := savedvalues <> nil;
end;

procedure t_struct_column.set_proper_editbox_position;
begin

end;

procedure t_struct_column.set_saved_state(p: ptruint);
begin
  fsavedstate := pointer(p);
end;

procedure t_struct_column.set_anchors_for_pos(i: integer);
begin
  if i = 0 then
  begin
    edt_address.AnchorSideTop.control := parent.box;
    edt_address.AnchorSideTop.side := asrTop;
    edt_address.BorderSpacing.Top := 4;

    edt_address.AnchorSideLeft.control := parent.box;
    edt_address.AnchorSideLeft.side := asrLeft;
    edt_address.BorderSpacing.Left := 4;
  end
  else
  begin
    edt_address.AnchorSideTop.control := parent.columns[i - 1].edt_address;
    edt_address.AnchorSideTop.side := asrTop;
    edt_address.BorderSpacing.Top := 0;

    edt_address.AnchorSideLeft.control := parent.columns[i - 1].edt_address;
    edt_address.AnchorSideLeft.side := asrRight;
    edt_address.BorderSpacing.Left := 4;
  end;

  if focused_shape <> nil then
  begin
    focused_shape.AnchorSideLeft.Control := edt_address;
    focused_shape.AnchorSideLeft.Side := asrCenter;
    focused_shape.AnchorSideTop.Control := edt_address;
    focused_shape.AnchorSideTop.Side := asrCenter;
  end;

  if lblname <> nil then
  begin
    lblname.AnchorSideTop.Control := edt_address;
    lblname.AnchorSideTop.Side := asrBottom;
    lblname.AnchorSideLeft.control := edt_address;
    lblname.AnchorSideLeft.side := asrCenter;
  end;

end;

constructor t_struct_column.Create(parent: t_struct_group);
var
  hsection: THeaderSection;
  s: TMenuItem;
  i: integer;
  margin_size: integer;

  fsmultiplication: single;
begin
  if parent = nil then raise Exception.Create(rs_sf2t_struct_column_create_error);
  self.parent := parent;

  columneditpopupmenu := TPopupMenu.Create(parent.parent);

  mi_toggle_lock := TMenuItem.Create(columneditpopupmenu);
  mi_toggle_lock.Caption := rs_lock;
  mi_toggle_lock.OnClick := toggle_lock_click;
  columneditpopupmenu.Items.Add(mi_toggle_lock);

  mi_take_snapshot := TMenuItem.Create(columneditpopupmenu);
  mi_take_snapshot.Caption := rs_watch_for_changes;
  mi_take_snapshot.OnClick := take_snapshot_click;
  columneditpopupmenu.Items.Add(mi_take_snapshot);

  mi_create_new_structure_from_changes := TMenuItem.Create(columneditpopupmenu);
  mi_create_new_structure_from_changes.Caption := rs_create_new_structure_from_changed;
  mi_create_new_structure_from_changes.OnClick := create_new_structure_from_snapshot;
  mi_create_new_structure_from_changes.tag := 0;
  columneditpopupmenu.Items.Add(mi_create_new_structure_from_changes);

  mi_create_new_structure_from_unchanged := TMenuItem.Create(columneditpopupmenu);
  mi_create_new_structure_from_unchanged.Caption := rs_create_new_structure_from_unchanged;
  mi_create_new_structure_from_unchanged.OnClick := create_new_structure_from_snapshot;
  mi_create_new_structure_from_unchanged.tag := 1;
  columneditpopupmenu.Items.Add(mi_create_new_structure_from_unchanged);

  mi_stop_difference_watch := TMenuItem.Create(columneditpopupmenu);
  mi_stop_difference_watch.Caption := rs_stop_watch_for_changes;
  mi_stop_difference_watch.OnClick := clear_snapshot_click;
  columneditpopupmenu.Items.Add(mi_stop_difference_watch);

  mi_change_group := TMenuItem.Create(columneditpopupmenu);
  mi_change_group.Caption := rs_change_group2;
  mi_change_group.OnClick := change_group_click;
  columneditpopupmenu.Items.Add(mi_change_group);

  miDelete := TMenuItem.Create(columneditpopupmenu);
  miDelete.Caption := rs_delete_address;
  miDelete.OnClick := delete_click;
  columneditpopupmenu.Items.Add(miDelete);

  columneditpopupmenu.Items.AddSeparator;

  miCut := TMenuItem.Create(columneditpopupmenu);
  miCut.OnClick := cut_click;
  miCut.Caption := rs_cut;
  miCut.ShortCut := TextToShortCut('Ctrl+X');
  columneditpopupmenu.Items.Add(miCut);

  miCopy := TMenuItem.Create(columneditpopupmenu);
  miCopy.OnClick := copy_click;
  miCopy.Caption := rs_copy;
  miCopy.ShortCut := TextToShortCut('Ctrl+C');
  columneditpopupmenu.Items.Add(miCopy);

  miPaste := TMenuItem.Create(columneditpopupmenu);
  mipaste.OnClick := paste_click;
  mipaste.Caption := rs_paste;
  miPaste.ShortCut := TextToShortCut('Ctrl+V');
  columneditpopupmenu.Items.Add(miPaste);

  mi_spider := TMenuItem.Create(columneditpopupmenu);
  mi_spider.OnClick := spider_click;
  mi_spider.Caption := rs_spider;
  mi_spider.ShortCut := TextToShortCut('Ctrl+Alt+S');
  columneditpopupmenu.Items.Add(mi_spider);

  s := TMenuItem.Create(columneditpopupmenu);
  s.Caption := '-';
  columneditpopupmenu.Items.Add(s);

  mi_set_caption := TMenuItem.Create(columneditpopupmenu);
  mi_set_caption.OnClick := set_caption_click;
  mi_set_caption.Caption := rs_sf2_set_name_rename;
  mi_set_caption.ShortCut := TextToShortCut('Ctrl+R');
  columneditpopupmenu.Items.Add(mi_set_caption);

  columneditpopupmenu.OnPopup := MenuPopup;

  i := parent.fcolumns.add(self);

  focused_shape := TShape.Create(parent.parent);
  focused_shape.Shape := stRectangle;
  focused_shape.Visible := False;
  focused_shape.parent := parent.box;

  edt_address := TEdit.Create(parent.parent);
  edt_address.Tag := ptruint(self);
  edt_address.OnChange := edt_address_change;
  edt_address.PopupMenu := columneditpopupmenu;
  edt_address.OnEnter := edt_address_enter;
  edt_address.Parent := parent.box;
  edt_address.OnMouseDown := edtaddress_mousedown;

  edt_address.BorderSpacing.Bottom := 3;
  edt_address.BorderSpacing.Right := 4;

  {$ifdef windows}
  if WindowsVersion>=wvVista then
  begin
    margin_size:=sendmessage(edt_address.Handle, EM_GETMARGINS, 0,0);
    margin_size:=(margin_size shr 16)+(margin_size and $ffff);
  end
  else
  {$endif}
  margin_size := 8;

  edt_address.ClientWidth := parent.parent.Canvas.TextWidth('DDDDDDDDFFFF') + margin_size;
  edt_address.Constraints.MinWidth := edt_address.Width;

  focused_shape.Width := edt_address.Width + 2 * (focused_shape.Pen.Width);
  focused_shape.Height := edt_address.Height + 2 * (focused_shape.Pen.Width);

  hsection := parent.parent.header_control1.Sections.Add;
  hsection.Text := rs_address_value;
  hsection.Width := parent.parent.header_control1.Sections[
    parent.parent.header_control1.Sections.Count - 2].Width;
  hsection.MinWidth := 20;

  lblName := tlabel.Create(parent.parent);
  lblName.AutoSize := True;
  lblName.parent := edt_address.Parent;
  lblName.Alignment := taCenter;
  lblName.Visible := False;

  set_anchors_for_pos(i);

  parent.setPositions;
  Address := memory_browser.hexview.address;

  backlist := TStack.Create;

end;

destructor t_struct_column.Destroy;
var
  i: integer;
begin
  for i := 0 to parent.columnCount - 2 do
    if parent.columns[i] = self then
    begin
      parent.columns[i + 1].edt_address.BorderSpacing := edt_address.BorderSpacing;
      parent.columns[i + 1].edt_address.AnchorSideTop := edt_address.AnchorSideTop;
      parent.columns[i + 1].edt_address.AnchorSideLeft := edt_address.AnchorSideLeft;
      break;
    end;

  parent.fcolumns.remove(self);
  parent.parent.header_control1.Sections.Delete(parent.parent.header_control1.Sections.Count - 1);

  clear_saved_state;

  if edt_address <> nil then
    FreeAndNil(edt_address);

  if focused_shape <> nil then
    FreeAndNil(focused_shape);

  if lblname <> nil then
    FreeAndNil(lblname);

  if parent.fcolumns.Count = 0 then
  begin

    if parent.parent.fgroups.IndexOf(parent) <> -1 then
      FreeAndNil(parent);
  end;

  if backlist <> nil then
    FreeAndNil(backlist);

  if (self.parent <> nil) and (self.parent.parent <> nil) then
    self.parent.parent.FixPositions;
end;

procedure t_struct_group.addString(s: string);
begin
  if isempty then
  begin
    fcurrentString := s;
    isempty := False;
  end
  else
  if fcurrentString <> s then
    fMatches := False;
end;

procedure t_struct_group.Clear;
begin
  fMatches := True;
  isempty := True;
end;

procedure t_struct_group.setGroupName(newname: string);
begin
  groupbox.Caption := newname;
  fgroupname := newname;
end;

procedure t_struct_group.rename_click(Sender: TObject);
var
  newname: string;
begin
  newname := groupname;
  if inputquery(rs_sf2_rename_group, rs_sf2_give_the_new_name_for_the_group, newname) then
    groupname := newname;
end;

procedure t_struct_group.delete_click(Sender: TObject);
begin

  if parent.groupcount > 1 then
    Free;
end;

procedure t_struct_group.groupboxresize(Sender: TObject);
var
  i: integer;
  prefered_height: integer;
begin
  groupbox.OnResize := nil;
  prefered_height := 10;
  for i := 0 to parent.groupcount - 1 do
    prefered_height := max(parent.group[i].GroupBox.Height + 2, prefered_height);

  parent.pnl_groups.ClientHeight := prefered_height;

  groupbox.OnResize := groupboxresize;
end;

function t_struct_group.getColumnCount: integer;
begin
  Result := fcolumns.Count;
end;

function t_struct_group.getColumn(i: integer): t_struct_column;
begin
  Result := fcolumns[i];
end;

function t_struct_group.getParent: tfrm_structures2;
begin
  Result := parent;
end;

function t_struct_group.a_column_has_set_caption: boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to columnCount - 1 do
  begin
    if columns[i].lblName.Caption <> '' then
    begin
      Result := True;
      exit;
    end;
  end;
end;

procedure t_struct_group.setPositions;
begin

  parent.FixPositions;
end;

constructor t_struct_group.Create(parent: tfrm_structures2; GroupName: string);
var
  i: integer;
begin
  self.parent := parent;
  i := parent.fgroups.Add(self);

  fGroupName := groupname;

  fcolumns := TList.Create;

  grouppopup := Tpopupmenu.Create(parent);
  mi_rename := TmenuItem.Create(grouppopup);
  mi_rename.Caption := rs_sf2_rename;
  mi_rename.OnClick := rename_click;
  grouppopup.items.Add(mi_rename);

  miDelete := TMenuItem.Create(grouppopup);
  miDelete.Caption := rs_sf2_delete_group;
  miDelete.OnClick := delete_click;
  grouppopup.items.Add(miDelete);

  GroupBox := TGroupBox.Create(parent);
  GroupBox.Caption := groupname;
  GroupBox.Height := parent.pnl_groups.ClientHeight;
  groupbox.parent := parent.pnl_groups;
  groupbox.AutoSize := True;

  groupbox.OnResize := groupboxresize;

  groupbox.popupmenu := grouppopup;

  if i = 0 then
  begin
    groupbox.AnchorSideTop.Control := parent.pnl_groups;
    groupbox.AnchorSideTop.Side := asrTop;

    groupbox.AnchorSideLeft.Control := parent.pnl_groups;
    groupbox.AnchorSideLeft.Side := asrLeft;
  end
  else
  begin
    groupbox.AnchorSideTop.Control := parent.group[i - 1].GroupBox;
    groupbox.AnchorSideTop.Side := asrTop;

    groupbox.AnchorSideLeft.Control := parent.group[i - 1].GroupBox;
    groupbox.AnchorSideLeft.Side := asrRight;
    groupbox.BorderSpacing.Left := 8;
  end;

end;

destructor t_struct_group.Destroy;
var
  i: integer;
  g: tgroupbox;
begin

  i := parent.fgroups.IndexOf(self);
  if i < parent.fgroups.Count - 1 then
  begin

    g := t_struct_group(parent.fgroups[i + 1]).GroupBox;

    g.AnchorSideTop := groupbox.AnchorSideTop;
    g.AnchorSideLeft := groupbox.AnchorSideLeft;
    g.BorderSpacing.Left := groupbox.BorderSpacing.Left;
  end;

  parent.fgroups.Remove(self);

  while fcolumns.Count > 0 do
    t_struct_column(fcolumns[0]).Free;

  fcolumns.Clear;

  if groupbox <> nil then
    FreeAndNil(groupbox);

  if grouppopup <> nil then
    FreeAndNil(grouppopup);

  if fcolumns <> nil then
    FreeAndNil(fcolumns);

  inherited Destroy;
end;

procedure tfrm_structures2.tree_view_v_scroll(Sender: TObject);
begin
  refresh_visible_nodes;
end;

procedure tfrm_structures2.tree_view_h_scroll(Sender: TObject;
  scrolledleft, maxscrolledleft: integer);
begin

  header_control1.Left := -scrolledleft;
  header_control1.Width := tv_structure_view.clientwidth + maxscrolledleft + 100;

end;

procedure tfrm_structures2.FormDestroy(Sender: TObject);
var
  show_address: integer;
  descriptionsize: integer;
  autoguess: integer;
  defaultstructsize: integer;
  x: array of integer;
  s: THeaderSection;
begin
  if self = nil then exit;

  if frm_structures2 <> nil then
    frm_structures2.Remove(self);

  if mi_show_addresses.Checked then show_address := 1
  else
    show_address := 0;
  if mi_auto_create.Checked then autoguess := 1
  else
    autoguess := 0;

  descriptionsize := 100;
  if (header_control1 <> nil) and (header_control1.Sections.Count > 0) then
  begin
    s := header_control1.Sections[0];
    if s <> nil then
      descriptionsize := s.Width;
  end;

  setlength(x, 3);
  x[0] := show_address;
  x[1] := autoguess;
  x[2] := descriptionsize;
  SaveFormPosition(self, x);

  if frm_structures_new_structure <> nil then
    FreeAndNil(frm_structures_new_structure);

  if go_to_offset_history <> nil then
    FreeAndNil(go_to_offset_history);

end;

procedure tfrm_structures2.FormCreate(Sender: TObject);
var
  x: array of integer;
begin

  if frm_structures_config = nil then
    frm_structures_config := tfrm_structures_config.Create(application);

  tv_structure_view.Top := header_control1.top + header_control1.Height;
  tv_structure_view.left := 0;
  tv_structure_view.Width := clientwidth;
  tv_structure_view.Height := clientheight - tv_structure_view.Top;

  tv_structure_view.on_h_scroll := tree_view_h_scroll;
  tv_structure_view.on_v_scroll := tree_view_v_scroll;

  frm_structures2.Add(self);

  refresh_structure_list;

  fgroups := TList.Create;

  setlength(x, 3);
  if load_form_position(self, x) then
  begin
    loaded_position := True;
    if length(x) > 0 then
    begin
      mi_show_addresses.Checked := x[0] = 1;
      mi_auto_create.Checked := x[1] = 1;
      header_control1.Sections[0].Width := x[2];
    end;
  end;

  go_to_offset_history := TStringList.Create;

  setupColors;

end;

procedure tfrm_structures2.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := cafree;
end;

procedure tfrm_structures2.FormShow(Sender: TObject);
begin
  header_control1.Height := canvas.TextHeight('XgjQh' + header_control1.Sections[0].Text) + 4;
  if not loaded_position then
  begin
    header_control1.Sections[0].Width := canvas.textWidth('Offset - Description      ');
    Width := 5 * header_control1.Sections[0].Width;
    position := poDesigned;
    position := poScreenCenter;
  end;

  if (initialaddress <> 0) and (columnCount = 0) then
  begin
    addColumn;
    columns[0].setAddress(initialaddress);
    columns[0].setFocused(True);
    columns[0].edt_address.SetFocus;
  end;

  tv_structure_view.Font.Height := GetFontData(font.handle).Height;
  if tv_structure_view.Font.Height > -15 then
    tv_structure_view.Font.Height := -15;

  if (frm_structures_config <> nil) and (frm_structures_config.customfont) then
    tv_structure_view.font.Assign(frm_structures_config.GroupBox1.Font);

end;

procedure tfrm_structures2.header_control1_section_resize(HeaderControl: TCustomHeaderControl;
  Section: THeaderSection);
begin
  setup_first_node_length;
  tv_structure_view.ReAlign;

  HeaderControl.Left := -tv_structure_view.scrolledleft;

end;

procedure tfrm_structures2.header_control1_section_separator_dbl_click(
  HeaderControl: TCustomHeaderControl; Section: THeaderSection);
var
  maxWidth, index, nodeWidth: integer;
  node: t_structure_tree_node;
  show_address: boolean;
begin

  show_address := mi_show_addresses.Checked;

  if tv_structure_view.items.Count > 0 then
  begin

    maxWidth := 0;

    for index := 0 to tv_structure_view.items.Count - 1 do
    begin

      node := t_structure_tree_node(tv_structure_view.items[index]);

      nodeWidth := get_node_section_width(show_address, node, Section);

      maxWidth := Max(maxWidth, nodeWidth);

    end;

    Section.Width := maxWidth + 10;
  end;
end;

function tfrm_structures2.get_node_section_width(const show_address: boolean;
  const node: t_structure_tree_node; var Section: THeaderSection): integer;
var
  section_column: t_struct_column;
  stringValue: string;
  struct_element: t_structelement;
  textrect: trect;
begin

  struct_element := get_struct_element_from_node(node);

  if Section.Index = 0 then
  begin

    stringValue := get_displayed_description(struct_element);

    textrect := node.DisplayRect(True);

    Result := textrect.left + tv_structure_view.Canvas.TextWidth(stringValue);

  end
  else
  begin

    set_current_node_strings_in_columns(node, struct_element);

    section_column := columns[Section.Index - 1];

    if show_address then
      stringValue := section_column.current_node_address
    else
      stringValue := '';

    stringValue := stringValue + section_column.current_node_value;

    Result := tv_structure_view.Canvas.TextWidth(stringValue);

  end;
end;

procedure tfrm_structures2.header_control1_section_track(HeaderControl: TCustomHeaderControl;
  Section: THeaderSection; Width: integer; State: TSectionTrackState);
var
  x: integer;
  s: string;
begin
  if gettickcount > lastresizecheck + 50 then
  begin
    lastresizecheck := GetTickCount;
    setup_first_node_length;
    tv_structure_view.ReAlign;

    HeaderControl.Left := -tv_structure_view.scrolledleft;
  end;

  tv_structure_view.Repaint;
end;

procedure tfrm_structures2.refresh_visible_nodes;
begin
  tv_structure_view.Repaint;
end;

procedure tfrm_structures2.get_pointer_from_node(node: t_structure_tree_node;
  column: t_struct_column; var baseaddress: ptruint; var offsetlist: toffset_list);
var
  i: integer;
  lastoffsetentry: integer;
  offset0: integer;
  prevnode: t_structure_tree_node;
  displacement: integer;

  parentelement: t_structelement;
  n: t_structelement;
begin
  baseaddress := column.Address;
  setlength(offsetlist, 0);

  if (node = nil) or (node.level = 0) then exit;

  setlength(offsetlist, node.Level - 1);
  lastoffsetentry := node.level - 2;

  i := 0;
  while node.level > 1 do
  begin
    prevnode := t_structure_tree_node(node.parent);

    parentelement := get_struct_element_from_node(prevnode);
    if parentelement <> nil then
      displacement := parentelement.child_struct_start
    else
      displacement := 0;

    {$ifdef NESTEDSTRUCTURES}
    if parentelement.nested_structure then
    begin
      n:=get_struct_element_from_node(node);
      if n<>nil then
        inc(baseaddress,n.Offset);

      node:=prevnode;
      continue;
    end;
    {$endif}

    n := get_struct_element_from_node(node);
    if n = nil then
    begin
      baseaddress := 0;
      setlength(offsetlist, 0);
      exit;
    end;

    offsetlist[i] := n.Offset - displacement;
    Inc(i);

    node := prevnode;
  end;

  {$ifdef NESTEDSTRUCTURES}
  setlength(offsetlist,i);
  {$endif}

  Inc(baseaddress, get_struct_element_from_node(node).Offset);
end;

function get_pointer_address_override(c: t_struct_column; address: ptruint;
  const offsets: array of integer; var hasError: boolean): ptruint;
var
  real_address, realaddress2: PtrUInt;
  Count: ptruint;
  check: boolean;
  i: integer;

  savedstate: ptruint;
begin
  savedstate := ptruint(c.getSavedState);
  realaddress2 := address;

  for i := length(offsets) - 1 downto 0 do
  begin
    real_address := 0;
    if (savedstate <> 0) and (InRangeX(realaddress2, c.Address, c.address +
      c.get_saved_state_size)) then
      realaddress2 := realaddress2 + (savedstate - c.address);

    check := readprocessmemory(processhandle, pointer(realaddress2), @real_address,
      processhandler.pointersize, Count);
    if check and (Count = processhandler.pointersize) then
      realaddress2 := real_address + offsets[i]
    else
    begin
      hasError := True;
      Result := 0;

      exit;
    end;
  end;

  Result := realAddress2;

  hasError := False;
end;

function tfrm_structures2.get_address_from_node(node: t_structure_tree_node;
  column: t_struct_column; var hasError: boolean): ptruint;
var
  baseaddress: ptruint;
  offsets: array of integer;
begin
  get_pointer_from_node(node, column, baseaddress, offsets);
  Result := get_pointer_address_override(column, baseaddress, offsets, hasError);
end;

procedure tfrm_structures2.set_current_node_strings_in_columns(node: t_structure_tree_node;
  element: t_structelement; highlighted: boolean = False);
var
  i: integer;
  error: boolean;
  address, displayaddress: ptruint;

  groupvalue: string;
  allmatch: boolean;
  allsame: boolean;

  c: t_struct_column;
  savedstate: ptruint;
  everythinghex: boolean;
begin
  if element <> nil then
  begin
    for i := 0 to groupcount - 1 do
      group[i].Clear;

    everythinghex := mi_everything_hex.Checked;

    for i := 0 to columnCount - 1 do
    begin
      c := columns[i];

      displayaddress := get_address_from_node(node, columns[i], error);

      savedstate := ptruint(c.getSavedState);
      address := displayaddress;

      if (savedstate <> 0) and (InRangeX(address, c.Address, c.address + c.get_saved_state_size)) then
        address := address + (savedstate - c.address);

      if not error then
      begin
        c.current_node_address := inttohex(displayaddress, 1) + ' : ';
        c.current_node_value := element.getValue(address, False, everythinghex);
      end
      else
      begin
        c.current_node_address := '??? : ';
        c.current_node_value := '???';
      end;

      c.parent.addString(c.current_node_value);
    end;

    allmatch := True;
    allsame := True;

    groupvalue := '';
    for i := 0 to groupcount - 1 do
    begin
      if not group[i].Matches then
      begin
        allmatch := False;
        allsame := False;
        break;
      end;

      if i = 0 then
        groupvalue := group[0].currentString
      else
      begin
        if groupvalue <> group[i].currentString then
          allsame := False;
      end;
    end;

    for i := 0 to columncount - 1 do
    begin
      c := columns[i];

      if c.parent.Matches then
      begin
        if not highlighted then
          c.current_node_color := fMatchColor
        else
          c.current_node_color := f_match_color_highlighted;

        if (groupcount > 1) and allmatch then
        begin
          if allsame then
          begin
            if not highlighted then
              c.current_node_color := f_all_match_color_same
            else
              c.current_node_color := f_all_match_color_same_highlighted;
          end
          else
          begin
            if not highlighted then
              c.current_node_color := f_all_match_color_diff
            else
              c.current_node_color := f_all_match_color_diff_highlighted;
          end;
        end;
      end
      else
      begin
        if not highlighted then
          c.current_node_color := f_no_match_color
        else
          c.current_node_color := f_no_match_color_highlighted;
      end;
    end;

  end
  else
  begin

    for i := 0 to columnCount - 1 do
    begin
      c := columns[i];
      if not highlighted then
        c.current_node_color := tv_structure_view.BackgroundColor
      else
        c.current_node_color := tv_structure_view.SelectionColor;

      c.current_node_value := '';
      c.current_node_address := '';
    end;
  end;
end;

procedure tfrm_structures2.setup_node_with_element(node: t_structure_tree_node;
  element: t_structelement);
begin
  tv_structure_view.OnCollapsing := nil;
  tv_structure_view.OnCollapsed := nil;

  try
    node.element := element;
    node.DeleteChildren;
    node.HasChildren := element.is_pointer;
  finally
    tv_structure_view.OnCollapsing := tv_structure_view_collapsing;
    tv_structure_view.OnCollapsed := tv_structure_view_collapsed;
  end;
end;

procedure tfrm_structures2.fill_treenode_with_struct_data(currentnode: t_structure_tree_node);
var
  struct: t_dissected_struct;
  se: t_structelement;
  newnode: t_structure_tree_node;
  i: integer;
  startindex: integer;
begin
  tv_structure_view.OnExpanded := nil;
  tv_structure_view.OnExpanding := nil;
  tv_structure_view.OnCollapsed := nil;
  tv_structure_view.OnCollapsing := nil;

  tv_structure_view.BeginUpdate;
  if currentnode.haschildren then
    currentnode.DeleteChildren;

  struct := currentnode.childnodestruct;

  if struct <> nil then
  begin

    startindex := 0;
    se := get_struct_element_from_node(currentnode);
    if (se <> nil) and (se.child_struct_start <> 0) then
      startindex := struct.get_index_of_offset(se.child_struct_start);

    for i := startindex to struct.Count - 1 do
    begin
      newnode := t_structure_tree_node(tv_structure_view.Items.AddChild(currentnode, ''));
      setup_node_with_element(newnode, struct[i]);
    end;

    if currentnode.haschildren then
      currentnode.Expand(False);
  end;

  tv_structure_view.EndUpdate;

  tv_structure_view.OnExpanded := TTVExpandedEvent(tv_structure_view_expanded);
  tv_structure_view.OnExpanding := TTVExpandingEvent(tv_structure_view_expanding);
  tv_structure_view.OnCollapsed := TTVExpandedEvent(tv_structure_view_collapsed);
  tv_structure_view.OnCollapsing := TTVCollapsingEvent(tv_structure_view_collapsing);
end;

procedure tfrm_structures2.tv_structure_view_collapsed(Sender: TObject; Node: TTreeNode);
begin
  if t_structure_tree_node(node).element.is_pointer then
    node.HasChildren := True;
end;

procedure tfrm_structures2.tv_structure_view_collapsing(Sender: TObject;
  Node: TTreeNode; var AllowCollapse: boolean);
begin
  AllowCollapse := node.level > 0;

end;

procedure tfrm_structures2.tv_structure_view_expanded(Sender: TObject; Node: TTreeNode);
var
  n: t_structure_tree_node;
begin
  n := t_structure_tree_node(node);
  if n.childnodestruct <> nil then
    fill_treenode_with_struct_data(n);
end;

procedure tfrm_structures2.tv_structure_view_expanding(Sender: TObject;
  Node: TTreeNode; var AllowExpansion: boolean);
var
  n: t_structelement;
  error: boolean;

  address, address2: ptruint;
  c: t_struct_column;
  x: ptruint;
  temp: byte;
  savedstate: PtrUInt;
  struct_name: string;
  _node: t_structure_tree_node;
begin
  _node := t_structure_tree_node(node);
  AllowExpansion := True;
  n := get_struct_element_from_node(_node);

  if (n <> nil) and (n.expand_changes_address) then
  begin

    AllowExpansion := False;

    c := get_focused_column;
    address := get_address_from_node(_node, c, error);
    if not error then
    begin

      address2 := 0;
      if ReadProcessMemory(processhandle, pointer(address), @address2,
        processhandler.pointersize, x) then
      begin
        if ReadProcessMemory(processhandle, pointer(address2), @address2, 1, x) then
        begin
          c := get_focused_column;
          c.push_address;
          c.Address := address2 - n.child_struct_start;
          main_struct := n.child_struct;
        end;
      end;
    end;

    exit;
  end;

  if (n <> nil) and (n.is_pointer) and (n.child_struct = nil) then
  begin
    if mi_auto_create.Checked then
    begin

      c := get_focused_column;
      if c = nil then
        c := columns[0];

      address := get_address_from_node(_node, c, error);

      savedstate := ptruint(c.getSavedState);
      if (savedstate <> 0) and (InRangeX(address, c.Address, c.address + c.get_saved_state_size)) then
        address := address + (savedstate - c.address);

      if not error then
      begin

        if ReadProcessMemory(processhandle, pointer(address), @address,
          processhandler.pointersize, x) then
        begin

          if (savedstate <> 0) and (InRangeX(address, c.Address, c.address +
            c.get_saved_state_size)) then
            address := address + (savedstate - c.address);

          if ReadProcessMemory(processhandle, pointer(address), @temp, 1, x) then
          begin
            struct_name := lookup_structure_name(address,
              rs_sf2_autocreated_from + inttohex(address, 8));
            n.auto_create_child_struct(struct_name, address);
          end
          else
            error := True;
        end
        else
          error := True;
      end;

      AllowExpansion := not error;
    end
    else
      AllowExpansion := False;

  end;
end;

function tfrm_structures2.get_main_struct: t_dissected_struct;
begin
  Result := main_struct;
end;

function tfrm_structures2.get_horizontal_scrollbar_string: string;
var
  i: integer;
  s: THeaderSection;
  totalwidth: integer;
  currentwidth: integer;
begin
  currentwidth := 0;
  Result := '';
  s := header_control1.Sections[header_control1.Sections.Count - 1];
  totalwidth := s.Left + s.Width;

  while currentwidth < totalwidth do
  begin
    Result := Result + '    ';
    currentwidth := tv_structure_view.Canvas.GetTextWidth(Result);
  end;

end;

procedure tfrm_structures2.setup_first_node_length;
begin
  if tv_structure_view.items.Count > 0 then
    tv_structure_view.Items[0].Text := get_horizontal_scrollbar_string;
end;

function tfrm_structures2.initialize_first_node: t_structure_tree_node;
var
  tn: t_structure_tree_node;
  se: t_structelement;
begin
  Result := nil;
  tv_structure_view.Items.Clear;
  if main_struct <> nil then
  begin
    tn := t_structure_tree_node(tv_structure_view.Items.Add(nil, ''));
    se := t_structelement.Create(nil);
    se.child_struct := main_struct;
    tn.element := se;
    tn.HasChildren := True;
    tn.Expand(False);

    setup_first_node_length;

    Result := tn;
  end;
end;

procedure tfrm_structures2.on_struct_list_change;
begin
  refresh_structure_list;
end;

procedure tfrm_structures2.on_added_to_struct_list(Sender: t_dissected_struct);
begin
  refresh_structure_list;
end;

procedure tfrm_structures2.on_removed_from_struct_list(Sender: t_dissected_struct);
begin
  refresh_structure_list;
end;

procedure tfrm_structures2.on_structure_delete(Sender: t_dissected_struct);
var
  n: t_structure_tree_node;
begin
  if Sender = main_struct then
  begin
    main_struct := nil;
    tv_structure_view.Items.Clear;
  end
  else
  begin
    tv_structure_view.OnCollapsing := nil;
    tv_structure_view.OnCollapsed := nil;

    try
      n := t_structure_tree_node(tv_structure_view.Items.GetFirstNode);

      while n <> nil do
      begin
        if n.childnodestruct = Sender then
        begin
          n.Collapse(True);
          n.DeleteChildren;
        end;
        n := t_structure_tree_node(n.GetNext);
      end;

    finally
      tv_structure_view.OnCollapsing := tv_structure_view_collapsing;
      tv_structure_view.OnCollapsed := tv_structure_view_collapsed;
    end;
  end;
end;

procedure tfrm_structures2.on_struct_options_change(Sender: t_dissected_struct);
begin
  if main_struct = Sender then
    update_current_struct_options;
end;

function tfrm_structures2.define_new_structure_dialog(recommended_size: integer = 4096):
t_dissected_struct;
var
  {$ifdef windows}
  addressdata: t_address_data;

  has_address_data: boolean;
  {$endif}
  i: integer;

  used_override: boolean;
  a: ptruint;

  struct_name: string;
  guess_field_types, use_auto_types: boolean;
  guess_size: integer;
  found: boolean;
  pos: integer;

  cname: string;
begin
  Result := nil;
  if columnCount > 0 then
  begin

    {$ifdef windows}

    has_address_data:=symhandler.get_layout_from_address(t_struct_column(columns[0]).getAddress, addressdata);

    if has_address_data then
      struct_name:=addressdata.typedata.classname
    else
    if get_rtti_class_name(t_struct_column(columns[0]).getAddress,cname) then
      struct_name:=cname
    else
    {$endif}
    begin

      struct_name := rs_unnamed_structure;

      for i := 0 to length(structure_name_lookups) - 1 do
      begin
        if assigned(structure_name_lookups[i]) then
        begin
          a := t_struct_column(columns[0]).getAddress;
          if structure_name_lookups[i](a, struct_name) then
          begin
            t_struct_column(columns[0]).setAddress(a);
            break;
          end;
        end;
      end;
    end;

    if struct_name <> rs_unnamed_structure then
    begin
      for i := 0 to dissected_structs.Count - 1 do
        if t_dissected_struct(dissected_structs[i]).Name = struct_name then
        begin
          if messagedlg(format(rs_struct_already_exists, [struct_name]), mtWarning,
            [mbYes, mbNo], 0) = mrNo then
          begin
            main_struct := t_dissected_struct(dissected_structs[i]);
            initialize_first_node;
            update_current_struct_options;
            exit;
          end;
          break;
        end;
    end;

    if frm_structures_new_structure = nil then
      frm_structures_new_structure := tfrm_structures_new_structure.Create(self);

    frm_structures_new_structure.set_struct_name(struct_name);
    if frm_structures_new_structure.ShowModal <> mrOk then exit;
    struct_name := frm_structures_new_structure.struct_name;
    guess_field_types := frm_structures_new_structure.guess_field_types;
    use_auto_types := frm_structures_new_structure.use_auto_types;
    guess_size := frm_structures_new_structure.get_guess_size;

    main_struct := nil;
    tv_structure_view.items.Clear;
    main_struct := t_dissected_struct.Create(struct_name);

    if guess_field_types then
    begin
      {$ifdef windows}
      if has_address_data then
      begin

        t_struct_column(columns[0]).setAddress(addressdata.startaddress);
        main_struct.fill_from_dot_net_address_data(addressdata);
      end
      else
      {$endif}
      begin

        used_override := False;

        for i := 0 to length(structure_dissect_overrides) - 1 do
        begin
          if assigned(structure_dissect_overrides[i]) then
          begin
            a := t_struct_column(columns[0]).getAddress;
            used_override := structure_dissect_overrides[i](main_struct, a);
            if used_override then break;
          end;
        end;

        if not used_override then
        begin
          if t_struct_column(columns[0]).getSavedState = 0 then
            main_struct.auto_guess_struct(t_struct_column(columns[0]).getAddress, 0, guess_size)
          else
            main_struct.auto_guess_struct(ptruint(t_struct_column(columns[0]).getSavedState),
              0, min(guess_size, t_struct_column(columns[0]).get_saved_state_size));
        end;
      end;
    end;

    main_struct.add_to_global_struct_list;
    update_current_struct_options;

    Result := main_struct;
  end;
end;

function tfrm_structures2.define_new_structure(recommended_size: integer = 4096): t_dissected_struct;
var
  struct_name: string;
  auto_fill_in: integer;
  s_struct_size: string;
  structsize: integer;

  {$ifdef windows}
  addressdata: t_address_data;
  has_address_data: boolean;
  {$endif}
  i: integer;

  used_override: boolean;
  a: ptruint;
begin
  Result := nil;
  if columnCount > 0 then
  begin
    {$ifdef windows}
    has_address_data:=symhandler.get_layout_from_address(t_struct_column(columns[0]).getAddress, addressdata);

    if has_address_data then
      struct_name:=addressdata.typedata.classname
    else
    {$endif}
    begin

      struct_name := rs_unnamed_structure;

      for i := 0 to length(structure_name_lookups) - 1 do
      begin
        if assigned(structure_name_lookups[i]) then
        begin
          a := t_struct_column(columns[0]).getAddress;
          if structure_name_lookups[i](a, struct_name) then
          begin
            t_struct_column(columns[0]).setAddress(a);
            break;
          end;
        end;
      end;
    end;

    if not inputquery(rs_structure_define, rs_give_the_name_for_this_structure, struct_name) then
      exit;

    if struct_name <> rs_unnamed_structure then
    begin
      for i := 0 to dissected_structs.Count - 1 do
        if t_dissected_struct(dissected_structs[i]).Name = struct_name then
        begin
          if messagedlg(format(rs_struct_already_exists, [struct_name]), mtWarning,
            [mbYes, mbNo], 0) <> mrYes then exit
          else
            break;
        end;
    end;

    auto_fill_in := messagedlg(rs_do_you_want_debloat_engine_to_try_and_fill_in_the_most_basic_type,
      mtConfirmation, [mbYes, mbNo, mbCancel], 0);
    if auto_fill_in = mrCancel then exit;

    main_struct := nil;
    tv_structure_view.items.Clear;

    main_struct := t_dissected_struct.Create(struct_name);

    if auto_fill_in = mrYes then
    begin
      {$ifdef windows}
      if has_address_data then
      begin
        t_struct_column(columns[0]).setAddress(addressdata.startaddress);
        main_struct.fill_from_dot_net_address_data(addressdata);
      end
      else
      {$endif}
      begin
        used_override := False;
        for i := 0 to length(structure_dissect_overrides) - 1 do
        begin
          if assigned(structure_dissect_overrides[i]) then
          begin
            a := t_struct_column(columns[0]).getAddress;
            used_override := structure_dissect_overrides[i](main_struct, a);
            if used_override then break;
          end;
        end;

        if not used_override then
        begin
          s_struct_size := IntToStr(recommended_size);
          if not inputquery(rs_structure_define,
            rs_please_give_a_starting_size_of_the_struct_you_can_change_this, s_struct_size) then exit;
          structsize := StrToInt(s_struct_size);

          if t_struct_column(columns[0]).getSavedState = 0 then
            main_struct.auto_guess_struct(t_struct_column(columns[0]).getAddress, 0, structsize)
          else
            main_struct.auto_guess_struct(ptruint(t_struct_column(columns[0]).getSavedState),
              0, min(structsize, t_struct_column(columns[0]).get_saved_state_size));
        end;
      end;
    end;

    main_struct.add_to_global_struct_list;
    update_current_struct_options;

    Result := main_struct;

  end;

end;

procedure tfrm_structures2.definenewstructure1_click(Sender: TObject);
begin
  define_new_structure_dialog(4096);
end;

function tfrm_structures2.get_struct_element_from_node(node: t_structure_tree_node):
t_structelement;
begin
  if node = nil then exit(nil);
  if node.level = 0 then exit(nil);
  Result := node.element;
end;

function tfrm_structures2.get_struct_from_node(node: t_structure_tree_node): t_dissected_struct;
begin
  if node = nil then exit(main_struct);
  if node.element = nil then exit(nil);

  Result := node.element.parent;
end;

function tfrm_structures2.get_child_struct_from_node(node: t_structure_tree_node):
t_dissected_struct;
begin
  if node = nil then exit;

  Result := node.element.child_struct;
end;

procedure tfrm_structures2.change_nodes;
var
  s, struct_element: t_structelement;
  n: t_structure_tree_node;
  i: integer;
  ei: tfrm_structures2_element_info;
begin
  n := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
  if n = nil then exit;

  struct_element := get_struct_element_from_node(n);
  if struct_element = nil then exit;

  ei := tfrm_structures2_element_info.Create(self);

  with ei do
  begin
    description := struct_element.Name;
    offset := struct_element.offset;
    vartype := struct_element.vartype;
    customtype := struct_element.CustomType;
    backgroundcolor := struct_element.BackgroundColor;

    bytesize := struct_element.bytesize;
    child_struct := struct_element.child_struct;
    hexadecimal := struct_element.display_method = dt_hexadecimal;
    signed := struct_element.display_method = dt_signed_integer;
    {$ifdef NESTEDSTRUCTURES}
    nested:=struct_element.nested_structure;
    {$endif}

    expand_changes_address := struct_element.expand_changes_address;

    if tv_structure_view.SelectionCount > 1 then
      edt_offset.Enabled := False;

    child_struct_start := struct_element.child_struct_start;

    changed_description := False;
    changed_offset := False;
    changed_hexadecimal := False;
    changed_signed := False;
    changed_vartype := False;
    changed_byte_size := False;
    changed_background_color := False;
    changed_child_struct := False;
    changedchild_struct_start := False;

    if showmodal = mrOk then
    begin
      for i := 0 to tv_structure_view.SelectionCount - 1 do
      begin
        tv_structure_view.Selections[i].Collapse(True);

        struct_element := get_struct_element_from_node(t_structure_tree_node(
          tv_structure_view.Selections[i]));
        if struct_element = nil then continue;

        struct_element.parent.beginUpdate;
        try
          struct_element.expand_changes_address := expand_changes_address;

          if changed_description then
            struct_element.Name := description;

          if tv_structure_view.SelectionCount = 1 then
            struct_element.offset := offset;

          if changed_vartype then
          begin
            struct_element.vartype := vartype;
            struct_element.CustomType := customtype;
            {$ifdef NESTEDSTRUCTURES}
            struct_element.nested_structure:=nested;
            {$endif}
          end;

          if changed_byte_size then
            struct_element.bytesize := bytesize;

          if changed_background_color then
            struct_element.BackgroundColor := backgroundColor;

          if changed_child_struct then
            struct_element.child_struct := child_struct;

          if changed_hexadecimal or changed_signed then
          begin
            if hexadecimal then
              struct_element.display_method := dt_hexadecimal
            else
            if signed then
              struct_element.display_method := dt_signed_integer
            else
              struct_element.display_method := dt_unsigned_integer;
          end;

          if changedchild_struct_start then
            struct_element.child_struct_start := child_struct_start;

          if (struct_element.VarType <> vtPointer) and (not mi_auto_destroy_local.Checked) then
          begin
            if (struct_element.child_struct <> nil) and
              (not struct_element.child_struct.is_in_global_struct_list) then
            begin

              struct_element.child_struct.Free;
            end;

            struct_element.child_struct := nil;
            struct_element.child_struct_start := 0;
          end;

        finally
          struct_element.parent.endupdate;
        end;

      end;
    end;

  end;

  FreeAndNil(ei);
end;

procedure tfrm_structures2.add_from_node(n: t_structure_tree_node; as_child: boolean = False);
var
  struct: t_dissected_struct;
  struct_element: t_structelement;

  ei: tfrm_structures2_element_info;
begin
  if as_child then
    struct := get_child_struct_from_node(n)
  else
    struct := get_struct_from_node(n);

  if struct <> nil then
  begin
    ei := tfrm_structures2_element_info.Create(self);
    with ei do
    begin

      struct_element := get_struct_element_from_node(n);

      if struct_element <> nil then
      begin

        vartype := struct_element.VarType;
        customtype := struct_element.CustomType;
        bytesize := struct_element.Bytesize;
        signed := struct_element.display_method = dt_signed_integer;

        if struct.default_hex and (vartype in [vt_byte..vtQword, vt_byte_array]) then
          hexadecimal := struct.default_hex
        else
          hexadecimal := struct_element.display_method = dt_hexadecimal;

      end
      else
      begin
        vartype := vt_dword;
        hexadecimal := struct.default_hex;
      end;

      if as_child then
        struct_element := nil
      else
        struct_element := get_struct_element_from_node(n);

      if struct_element = nil then
        offset := struct.get_structure_size
      else
        offset := struct_element.Offset + struct_element.Bytesize;

      if showmodal = mrOk then
      begin
        struct_element := struct.addElement(description, offset, vartype, customtype,
          bytesize, child_struct);
        if hexadecimal then
          struct_element.display_method := dt_hexadecimal
        else
        if signed then
          struct_element.display_method := dt_signed_integer
        else
          struct_element.display_method := dt_unsigned_integer;

        {$ifdef NESTEDSTRUCTURES}
        struct_element.nested_structure:=nested;
        {$endif}

        if not as_child then
        begin
          if (n = nil) or (n.level = 0) then
            n := t_structure_tree_node(tv_structure_view.Items.GetFirstNode)
          else
            n := t_structure_tree_node(n.parent);
        end;

        struct_element.BackgroundColor := backgroundColor;
        struct_element.expand_changes_address := expand_changes_address;

        if struct_element.index < n.Count then
          tv_structure_view.Items.SelectOnlyThis(n.Items[struct_element.Index]);
      end;
    end;

    ei.Free;
    ei := nil;
  end;

end;

procedure tfrm_structures2.mi_change_element_click(Sender: TObject);
begin
  change_nodes;
end;

procedure tfrm_structures2.mi_add_child_element_click(Sender: TObject);
begin
  add_from_node(t_structure_tree_node(tv_structure_view.GetLastMultiSelected), True);
end;

procedure tfrm_structures2.mi_add_element_click(Sender: TObject);
begin
  add_from_node(t_structure_tree_node(tv_structure_view.GetLastMultiSelected));
end;

procedure tfrm_structures2.mi_show_addresses_click(Sender: TObject);
begin
  refresh_visible_nodes;
end;

procedure tfrm_structures2.mi_update_offsets_click(Sender: TObject);
var
  offsetstring: string;
  struct: t_dissected_struct;
  element: t_structelement;
  i: integer;
  offset: integer;
begin

  struct := get_struct_from_node(t_structure_tree_node(tv_structure_view.GetLastMultiSelected));
  if struct <> nil then
  begin
    element := get_struct_element_from_node(t_structure_tree_node(
      tv_structure_view.GetLastMultiSelected));
    if (element = nil) and (struct.Count > 0) then
      element := struct[0];

    if element <> nil then
    begin
      offsetstring := '0';
      if InputQuery(rs_dissect_data,
        rs_how_many_bytes_do_you_want_to_shift_this_and_following_offset, offsetstring) then
      begin

        offset := StrToInt(offsetstring);

        struct.beginUpdate;
        for i := element.index to struct.Count - 1 do
          struct[i].Offset := struct[i].offset + offset;

        struct.endUpdate;
      end;
    end;

  end;
end;

procedure tfrm_structures2.open1_click(Sender: TObject);
var
  doc: TXMLDocument;
  structnode: TDOMNode;
  s: t_dissected_struct;
  i: integer;
begin
  if Opendialog1.Execute then
  begin
    main_struct := nil;
    tv_structure_view.items.Clear;

    ReadXMLFile(doc, Opendialog1.FileName);

    if doc <> nil then
    begin
      structnode := doc.FindNode('Structures');

      for i := 0 to structnode.ChildNodes.Count - 1 do
      begin
        s := t_dissected_struct.create_from_xml_node(structnode.ChildNodes[i]);

        if s <> nil then
        begin
          s.add_to_global_struct_list;

          if main_struct = nil then
          begin
            main_struct := s;

            refresh_structure_list;
            update_current_struct_options;
          end;
        end;
      end;

      for i := 0 to dissected_structs.Count - 1 do
        t_dissected_struct(dissected_structs[i]).fill_delay_loaded_childstructs;

    end;

    doc.Free;
  end;
end;

procedure tfrm_structures2.save1_click(Sender: TObject);
var
  doc: TXMLDocument;
  structnode: TDOMNode;
begin
  if main_struct = nil then exit;

  if Savedialog1.Execute then
  begin
    doc := TXMLDocument.Create;
    structnode := TDOMElement(doc.AppendChild(TDOMNode(doc.CreateElement('Structures'))));

    main_struct.write_to_xml_node(structnode);
    WriteXML(structnode, savedialog1.filename);

    doc.Free;
  end;
end;

procedure tfrm_structures2.structures1_click(Sender: TObject);
begin

  mi_define_new_structure_from_debug_data.Visible :=
  {$ifdef windows}
true
    {$else}
    False
  {$endif}
  ;
  mi_define_new_structure_from_debug_data.Enabled := symhandler.has_defined_structures;
  mi_seperator_struct_commands_and_list.Visible := dissected_structs.Count > 0;
end;

procedure tfrm_structures2.tm_fix_gui_timer(Sender: TObject);
begin
  tm_fix_gui.Enabled := False;
  FixPositions;
end;

procedure tfrm_structures2.pm_structure_view_popup(Sender: TObject);
var
  child_struct: t_dissected_struct;
  ownerstruct: t_dissected_struct;
  struct_element: t_structelement;
  c: t_struct_column;
  address: ptruint;
  hasError: boolean;
  s: string;

  selected: t_structure_tree_node;
begin

  try
    selected := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);

    ownerstruct := get_struct_from_node(selected);
    child_struct := get_child_struct_from_node(selected);
    struct_element := get_struct_element_from_node(selected);

    mi_full_upgrade.Visible := ((child_struct = nil) and (struct_element <> nil) and
      (struct_element.is_pointer)) or ((child_struct <> nil) and
      (not child_struct.is_in_global_struct_list));
    if mi_full_upgrade.Visible then
    begin
      if (child_struct = nil) then
        mi_full_upgrade.Caption := rs_define_pointer
      else
        mi_full_upgrade.Caption := rs_upgrade_pointer;

    end;

    mi_open_in_new_window.Visible :=
      ((not mi_full_upgrade.Visible) and (child_struct <> nil)) or (tv_structure_view.SelectionCount > 1);

    mi_add_element.Visible := (ownerstruct <> nil) or (child_struct <> nil);
    mi_add_child_element.Visible := (child_struct <> nil);
    mi_delete_element.Visible := selected <> nil;
    mi_change_element.Visible := struct_element <> nil;

    mi_browse_address.Visible := selected <> nil;
    mi_browse_pointer.Visible := (struct_element <> nil) and (struct_element.is_pointer);

    mi_change_value.Visible := struct_element <> nil;

    mi_change_all_values_in_row.Visible := struct_element <> nil;
    mi_update_offsets.Visible := struct_element <> nil;
    mi_add_to_addresslist.Visible := struct_element <> nil;
    mi_add_all_in_row_to_address_list.Visible := struct_element <> nil;

    mi_recalculate_address.Visible := (struct_element <> nil) and (selected.Level = 1);

    n2.Visible := ownerstruct <> nil;

    N3.Visible := mi_recalculate_address.Visible or mi_update_offsets.Visible;

    micopy.Visible := struct_element <> nil;
    s := copy(trim(clipboard.astext), 1, 9);

    mipaste.Visible := (ownerstruct <> nil) and (s = '<Elements');
    n4.Visible := n3.Visible and (miCopy.Visible or mipaste.Visible);

    c := get_focused_column;
    n5.Visible := (c <> nil) and c.can_pop_address;
    mi_back.Visible := n5.Visible;

    mi_change_type.Visible := struct_element <> nil;
    if (mi_change_type.Visible) then
    begin
      hasError := True;
      if (selected <> nil) and (c <> nil) then address := get_address_from_node(selected, c, hasError);

      if hasError then
      begin

        mi_change_type_byte.Caption := rs_dnt_byte;
        mi_change_type2_byte.Caption := rs_dnt2_byte;
        mi_change_type4_byte.Caption := rs_dnt4_byte;
        mi_change_type8_byte.Caption := rs_dnt8_byte;

        mi_change_type_byte_hex.Caption := rs_dnt_byte + ' ' + rs_hex;
        mi_change_type2_byte_hex.Caption := rs_dnt2_byte + ' ' + rs_hex;
        mi_change_type4_byte_hex.Caption := rs_dnt4_byte + ' ' + rs_hex;
        mi_change_type8_byte_hex.Caption := rs_dnt8_byte + ' ' + rs_hex;

        mi_change_type_float.Caption := rs_dnt_float;
        mi_change_type_double.Caption := rs_dnt_double;

        mi_change_type_string.Caption := rs_dnt_string;
        mi_change_type_unicode.Caption := rs_unicode_string;

        mi_change_type_array_of_byte.Caption := rs_array_of_byte;
        mi_change_type_pointer.Caption := rs_pointer;
      end else
      begin

        mi_change_type_byte.Caption :=
          Format(rs_dnt_byte + ': %s', [read_and_parse_address(address, vt_byte, nil, False, True, 1)]);
        mi_change_type2_byte.Caption :=
          Format(rs_dnt2_byte + ': %s', [read_and_parse_address(address, vt_word, nil, False, True, 2)]);
        mi_change_type4_byte.Caption :=
          Format(rs_dnt4_byte + ': %s', [read_and_parse_address(address, vt_dword, nil, False, True, 4)]);
        mi_change_type8_byte.Caption :=
          Format(rs_dnt8_byte + ': %s', [read_and_parse_address(address, vtQWord, nil, False, True, 8)]);

        mi_change_type_byte_hex.Caption :=
          Format(rs_dnt_byte + ' ' + rs_hex + ': %s', [read_and_parse_address(address, vt_byte,
          nil, True, False, 1)]);
        mi_change_type2_byte_hex.Caption :=
          Format(rs_dnt2_byte + ' ' + rs_hex + ': %s', [read_and_parse_address(address, vt_word,
          nil, True, False, 2)]);
        mi_change_type4_byte_hex.Caption :=
          Format(rs_dnt4_byte + ' ' + rs_hex + ': %s', [read_and_parse_address(address, vt_dword,
          nil, True, False, 4)]);
        mi_change_type8_byte_hex.Caption :=
          Format(rs_dnt8_byte + ' ' + rs_hex + ': %s', [read_and_parse_address(address, vtQWord,
          nil, True, False, 8)]);

        mi_change_type_float.Caption :=
          Format(rs_dnt_float + ': %s', [read_and_parse_address(address, vt_single, nil, False, True, 4)]);
        mi_change_type_double.Caption :=
          Format(rs_dnt_double + ': %s', [read_and_parse_address(address, vt_double, nil, False, True, 8)]);

        mi_change_type_string.Caption :=
          Format(rs_dnt_string + ': %s', [read_and_parse_address(address, vtString, nil, False, False, 32)]);
        mi_change_type_unicode.Caption :=
          Format(rs_unicode_string + ': %s', [read_and_parse_address(address, vtUnicodeString,
          nil, False, True, 32)]);

        mi_change_type_array_of_byte.Caption :=
          Format(rs_array_of_byte + ': %s', [read_and_parse_address(address, vt_byte_array,
          nil, True, False, 16)]);
        if processhandler.pointersize = 4 then
          mi_change_type_pointer.Caption :=
            Format(rs_pointer + ': P->%s', [read_and_parse_address(address, vt_dword, nil, True, False, 4)])
        else
          mi_change_type_pointer.Caption :=
            Format(rs_pointer + ': P->%s', [read_and_parse_address(address, vtQWord, nil, True, False, 8)]);
      end;
    end;

  except
    on e: Exception do
      outputdebugstring('TfrmStructures2.pmStructureViewPopup:' + e.message);
  end;
end;

procedure tfrm_structures2.on_change_type_menu_item_click(Sender: TObject);
var
  vt: t_variable_type;
  size: integer;
  element: t_structelement;
  display_method: tdisplay_method;
  i: integer;
  n: t_structure_tree_node;
begin
  if tv_structure_view.SelectionCount = 0 then exit;

  if (Sender = mi_change_type_byte) or (Sender = mi_change_type_byte_hex) then vt := vt_byte
  else if (Sender = mi_change_type2_byte) or (Sender = mi_change_type2_byte_hex) then vt := vt_word
  else if (Sender = mi_change_type4_byte) or (Sender = mi_change_type4_byte_hex) then
    vt := vt_dword
  else if (Sender = mi_change_type8_byte) or (Sender = mi_change_type8_byte_hex) then vt := vtQWord
  else if (Sender = mi_change_type_float) then vt := vt_single
  else if (Sender = mi_change_type_double) then vt := vt_double
  else if (Sender = mi_change_type_string) then vt := vtString
  else if (Sender = mi_change_type_unicode) then vt := vtUnicodeString
  else if (Sender = mi_change_type_array_of_byte) then vt := vt_byte_array
  else if (Sender = mi_change_type_pointer) then vt := vtPointer
  else
    vt := vt_byte;

  case vt of
    vt_byte: size := 1;
    vt_word: size := 2;
    vt_dword: size := 4;
    vtQword: size := 8;
    vt_single: size := 4;
    vt_double: size := 8;
    vtPointer: size := processhandler.pointersize;
    vt_byte_array: size := 16;
    vtString: size := 32;
    vtUnicodeString: size := 32;
    else
      size := 1;
  end;

  display_method := dt_hexadecimal;

  if (Sender = mi_change_type_byte) or (Sender = mi_change_type2_byte) or
    (Sender = mi_change_type4_byte) or (Sender = mi_change_type8_byte) or
    (Sender = mi_change_type_float) or (Sender = mi_change_type_double) then
    display_method := dt_signed_integer;

  if (Sender = mi_change_type_pointer) or (Sender = mi_change_type_string) or
    (Sender = mi_change_type_unicode) then
    display_method := dt_unsigned_integer;

  for i := 0 to tv_structure_view.SelectionCount - 1 do
  begin
    n := t_structure_tree_node(tv_structure_view.Selections[i]);
    element := get_struct_element_from_node(n);
    if element <> nil then
    begin
      element.set_var_type(vt);
      element.set_display_method(display_method);
      element.setBytesize(size);
    end;
  end;
end;

procedure tfrm_structures2.menu_item8_click(Sender: TObject);
var
  f: tfrm_rearrange_structure_list;
  i: integer;
begin
  f := tfrm_rearrange_structure_list.Create(self);
  f.ShowModal;
  f.Free;
end;

procedure tfrm_structures2.mi_view_click(Sender: TObject);
begin
  if (groupcount >= 2) and (group[0].columnCount >= 1) and (group[1].columnCount >= 1) then
  begin
    mi_seperator_commonality_scanner.Visible := True;
    mi_commonality_scan.Visible := True;
  end;
end;

procedure tfrm_structures2.mi_commonality_scan_click(Sender: TObject);
var
  f: tfrm_structure_compare;
  i, j: integer;
  shadow: ptruint;
  shadowsize: integer;
begin
  if groupcount >= 2 then
  begin
    if (group[0].columnCount < 2) or (group[1].columnCount < 2) then
      messagedlg(rs_warn_about_less_than2_addresses, mtWarning, [mbOK], 0);

    if frm_structure_compare <> nil then
      f := tfrm_structure_compare.Create(application)
    else
    begin
      frm_structure_compare := tfrm_structure_compare.Create(application);
      f := frm_structure_compare;
    end;

    for i := 0 to 1 do
    begin
      for j := 0 to group[i].columnCount - 1 do
      begin
        shadow := group[i].columns[j].getSavedState;
        shadowsize := group[i].columns[j].get_saved_state_size;
        f.AddAddress(group[i].columns[j].Address, shadow, shadowsize, i);
      end;
    end;

    f.Show;
  end;

end;

procedure tfrm_structures2.mi_new_window_click(Sender: TObject);
begin
  with tfrm_structures2.Create(application) do
  begin
    initialaddress := memory_browser.hexview.address;
    Show;
  end;
end;

procedure tfrm_structures2.mi_update_interval_click(Sender: TObject);
var
  interval: string;
begin
  interval := IntToStr(updatetimer.interval);
  if InputQuery(rs_update_interval, rs_new_interval + ':', interval) then
  begin
    try
      updatetimer.interval := StrToInt(interval);
    except
    end;

    mi_update_interval.Caption := rs_update_interval + ': ' + IntToStr(updatetimer.interval);
  end;
end;

procedure tfrm_structures2.pnl_groups_click(Sender: TObject);
begin

end;

procedure tfrm_structures2.renamestructure1_click(Sender: TObject);
var
  newname: string;
begin
  if main_struct <> nil then
  begin
    newname := main_struct.Name;
    if InputQuery(rs_sf2_give_the_new_name_for_this_structure, rs_sf2_structure_rename,
      newname) then
      main_struct.Name := newname;
  end;
end;

procedure tfrm_structures2.tv_structure_view_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  i: integer;
  c: t_struct_column;
  n: t_structure_tree_node;
  se: t_structelement;
  error: boolean;
  address: ptruint;
begin

  c := get_column_at_x_pos(x + tv_structure_view.ScrolledLeft);
  if c <> nil then
    c.focus;

  if (button = mbRight) or (button = mbMiddle) then
  begin
    n := t_structure_tree_node(tv_structure_view.GetNodeAt(x, y));
    if n <> nil then
    begin

      if (not n.Selected) and (not n.MultiSelected) then
      begin

        if not ((ssShift in Shift) or (ssCtrl in Shift)) then
          tv_structure_view.Items.SelectOnlyThis(n)
        else
          n.Selected := True;
      end;

    end;
  end;

  if (button = mbMiddle) then
  begin
    n := t_structure_tree_node(tv_structure_view.GetNodeAt(x, y));
    if n <> nil then
    begin
      se := get_struct_element_from_node(n);
      if se <> nil then
      begin
        address := get_address_from_node(n, c, error);
        if not error then
          clipboard.AsText := se.getValue(address);
      end;
    end;
  end;
end;

procedure tfrm_structures2.tv_structure_view_selection_changed(Sender: TObject);
begin
  update_statusbar;
end;

procedure tfrm_structures2.update_statusbar;
var
  i: integer;
  node: t_structure_tree_node;
  baseaddress, a: ptruint;
  c: t_struct_column;

  error: boolean;
  offsetlist: toffset_list;

  s: string;
begin

  node := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
  if node = nil then node := t_structure_tree_node(tv_structure_view.Selected);

  if node = nil then
  begin
    sb_selection.panels[0].Text := '';
  end
  else
  begin
    c := get_focused_column;
    if c <> nil then
    begin
      setlength(offsetlist, 0);
      baseaddress := c.Address;
      get_pointer_from_node(node, c, a, offsetlist);

      s := inttohex(baseaddress, 8) + '+' + inttohex(a - baseaddress, 1);
      for i := length(offsetlist) - 1 downto 0 do
        s := '[' + s + ']+' + inttohex(offsetlist[i], 1);

      a := get_address_from_node(node, c, error);

      s := s + '=>' + inttohex(a, 8);

      sb_selection.panels[0].Text := s;
    end;
  end;

  if assigned(f_on_statusbar_update) then
    f_on_statusbar_update(sb_selection);

end;

function tfrm_structures2.get_focused_column: t_struct_column;
var
  i: integer;
begin
  if columncount = 0 then exit(nil);

  for i := 0 to columnCount - 1 do
    if columns[i].Focused then
    begin
      Result := columns[i];
      exit;
    end;

  Result := columns[0];
end;

function tfrm_structures2.get_column_at_x_pos(x: integer): t_struct_column;
var
  i: integer;
begin

  Result := nil;
  for i := 1 to header_control1.Sections.Count - 1 do
    if inrange(x, header_control1.Sections[i].Left, header_control1.Sections[i].Right) then
    begin
      Result := columns[i - 1];
      exit;
    end;
end;

procedure tfrm_structures2.update_timer_timer(Sender: TObject);
begin

  try
    refresh_visible_nodes;
  except
    on e: Exception do
      outputdebugstring('TfrmStructures2.updatetimerTimer:' + e.message);
  end;
end;

procedure tfrm_structures2.mi_recalculate_address_click(Sender: TObject);
var
  s: string;
  n: t_structure_tree_node;
  e: boolean;
  a: string;
  old_address, newaddress: ptruint;
  offset: ptruint;
begin
  n := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
  if (n <> nil) and (n.level = 1) then
  begin
    old_address := get_address_from_node(n, get_focused_column, e);
    if not e then
    begin
      a := inttohex(memory_browser.hexview.address, 8);
      if inputquery(rs_recalculate_base_of_structure, rs_give_the_address_of_this_element, a) then
      begin
        newaddress := str_to_q_word_ex('$' + a);
        offset := newaddress - old_address;
        get_focused_column.Address := get_focused_column.Address + offset;
      end;

    end;

  end;
end;

procedure tfrm_structures2.pnl_groups_resize(Sender: TObject);
begin

end;

procedure tfrm_structures2.mi_delete_element_click(Sender: TObject);
var
  elementlist: TList;
  n: t_structure_tree_node;
  e: t_structelement;

  struct: t_dissected_struct;
  i: integer;

  originalindex: integer;
begin

  originalindex := -1;

  struct := nil;
  elementlist := TList.Create;
  try
    for i := 0 to tv_structure_view.SelectionCount - 1 do
    begin
      n := t_structure_tree_node(tv_structure_view.Selections[i]);

      if originalindex = -1 then
        originalindex := n.AbsoluteIndex;

      originalindex := min(n.AbsoluteIndex, originalindex);

      e := n.element;
      if (e <> nil) and ((struct = nil) or (e.parent = struct)) then
      begin
        if struct = nil then
          struct := e.parent;

        elementlist.add(e);
      end;
    end;

    if struct <> nil then
    begin
      struct.beginUpdate;
      try
        for i := elementlist.Count - 1 downto 0 do
          struct.removeElement(t_structelement(elementlist[elementlist.Count - 1]));

      finally
        struct.endUpdate;

        if (not struct.is_in_global_struct_list) and (struct.Count = 0) then
          struct.Free;
      end;
    end;

  finally
    elementlist.Free;
  end;

  if originalindex >= 0 then
  begin
    tv_structure_view.Items.SelectOnlyThis(
      tv_structure_view.Items[min(tv_structure_view.items.Count - 1, originalindex)]);
  end;

end;

function tfrm_structures2.addColumn: t_struct_column;
var
  c: t_struct_column;
begin
  Result := nil;
  if groupcount = 0 then
    t_struct_group.Create(self, rs_sf2_group1);

  c := get_focused_column;
  if c = nil then
    Result := t_struct_column.Create(group[0])
  else
    Result := t_struct_column.Create(c.parent);

  setup_first_node_length;
  refresh_visible_nodes;
end;

procedure tfrm_structures2.removeColumn(columnid: integer);
begin
  columns[columnid].Free;
  setup_first_node_length;
  refresh_visible_nodes;
end;

procedure tfrm_structures2.addextraaddress1_click(Sender: TObject);
begin
  addColumn;
end;

procedure tfrm_structures2.find_dialog1_find(Sender: TObject);
var
  i: integer;
  n: ttreenode;
begin
  i := searchString(find_dialog1.FindText, find_dialog1.Options);
  if i <> -1 then
  begin
    n := tv_structure_view.Items[i];
    tv_structure_view.Items.SelectOnlyThis(n);
    n.MakeVisible;
  end;
end;

function tfrm_structures2.searchString(search: string; findoptions: TFindOptions): integer;
var
  i, j: integer;
  se: t_structelement;
  c: t_struct_column;
  s, s2: string;
  node: t_structure_tree_node;
  cc: integer;

  casesensitive: boolean;
begin
  Result := -1;

  casesensitive := frMatchCase in findoptions;

  if not casesensitive then
    search := uppercase(search);

  if tv_structure_view.GetLastMultiSelected <> nil then
    i := tv_structure_view.GetLastMultiSelected.AbsoluteIndex
  else
    i := -1;

  if frDown in findoptions then
    i := i + 1
  else
    i := i - 1;

  while (i > 0) and (i < tv_structure_view.Items.Count) do
  begin
    node := t_structure_tree_node(tv_structure_view.Items[i]);
    se := get_struct_element_from_node(node);

    if se <> nil then
    begin

      s := se.Name;

      set_current_node_strings_in_columns(node, se);

      cc := columnCount;
      for j := 0 to columnCount - 1 do
      begin
        c := columns[j];
        s := s + c.current_node_value;
      end;

      if not casesensitive then
        s := uppercase(s);

      if pos(search, s) > 0 then
      begin
        Result := i;
        exit;
      end;
    end;

    if frDown in findoptions then
      i := i + 1
    else
      i := i - 1;

  end;

  beep;

end;

procedure tfrm_structures2.getValues(f: TStrings; column: t_struct_column = nil);
var
  i, j: integer;
  se: t_structelement;
  c: t_struct_column;
  s, s2: string;
  node: t_structure_tree_node;
  cc: integer;
begin
  f.Clear;

  s := '';

  if column = nil then
  begin
    s := 'Offset-Description';
    s := padright(s, 25);

    for j := 0 to columncount - 1 do
    begin
      if mi_show_addresses.Checked then
        s := s + PadRight(columns[j].Name, 30)
      else
        s := s + PadRight(columns[j].Name, 20);
    end;
    f.add(s);
  end
  else
    f.add('');

  for i := 1 to tv_structure_view.Items.Count - 1 do
  begin
    node := t_structure_tree_node(tv_structure_view.Items[i]);
    se := get_struct_element_from_node(node);

    if se <> nil then
    begin

      set_current_node_strings_in_columns(node, se);

      if column = nil then
      begin
        s := get_displayed_description(se);
        s := PadRight(S, 25);

        for j := 1 to node.level - 1 do
          s := AddChar('-', S, length(s) + 5);

        cc := columnCount;
        for j := 0 to columnCount - 1 do
        begin
          c := columns[j];

          if mi_show_addresses.Checked then
          begin
            s2 := PadRight(c.current_node_address + c.current_node_value, 30);

            if j < cc - 1 then
              setlength(s2, 30);
          end
          else
          begin
            s2 := PadRight(c.current_node_value, 20);
            if j < cc - 1 then
              setlength(s2, 20);
          end;

          s := s + s2;
        end;

      end
      else
        s := column.current_node_value;
    end;

    f.add(s);
  end;
end;

procedure tfrm_structures2.menu_item3_click(Sender: TObject);
var
  f: TStringList;
begin

  if saveValues.Execute then
  begin
    f := TStringList.Create;
    getValues(f);
    f.SaveToFile(saveValues.FileName);
    f.Free;
  end;
end;

procedure tfrm_structures2.menu_item5_click(Sender: TObject);
var
  s: string;
  g: t_struct_group;
begin
  s := rs_sf2_group + IntToStr(groupcount + 1);
  if InputQuery(rs_sf2_name_for_this_group, rs_fs2_structure_define, s) then
  begin
    g := t_struct_group.Create(self, s);

    t_struct_column.Create(g);
  end;
end;

procedure tfrm_structures2.mi_find_value_click(Sender: TObject);
begin
  find_dialog1.Options := find_dialog1.Options - [frFindNext];
  if find_dialog1.Execute then
  begin
    mi_find_next.Visible := True;
    mi_find_previous.Visible := True;
  end;
end;

procedure tfrm_structures2.mi_find_next_click(Sender: TObject);
begin
  find_dialog1.Options := find_dialog1.Options + [frFindNext];
  find_dialog1.OnFind(find_dialog1);
end;

procedure tfrm_structures2.mi_find_previous_click(Sender: TObject);
begin

  if (frDown in find_dialog1.Options) then
  begin
    find_dialog1.Options := find_dialog1.Options - [frDown];
  end
  else
  begin
    find_dialog1.Options := find_dialog1.Options + [frDown];
  end;

  find_dialog1.Options := find_dialog1.Options + [frFindNext];
  find_dialog1.OnFind(find_dialog1);

  if (frDown in find_dialog1.Options) then
  begin
    find_dialog1.Options := find_dialog1.Options - [frDown];
  end
  else
  begin
    find_dialog1.Options := find_dialog1.Options + [frDown];
  end;
end;

procedure tfrm_structures2.mi_go_to_offset_click(Sender: TObject);
var
  new_offset_string: string;
  newOffset: ptrUint;
  index, index_last: integer;
  canceled: boolean;
  struct: t_dissected_struct;
  struct_element: t_structelement;
  node: t_structure_tree_node;
begin

  node := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);

  struct_element := get_struct_element_from_node(node);

  new_offset_string := input_box_top(rs_goto_offset, rs_fill_in_the_offset_you_want_to_go_to,
    IntTohex(struct_element.Offset, 4), True, canceled, go_to_offset_history);

  if (canceled) then
    exit;

  newOffset := symhandler.get_address_from_name(new_offset_string);

  struct := struct_element.parent;

  index_last := 0;

  for index := 0 to struct.getElementCount - 1 do
  begin
    struct_element := struct.getElement(index);

    if (struct_element.Offset > newOffset) then
      break;

    if (struct_element.Offset <= newOffset) and
      (newOffset < (struct_element.Offset + struct_element.Bytesize)) then
    begin
      tv_structure_view.Items.SelectOnlyThis(node.parent.items[index]);
      exit;
    end;

    if (struct_element.Offset <= newOffset) then
      index_last := index;
  end;

  if (0 <= index_last) and (index_last < node.parent.Count) then
    tv_structure_view.Items.SelectOnlyThis(node.parent.items[index_last]);

end;

procedure tfrm_structures2.mi_back_click(Sender: TObject);
var
  c: t_struct_column;
begin
  c := get_focused_column;
  if c <> nil then c.pop_address;
end;

procedure tfrm_structures2.mi_define_new_structure_from_debug_data_click(Sender: TObject);
var
  structlist, elementlist: TStringList;
  i: integer;

  s: tdb_struct_info;
  e: tdb_element_info;
  selected: string;

  struct: t_dissected_struct;
  vtype: t_variable_type;

  structlistform: tfrm_debug_symbol_structure_list;

  listformat: integer = 0;
begin
  {$ifdef windows}

  structlistform:=nil;
  structlist:=tstringlist.create;
  elementlist:=tstringlist.create;
  try
    listformat:=symhandler.get_structure_list(structlist);
    if structlist.count=0 then exit;

    structlistform:=tfrm_debug_symbol_structure_list.Create(self);
    structlistform.list:=structlist;
    if structlistform.showmodal<>mrok then exit;

    s:=structlistform.selected;
    if listformat=0 then
    begin
      selected:=structlistform.selectedtext;
      symhandler.get_structure_elements(s.callbackid, s.moduleid, s.typeid, elementlist);
    end
    else
    begin
      symhandler.get_structure_elements_from_name(structlistform.SelectedText, elementlist);
    end;

    if elementlist.count>0 then
    begin
      struct:=t_dissected_struct.create(selected);

      for i:=0 to elementlist.count-1 do
      begin
        e:=tdb_element_info(elementlist.Objects[i]);
        vtype:=e.vartype;

        struct.addElement(elementlist[i],e.offset, vtype);

      end;

      struct.add_to_global_struct_list;
      main_struct:=struct;
      initialize_first_node;
      update_current_struct_options;
    end;

  finally
    if structlistform<>nil then
      freeandnil(structlistform);

    if listformat=0 then
    begin
      for i:=0 to structlist.count-1 do
      begin
        if structlist.Objects[i]<>nil then
           structlist.Objects[i].Free;
      end;
    end;

    structlist.free;

    if (listformat=0) and (elementlist<>nil) then
      for i:=0 to elementlist.count-1 do
        if elementlist.Objects[i]<>nil then
           elementlist.Objects[i].Free;

    elementlist.free;
  end;
  {$endif}
end;

procedure tfrm_structures2.expandtree(all: boolean);
var
  i: integer;
  maxlevel: integer;
begin
  tv_structure_view.BeginUpdate;
  try
    if main_struct <> nil then
    begin
      maxlevel := frm_structures_config.maxautoexpandlevel + 1;
      i := 1;
      while i < tv_structure_view.Items.Count do
      begin
        if tv_structure_view.Items[i].HasChildren and
          (tv_structure_view.Items[i].Level < maxlevel) and
          (all or (get_struct_element_from_node(t_structure_tree_node(tv_structure_view.Items[i])).child_struct <> nil)) then
          tv_structure_view.Items[i].Expand(False);

        Inc(i);
      end;

    end;
  finally
    tv_structure_view.EndUpdate;
  end;
end;

procedure tfrm_structures2.mi_expand_all_defined_click(Sender: TObject);
begin
  expandtree(False);
end;

procedure tfrm_structures2.mi_expand_all_click(Sender: TObject);
begin
  expandtree(True);
end;

procedure tfrm_structures2.mi_clear_click(Sender: TObject);
begin
  if MessageDlg(rs_sf2_are_you_sure_you_want_to_delete_all_the_defined_structures,
    mtWarning, [mbYes, mbNo], 0) = mrYes then
  begin
    if main_struct <> nil then
    begin
      main_struct.Free;
      main_struct := nil;
    end;

    while dissected_structs.Count > 0 do
      t_dissected_struct(dissected_structs[0]).Free;
  end;
end;

procedure tfrm_structures2.miPasteClick(Sender: TObject);
var
  baseoffset: dword;
  doc: TXMLDocument;
  elementnodes: TDOMElement;
  i, j, k: integer;
  e: t_structelement;
  firstoffset: dword;
  ss: Tstringstream;

  struct: t_dissected_struct;

  pathtobase: array of integer;
  n: TTreenode;
  isroot: boolean;
begin
  isroot := False;
  if (main_struct <> nil) and (tv_structure_view.GetLastMultiSelected <> nil) then
  begin
    e := get_struct_element_from_node(t_structure_tree_node(tv_structure_view.GetLastMultiSelected));
    struct := get_struct_from_node(t_structure_tree_node(tv_structure_view.GetLastMultiSelected));

    setlength(pathtobase, 0);
    n := tv_structure_view.GetLastMultiSelected.parent;
    if n <> nil then
    begin
      while n.parent <> nil do
      begin
        setlength(pathtobase, length(pathtobase) + 1);
        pathtobase[length(pathtobase) - 1] := n.Index;
        n := n.parent;
      end;
    end
    else
    begin

      isroot := True;
    end;

    if isroot or ((e <> nil) and (struct <> nil)) then
    begin
      if isroot then
        baseoffset := 0
      else
        baseoffset := e.Offset + e.Bytesize;

      doc := nil;

      ss := TStringStream.Create(clipboard.AsText
        {$if FPC_FULLVERSION >= 030200}
        , TEncoding.Default, False
        {$endif}
        );
      try
        try
          ReadXMLFile(doc, ss);
          if doc <> nil then
          begin
            elementnodes := TDOMElement(doc.FindNode('Elements'));
            if elementnodes <> nil then
            begin
              struct.beginUpdate;
              for i := 0 to elementnodes.ChildNodes.Count - 1 do
              begin
                e := t_structelement.create_from_xml_element(struct,
                  TDOMElement(elementnodes.ChildNodes[i]));
                if i = 0 then firstoffset := e.Offset;

                e.offset := baseoffset + (e.offset - firstoffset);
                struct.structelementlist.Add(e);
              end;
              struct.sort_elements;
              struct.endUpdate;
              struct.fill_delay_loaded_childstructs;
            end;

            doc.Free;
          end;

          i := struct.get_index_of_offset(e.offset);
          n := tv_structure_view.Items.GetFirstNode;

          for j := length(pathtobase) - 1 downto 0 do
          begin
            k := pathtobase[j];
            if k < n.Count then
            begin
              if n.Items[k].HasChildren then
              begin
                n.Items[k].Expanded := True;
                n := n.items[k];
              end
              else
                exit;
            end;
          end;

          tv_structure_view.Items.SelectOnlyThis(n.items[i]);
        except
        end;
      finally
        ss.Free;
      end;

    end;
  end;

  tv_structure_view.update;

end;

procedure tfrm_structures2.mi_copy_click(Sender: TObject);
var
  doc: TXMLDocument;
  elementnodes: TDOMElement;
  i: integer;
  se: t_structelement;
  ms: TStringStream;
begin
  if main_struct <> nil then
  begin
    doc := TXMLDocument.Create;
    elementnodes := TDOMElement(doc.AppendChild(TDOMNode(doc.CreateElement('Elements'))));

    for i := 0 to tv_structure_view.SelectionCount - 1 do
    begin
      se := get_struct_element_from_node(t_structure_tree_node(tv_structure_view.Selections[i]));
      if se <> nil then
        se.write_to_xml_node(elementnodes);
    end;

    ms := TStringStream.Create(''
      {$if FPC_FULLVERSION >= 030200}
      , TEncoding.Default, False
      {$endif}
      );
    WriteXML(elementnodes, ms);

    Clipboard.AsText := ms.DataString;
    ms.Free;

    doc.Free;
  end;
end;

procedure tfrm_structures2.mi_export_all_click(Sender: TObject);
var
  doc: TXMLDocument;
  structnode: TDOMNode;
  i: integer;
begin
  if Savedialog1.Execute then
  begin
    doc := TXMLDocument.Create;
    structnode := TDOMElement(doc.AppendChild(TDOMNode(doc.CreateElement('Structures'))));

    for i := 0 to dissected_structs.Count - 1 do
      t_dissected_struct(dissected_structs[i]).write_to_xml_node(structnode);

    WriteXML(structnode, savedialog1.filename);

    doc.Free;
  end;
end;

procedure tfrm_structures2.mi_generate_groupscan_click(Sender: TObject);
var
  gcf: tfrm_group_scan_algoritm_generator;
  previous, e: t_structelement;
  n: t_structure_tree_node;
  err: boolean;
  address: ptruint;
  i, j: integer;
begin
  if main_struct <> nil then
  begin
    gcf := tfrm_group_scan_algoritm_generator.Create(self);

    for i := 0 to tv_structure_view.items.Count - 1 do
    begin
      if tv_structure_view.items[i].MultiSelected or tv_structure_view.items[i].Selected then
      begin

        n := t_structure_tree_node(tv_structure_view.items[i]);
        previous := nil;
        while n <> nil do
        begin

          if n.MultiSelected or n.Selected then
          begin
            e := get_struct_element_from_node(n);
            if (e <> nil) then
            begin

              if e.vartype in [vt_byte..vt_double, vtstring, vtunicodestring,
                vt_custom, vtPointer] then
              begin

                address := get_address_from_node(n, get_focused_column, err);
                if not err then
                begin

                  if previous <> nil then
                  begin

                    j := e.Offset - (previous.Offset + previous.Bytesize);
                    if j > 0 then
                      gcf.add_wildcard(j);
                  end;

                  gcf.AddLine(e.VarType, e.CustomType, e.getValue(address, True));
                  previous := e;
                end;
              end;
            end;
          end;
          n := t_structure_tree_node(n.GetNextSibling);
        end;

        break;
      end;

    end;

    if gcf.showmodal = mrOk then
    begin
      if (mainform.VarType.Enabled) or (mainform.get_var_type = vt_grouped) then
      begin
        if mainform.get_var_type <> vt_grouped then
          mainform.set_var_type(vt_grouped);

        mainform.scanvalue.Text := gcf.getparameters;
      end
      else
        ShowMessage(rs_sf2_the_groupscan_command_has_been_copied_to_the_clipboard);

      clipboard.astext := gcf.getparameters;

    end;

    gcf.Free;

  end;
end;

procedure tfrm_structures2.mi_auto_create_click(Sender: TObject);
begin
  if main_struct <> nil then
    main_struct.AutoCreate := not main_struct.AutoCreate;
end;

procedure tfrm_structures2.mi_auto_destroy_local_click(Sender: TObject);
begin
  if main_struct <> nil then
    main_struct.auto_destroy := not main_struct.auto_destroy;
end;

procedure tfrm_structures2.mi_auto_fill_gaps_click(Sender: TObject);
begin
  if main_struct <> nil then
    main_struct.AutoFill := not main_struct.AutoFill;
end;

procedure tfrm_structures2.mi_change_value_click(Sender: TObject);
begin
  edit_value_of_selected_nodes(get_focused_column);
end;

procedure tfrm_structures2.mi_change_all_values_in_row_click(Sender: TObject);
begin
  edit_all_values_in_row_of_selected_nodes(get_focused_column);
end;

procedure tfrm_structures2.mi_browse_address_click(Sender: TObject);
var
  n: t_structure_tree_node;
  a: ptruint;
  error: boolean;
  x: dword;
begin
  n := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
  if n <> nil then
  begin
    a := get_address_from_node(n, get_focused_column, error);

    if not error then
      memory_browser.hexview.address := a;
  end;
end;

procedure tfrm_structures2.mi_browse_pointer_click(Sender: TObject);
var
  n: t_structure_tree_node;
  a: ptruint;
  error: boolean;
  x: ptruint;
  c: t_struct_column;
  savedstate: ptruint;
begin
  n := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
  if n <> nil then
  begin
    c := get_focused_column;
    a := get_address_from_node(n, c, error);

    savedstate := ptruint(c.getSavedState);

    if (savedstate <> 0) and (InRangeX(a, c.Address, c.address + c.get_saved_state_size)) then
      a := a + (savedstate - c.address);

    if not error then
    begin

      if ReadProcessMemory(processhandle, pointer(a), @a, processhandler.pointersize, x) and
        (x = processhandler.pointersize) then
        memory_browser.hexview.address := a;
    end;
  end;
end;

procedure tfrm_structures2.mi_add_to_addresslist_click(Sender: TObject);
var
  baseaddress: ptruint;
  offsetlist: array of integer;
  element, element2: t_structelement;

  sname: string;
  n: t_structure_tree_node;
  Name, custom_type_name: string;

  i: integer;
  o: integer;
  bas: string;
begin

  for i := 0 to tv_structure_view.SelectionCount - 1 do
  begin
    n := t_structure_tree_node(tv_structure_view.Selections[i]);

    if n <> nil then
    begin
      element := get_struct_element_from_node(n);
      if element <> nil then
      begin
        baseaddress := 0;
        get_pointer_from_node(n, get_focused_column, baseaddress, offsetlist);
        if baseaddress <> 0 then
        begin

          sname := element.Name;
          while (n <> nil) and (n.level >= 1) do
          begin
            element2 := get_struct_element_from_node(n);
            if element2 <> nil then
              sname := element.Name + '->' + sname;

            n := t_structure_tree_node(n.parent);
          end;

          if element.CustomType <> nil then
            custom_type_name := element.CustomType.Name
          else
            custom_type_name := '';

          Name := element.Name;
          if Name = '' then
            Name := variable_type_to_string(element.VarType);

          o := baseaddress - get_focused_column.Address;
          if o > 0 then
            bas := get_focused_column.address_text + '+' + inttohex(o, 1)
          else
            bas := get_focused_column.address_text;

          try
            symhandler.get_address_from_name(bas);
          except

            bas := inttohex(baseaddress, 1);
          end;

          mainform.addresslist.addaddress(Name, bas, offsetlist, length(offsetlist),
            element.VarType, custom_type_name, element.Bytesize);
        end;

      end;

    end;

  end;
end;

procedure tfrm_structures2.mi_add_all_in_row_to_address_list_click(Sender: TObject);
var
  baseaddress: ptruint;
  offsetlist: array of integer;
  element, element_for_build_name: t_structelement;

  sname: string;
  node, node_for_build_name: t_structure_tree_node;
  Name, custom_type_name: string;

  i: integer;
  columnIndex: integer;
  column: t_struct_column;
begin

  for i := 0 to tv_structure_view.SelectionCount - 1 do
  begin

    node := t_structure_tree_node(tv_structure_view.Selections[i]);

    if node <> nil then
    begin
      element := get_struct_element_from_node(node);
      if element <> nil then
      begin

        sname := element.Name;

        node_for_build_name := node;

        while (node_for_build_name <> nil) and (node_for_build_name.level >= 1) do
        begin
          element_for_build_name := get_struct_element_from_node(node_for_build_name);
          if element_for_build_name <> nil then
            sname := element.Name + '->' + sname;

          node_for_build_name := t_structure_tree_node(node_for_build_name.parent);
        end;

        if element.CustomType <> nil then
          custom_type_name := element.CustomType.Name
        else
          custom_type_name := '';

        Name := element.Name;

        if Name = '' then
          Name := variable_type_to_string(element.VarType);

        for columnIndex := 0 to columnCount - 1 do
        begin

          column := columns[columnIndex];

          baseaddress := 0;
          setlength(offsetlist, 0);
          get_pointer_from_node(node, column, baseaddress, offsetlist);

          if baseaddress <> 0 then
          begin

            mainform.addresslist.addaddress(
              Name + ' ' + IntToStr(columnIndex)
              , inttohex(baseaddress, 1)
              , offsetlist
              , length(offsetlist)
              , element.VarType
              , custom_type_name
              , element.Bytesize);

          end;
        end;
      end;
    end;
  end;
end;

procedure tfrm_structures2.deletecurrentstructure1_click(Sender: TObject);
begin
  if main_struct <> nil then
  begin
    if messagedlg(rs_sf2_are_you_sure_you_want_to_delete_the_structure_named +
      main_struct.struct_name + ' ?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      main_struct.Free;
      main_struct := nil;
    end;
  end;
end;

procedure tfrm_structures2.mi_auto_guess_click(Sender: TObject);
var
  s_start_offset: string;
  s_struct_size: string;

  startOffset: integer;
  structSize: integer;
begin
  if main_struct <> nil then
  begin
    s_start_offset := inttohex(main_struct.structuresize, 1);
    if not inputquery(rs_structure_define, rs_please_give_a_starting_offset_to_evaluate,
      s_start_offset) then exit;
    startOffset := StrToInt('$' + s_start_offset);

    s_struct_size := '4096';
    if not inputquery(rs_structure_define, rs_please_give_the_size_of_the_block_to_evaluate,
      s_struct_size) then exit;
    structSize := StrToInt(s_struct_size);

    main_struct.auto_guess_struct(get_focused_column.Address + startOffset, startOffset, structsize);
  end;
end;

procedure tfrm_structures2.mi_autostructsize_click(Sender: TObject);
var
  newsize: string;
begin
  if main_struct <> nil then
  begin
    newsize := IntToStr(main_struct.auto_create_structsize);
    if InputQuery(rs_sf2_autocreate_structure, rs_sf2_default_size, newsize) then
      main_struct.auto_create_structsize := StrToInt(newsize);
  end;
end;

procedure tfrm_structures2.setupColors;
begin
  fDefaultColor := frm_structures_config.defaultText;
  fMatchColor := frm_structures_config.equal_text;
  f_no_match_color := frm_structures_config.different_text;
  f_all_match_color_same := frm_structures_config.groupequal_text;
  f_all_match_color_diff := frm_structures_config.group_different_text;

  f_default_color_highlighted := frm_structures_config.selected_default_text;
  f_match_color_highlighted := frm_structures_config.selected_equal_text;
  f_no_match_color_highlighted := frm_structures_config.selected_different_text;
  f_all_match_color_same_highlighted := frm_structures_config.selected_group_equal_text;
  f_all_match_color_diff_highlighted := frm_structures_config.selectedgroup_different_text;
end;

procedure tfrm_structures2.update_current_struct_options;
begin
  if main_struct <> nil then
  begin
    mi_auto_create.Checked := main_struct.AutoCreate;
    mi_autostructsize.Caption := rs_sf2_autocreate_structure_size + IntToStr(
      main_struct.auto_create_structsize);
    mi_auto_destroy_local.Checked := main_struct.auto_destroy;
    mi_do_not_save_local.Checked := main_struct.do_not_save_local;
    mi_auto_fill_gaps.Checked := main_struct.AutoFill;
    mi_default_hexadecimal.Checked := main_struct.default_hex;
    mi_rle_compression.Checked := main_struct.RLECompression;

    Caption := rs_structure_dissect + ':' + main_struct.Name;
  end
  else
    Caption := rs_structure_dissect;
end;

procedure tfrm_structures2.mi_change_colors_click(Sender: TObject);
begin

  frm_structures_config.groupbox1.Font.Assign(tv_structure_view.Font);

  if frm_structures_config.showmodal = mrOk then
  begin

    setupColors;

    refresh_visible_nodes;

    tv_structure_view.Font.Assign(frm_structures_config.groupbox1.Font);

    self.FixPositions;
  end;
end;

procedure tfrm_structures2.mi_default_hexadecimal_click(Sender: TObject);
begin
  if main_struct <> nil then
    main_struct.default_hex := not main_struct.default_hex;
end;

procedure tfrm_structures2.mi_rle_compression_click(Sender: TObject);
begin
  if main_struct <> nil then
    main_struct.RLECompression := not main_struct.RLECompression;
end;

procedure tfrm_structures2.mi_do_not_save_local_click(Sender: TObject);
begin
  if main_struct <> nil then
    main_struct.do_not_save_local := not main_struct.do_not_save_local;
end;

procedure tfrm_structures2.mi_fill_gaps_click(Sender: TObject);
begin

  if main_struct <> nil then
    main_struct.fill_gaps(get_focused_column.address, True);

end;

procedure tfrm_structures2.mi_open_in_new_window_click(Sender: TObject);
type
  t_struct_list_entry = record
    struct: t_dissected_struct;
    nodelist: TList;
  end;
  p_struct_list_entry = ^t_struct_list_entry;
var
  node: t_structure_tree_node;
  child_struct, struct: t_dissected_struct;
  a, p: ptruint;
  f: tfrm_structures2;
  e: boolean;
  x: ptruint;
  i, j: integer;

  structlistentry: p_struct_list_entry;

  slist: TList;

  sli: integer;

  nodelist: TList;

  sc: t_struct_column;
begin
  slist := TList.Create;

  for i := 0 to tv_structure_view.SelectionCount - 1 do
  begin
    node := t_structure_tree_node(tv_structure_view.Selections[i]);
    child_struct := get_child_struct_from_node(node);

    if child_struct <> nil then
    begin
      sli := -1;
      for j := 0 to slist.Count - 1 do
        if p_struct_list_entry(slist[j])^.struct = child_struct then
        begin
          sli := j;
          break;
        end;

      if sli = -1 then
      begin
        getmem(structlistentry, sizeof(t_struct_list_entry));

        structlistentry^.struct := child_struct;
        structlistentry^.nodelist := TList.Create;

        nodelist := structlistentry^.nodelist;

        slist.add(structlistentry);
      end
      else
        nodelist := p_struct_list_entry(slist[sli])^.nodelist;

      nodelist.add(node);
    end;
  end;

  for i := 0 to slist.Count - 1 do
  begin
    f := nil;
    struct := p_struct_list_entry(slist[i])^.struct;
    nodelist := p_struct_list_entry(slist[i])^.nodelist;
    for j := 0 to nodelist.Count - 1 do
    begin
      node := nodelist[j];

      a := get_address_from_node(node, get_focused_column, e);
      if not e then
      begin
        p := 0;
        x := 0;

        ReadProcessMemory(processhandle, pointer(a), @p, ProcessHandler.pointersize, x);
        if x = ProcessHandler.pointersize then
        begin
          if p = 0 then continue;
          if f = nil then
          begin
            f := tfrm_structures2.Create(application);
            f.main_struct := struct;
          end;

          sc := f.addColumn;
          sc.address_text := inttohex(p, 8);
        end;
      end;

    end;

    if f <> nil then
    begin
      f.Show;
      f.initialize_first_node;
      f.update_current_struct_options;
    end;

  end;

  for i := 0 to slist.Count - 1 do
  begin
    p_struct_list_entry(slist[i])^.nodelist.Free;
    freemem(slist[i]);
  end;
  slist.Free;

end;

procedure tfrm_structures2.mi_collapse_all_click(Sender: TObject);
begin
  tv_structure_view.FullCollapse;
end;

procedure tfrm_structures2.mi_full_upgrade_click(Sender: TObject);
var
  struct: t_dissected_struct;
  f: tfrm_structures2;
  a, p: ptruint;

  node: t_structure_tree_node;
  e: boolean;
  x: ptruint;

  se: t_structelement;
begin
  struct := get_child_struct_from_node(t_structure_tree_node(
    tv_structure_view.GetLastMultiSelected));
  if struct <> nil then
    struct.add_to_global_struct_list
  else
  begin

    node := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
    if node = nil then exit;

    a := get_address_from_node(node, get_focused_column, e);
    if not e then
    begin
      p := 0;
      x := 0;
      ReadProcessMemory(processhandle, pointer(a), @p, ProcessHandler.pointersize, x);
      if x = ProcessHandler.pointersize then
      begin
        if p = 0 then exit;

        f := tfrm_structures2.Create(application);
        f.initialaddress := p;
        f.Show;
        struct := f.define_new_structure_dialog(4096);

        se := get_struct_element_from_node(node);
        if se <> nil then
          se.child_struct := struct;

      end;
    end;
  end;

end;

procedure tfrm_structures2.mi_select_structure_click(Sender: TObject);
begin
  main_struct := t_dissected_struct(TmenuItem(Sender).Tag);

  initialize_first_node;
  update_current_struct_options;
end;

procedure tfrm_structures2.refresh_structure_list;
var
  i: integer;
  s: string;
  mi: TMenuItem;
  insertpos: integer;
begin
  insertpos := structures1.IndexOf(mi_seperator_struct_commands_and_list);
  while structures1.Count > insertpos + 1 do
    Structures1.Delete(insertpos + 1);

  for i := 0 to dissected_structs.Count - 1 do
  begin
    s := t_dissected_struct(dissected_structs[i]).struct_name;
    mi := tmenuitem.Create(Structures1);
    mi.Caption := s;
    mi.ImageIndex := 14;
    mi.OnClick := mi_select_structure_click;
    mi.Tag := ptruint(dissected_structs[i]);
    mi.RadioItem := True;
    mi.AutoCheck := True;
    mi.Checked := main_struct = t_dissected_struct(dissected_structs[i]);
    Structures1.Add(mi);
  end;
end;

procedure tfrm_structures2.set_main_struct(struct: t_dissected_struct);
begin
  clear_saved_values;

  fmain_struct := struct;
  initialize_first_node;

  mi_commands.Enabled := struct <> nil;

end;

function tfrm_structures2.getColumn(i: integer): t_struct_column;
var
  j, c: integer;
begin
  Result := nil;
  c := 0;
  for j := 0 to groupcount - 1 do
  begin
    if c + group[j].columnCount > i then
    begin
      Result := t_struct_column(group[j].columns[i - c]);
      exit;
    end
    else
      Inc(c, group[j].columnCount);
  end;
end;

function tfrm_structures2.getColumnCount: integer;
var
  i: integer;
begin
  Result := 0;
  for i := 0 to groupcount - 1 do
    Inc(Result, group[i].columncount);
end;

function tfrm_structures2.getGroup(i: integer): t_struct_group;
begin
  if (i < 0) or (i > fgroups.Count) then exit(nil);

  Result := t_struct_group(fgroups[i]);
end;

function tfrm_structures2.getGroupCount: integer;
begin
  Result := fgroups.Count;
end;

function tfrm_structures2.get_displayed_description(se: t_structelement): string;
var
  description, varname: string;
begin
  Result := '';
  if se = nil then exit;

  if (se.Name = '') and (mi_show_type_for_entries_with_no_description.Checked) then
  begin
    if se.vartype = vt_custom then
    begin
      if se.CustomType <> nil then
        varname := se.CustomType.Name
      else
        varname := rs_sf2_unknown_custom_type;
    end
    else
      varname := variable_type_to_string(se.VarType);

    description := inttohex(se.Offset, 4) + ' - ' + varname;

    case se.display_method of
      dt_hexadecimal: description := description + rs_sf2_hex;
      dt_signed_integer: description := description + rs_sf2_signed;
    end;

    if (se.VarType = vtPointer) and (se.child_struct <> nil) then
    begin
      description := description + rs_sf2_to + se.child_struct.Name;
      if se.child_struct_start <> 0 then
        description := description + '+' + inttohex(se.child_struct_start, 1);
    end;
  end
  else
    description := inttohex(se.Offset, 4) + ' - ' + se.Name;

  Result := description;
end;

procedure tfrm_structures2.tv_structure_view_advanced_custom_draw_item(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
  var PaintImages, DefaultDraw: boolean);
var
  textrect: trect;
  linerect: trect;

  textlinerect: trect;
  fulltextline: trect;

  clip: TRect;

  se, se2: t_structelement;
  description: string;
  s: string;

  c: t_struct_column;
  i: integer;
  selected: boolean;

  nodescription: boolean;
  r, g, b: byte;

  displacement: integer;

  wasChanged: boolean;
  _node: t_structure_tree_node;
begin
  if main_struct = nil then exit;

  _node := t_structure_tree_node(node);

  if stage = cdPrePaint then
  begin
    se := get_struct_element_from_node(_node);
    if se <> nil then
      Sender.BackgroundColor := se.backgroundColor;
  end;

  if stage = cdPostPaint then
  begin

    textrect := node.DisplayRect(True);
    linerect := node.DisplayRect(False);

    fulltextline := linerect;
    fulltextline.Left := textrect.Left;
    fulltextline.Right := tv_structure_view.ClientWidth;

    se := get_struct_element_from_node(_node);

    nodescription := (se <> nil) and (se.Name = '');
    if (se = nil) then
      description := main_struct.Name
    else
      description := get_displayed_description(se);

    selected := (cdsSelected in State) or (cdsMarked in state);
    set_current_node_strings_in_columns(_node, se, selected);

    textlinerect.left := textrect.left;
    textlinerect.Top := linerect.Top;
    textlinerect.Right := max(tv_structure_view.clientwidth,
      header_control1.left + header_control1.Sections.Items[header_control1.Sections.Count - 1].Left +
      header_control1.Sections.Items[header_control1.Sections.Count - 1].Width);
    textlinerect.Bottom := linerect.Bottom;
    if textlinerect.right < textlinerect.left then
      textlinerect.right := textlinerect.left;

    clip := textrect;
    clip.Right := header_control1.left + header_control1.Sections[0].Left +
      header_control1.Sections[0].Width;

    if selected then
      Sender.Canvas.Font.Color := f_default_color_highlighted
    else
      Sender.Canvas.Font.Color := fDefaultColor;

    if nodescription then
    begin
      RedGreenBlue(ColorToRGB(Sender.Canvas.Font.Color), R, G, B);
      R := Max(0, min(255, integer(R) + 75));
      G := Max(0, min(255, integer(G) + 75));
      B := Max(0, min(255, integer(B) + 75));
      Sender.Canvas.Font.Color := RGBToColor(R, G, B);
    end;

    Sender.Canvas.Refresh;
    Sender.Canvas.TextRect(clip, textrect.Left, textrect.Top, description);

    for i := 0 to columnCount - 1 do
    begin
      c := columns[i];
      clip.left := header_control1.left + header_control1.Sections[i + 1].Left;
      clip.right := header_control1.left + header_control1.Sections[i + 1].Right;

      Sender.canvas.font.Color := c.current_node_color;

      Sender.Canvas.Refresh;

      if mi_show_addresses.Checked then
        s := c.current_node_address
      else
        s := '';

      s := s + c.current_node_value;

      if (node.AbsoluteIndex > 0) and (c.savedvalues <> nil) and
        (node.AbsoluteIndex < c.savedvalues.Count) then
      begin
        waschanged := c.savedvalues[node.AbsoluteIndex] <> c.current_node_value;
        if waschanged or (c.savedvalues.Objects[node.AbsoluteIndex] = pointer(1)) then
        begin
          if waschanged then
            Sender.canvas.brush.color := clRed
          else
            Sender.canvas.brush.color := clGreen;

          Sender.canvas.brush.style := bsSolid;

          Sender.canvas.pen.Color := clWindowtext;
          Sender.canvas.font.color := clWhite;
          Sender.canvas.Rectangle(clip);

          if waschanged then
            s := s + ' ' + Format(rs_was_old_value, [c.savedvalues[node.absoluteindex]]);

          c.savedvalues.Objects[node.AbsoluteIndex] := pointer(1);
        end;
      end;

      Sender.Canvas.TextRect(clip, clip.left, textrect.Top, s);
    end;

    Sender.BackgroundColor := clWindow;
  end;
  DefaultDraw := True;
end;

procedure tfrm_structures2.tv_structure_view_create_node_class(Sender: TCustomTreeView;
  var NodeClass: TTreeNodeClass);
begin
  NodeClass := t_structure_tree_node;
end;

procedure tfrm_structures2.edit_value_of_selected_nodes(c: t_struct_column);
var
  a: PtrUInt;
  error: boolean;
  se: t_structelement;
  node: t_structure_tree_node;
  i: integer;
  s: string;
  savedstate: PtrUInt;
begin
  node := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
  if node = nil then exit;

  se := get_struct_element_from_node(node);
  if se <> nil then
  begin
    a := get_address_from_node(node, c, error);

    if not error then
    begin

      s := se.getValue(a);
      if InputQuery(rs_sf2_change_value, rs_sf2_new_value_for_this_address, s) then
      begin

        for i := 0 to tv_structure_view.SelectionCount - 1 do
        begin
          se := get_struct_element_from_node(t_structure_tree_node(tv_structure_view.Selections[i]));
          a := get_address_from_node(t_structure_tree_node(tv_structure_view.Selections[i]),
            c, error);

          if not error then
          begin
            savedstate := ptruint(c.getSavedState);
            if (savedstate <> 0) and (InRangeX(a, c.Address, c.address + c.get_saved_state_size)) then
              a := a + (savedstate - c.address);

            se.setvalue(a, s);
          end;
        end;
      end;
    end;
  end;
end;

procedure tfrm_structures2.edit_all_values_in_row_of_selected_nodes(focusColumn: t_struct_column);
var
  address_node: PtrUInt;
  error: boolean;
  struct_element: t_structelement;
  node: t_structure_tree_node;
  i: integer;
  stringValue: string;
  savedstate: PtrUInt;
  columnIndex: integer;
  column: t_struct_column;
begin
  node := t_structure_tree_node(tv_structure_view.GetLastMultiSelected);
  if node = nil then
    exit;

  struct_element := get_struct_element_from_node(node);
  if struct_element = nil then
    exit;

  address_node := get_address_from_node(node, focusColumn, error);
  if error then
    exit;

  stringValue := struct_element.getValue(address_node);
  if InputQuery(rs_sf2_change_value, rs_sf2_new_value_for_this_address, stringValue) then
  begin

    for i := 0 to tv_structure_view.SelectionCount - 1 do
    begin
      struct_element := get_struct_element_from_node(t_structure_tree_node(
        tv_structure_view.Selections[i]));

      for columnIndex := 0 to columnCount - 1 do
      begin

        column := columns[columnIndex];

        address_node := get_address_from_node(t_structure_tree_node(
          tv_structure_view.Selections[i]), column, error);

        if not error then
        begin
          savedstate := ptruint(column.getSavedState);

          if (savedstate <> 0) and (InRangeX(address_node,
            column.Address, column.address + column.get_saved_state_size)) then
            address_node := address_node + (savedstate - column.address);

          struct_element.setvalue(address_node, stringValue);
        end;

      end;

    end;

  end;
end;

procedure tfrm_structures2.tv_structure_view_dbl_click(Sender: TObject);
var
  m: TPoint;
  c: t_struct_column;
begin

  m := mouse.CursorPos;
  m := tv_structure_view.ScreenToClient(m);
  c := get_column_at_x_pos(m.x + tv_structure_view.ScrolledLeft);

  if c = nil then
    mi_change_element_click(mi_change_element)
  else
    edit_value_of_selected_nodes(c);

end;

procedure tfrm_structures2.mi_find_relations_click(Sender: TObject);
var
  sl: tfrm_structure_linker;
begin

  sl := tfrm_structure_linker.Create(self);
  sl.ShowModal;
  sl.Free;

end;

procedure tfrm_structures2.add_locked_address(shownaddress: ptruint;
  memoryblock: pointer; size: integer);
begin

  addColumn.lock_address(shownaddress, memoryblock, size);

end;

procedure tfrm_structures2.clear_saved_values;
var
  i: integer;
begin
  for i := 0 to columnCount - 1 do
    FreeAndNil(columns[i].savedvalues);
end;

procedure tfrm_structures2.FixPositions;
var
  group: t_struct_group;
  col: t_struct_column;
  section: THeaderSection;
  gi, ci, global_index: integer;
  scrunch: integer;
  each, extra: integer;
  colWidth: integer;
  margin_size, defaultSize: integer;
begin

end;

type
  t_dissected_structs_list_observer = class(TObject, IFPObserver)
  public
    procedure FPOObservedChanged(ASender: TObject; Operation: TFPObservedOperation;
      Data: Pointer);
  end;

procedure t_dissected_structs_list_observer.FPOObservedChanged(ASender: TObject;
  Operation: TFPObservedOperation; Data: Pointer);
begin
  call_global_structure_list_update_notifications(ASender);
end;

var
  dissected_structs_list_observer: t_dissected_structs_list_observer;

initialization
  dissected_structs := TList.Create;
  dissected_structs_list_observer := t_dissected_structs_list_observer.Create;
  dissected_structs.FPOAttachObserver(dissected_structs_list_observer);

  frm_structures2 := TList.Create;

end.
