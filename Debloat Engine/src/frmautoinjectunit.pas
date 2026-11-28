unit frmautoinjectunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLProc,
  {$else}
  Windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, Menus, MemoryRecordUnit, commonTypeDefs, CustomTypeHandler,
  disassembler, symbolhandler, symbolhandlerstructs, SynEdit, SynHighlighterCpp,
  SynHighlighterAA, LuaSyntax, SynPluginMultiCaret, SynEditSearch, tablist,
  SynGutterBase, SynEditMarks, Math, SynEditMiscClasses, SynEditTextBase,
  SynEditTextBuffer, LazSynEditText, SynEditLines, SynEditKeyCmds, betterControls;

type
  t_callback_routine = procedure(memrec: t_memory_record; script: string;
    changed: boolean) of object;
  t_custom_callback_routine = procedure(ct: t_custom_type; script: string;
    changed: boolean; lua: boolean) of object;

  t_plus_syn_edit = class(TSynEdit)
  private
  public
    property s_lines: TSynEditStrings read GetTextBuffer;
  end;

  t_syn_edit_plus = class(t_plus_syn_edit)
  published

    property Align;
    property Beautifier;
    property BlockIndent;
    property BlockTabIndent;
    property BorderSpacing;
    property Anchors;
    property Constraints;
    property Color;
    property Cursor default crIBeam;
    property OffTextCursor default crDefault;
    property Enabled;
    property Font;
    property Height;
    property Name;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property Tag;
    property Visible;
    property Width;

    property OnClick;
    property OnDblClick;
    property OnTripleClick;
    property OnQuadClick;
    property OnDragDrop;
    property OnDragOver;

    property OnEndDock;
    property OnEndDrag;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnClickLink;
    property OnMouseLink;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseWheel;
    property OnMouseWheelDown;
    property OnMouseWheelUp;

    property OnStartDock;
    property OnStartDrag;
    property OnUTF8KeyPress;

    property BookMarkOptions;
    property BorderStyle default bsSingle;
    property ExtraCharSpacing;
    property ExtraLineSpacing;
    property Gutter;
    property RightGutter;
    property HideSelection;
    property Highlighter;
    property InsertCaret;
    property InsertMode;
    property Keystrokes;
    property MouseActions;
    property MouseTextActions;
    property MouseSelActions;
    property Lines;
    property MaxLeftChar;
    property MaxUndo;
    property Options;
    property Options2;
    property MouseOptions;
    property VisibleSpecialChars;
    property OverwriteCaret;
    property ReadOnly;
    property RightEdge;
    property RightEdgeColor;
    property ScrollBars;
    property SelectedColor;
    property IncrementColor;
    property HighlightAllColor;
    property BracketHighlightStyle;
    property BracketMatchColor;
    property FoldedCodeColor;
    property MouseLinkColor;
    property LineHighlightColor;
    property DefaultSelectionMode;
    property SelectionMode;
    property TabWidth;
    property WantTabs;

    property OnChange;
    property OnChangeUpdating;
    property OnCutCopy;
    property OnPaste;
    property OnClearBookmark;
    property OnCommandProcessed;
    property OnDropFiles;
    property OnGutterClick;
    property OnPaint;
    property OnPlaceBookmark;
    property OnProcessCommand;
    property OnProcessUserCommand;
    property OnReplaceText;
    property OnShowHint;
    property OnSpecialLineColors; deprecated;
    property OnSpecialLineMarkup;
    property OnStatusChange;
  end;

  taa_script_tab_data = class
  public
    script: string;
    filename: string;
    undogroups: TList;
    carretpos: Tpoint;
    topline: integer;
    flags: array of TSynEditStringFlags;
  end;

  TBooleanArray = array of boolean;

  t_disassembly_line = class(TObject)
    Address: ptrUint;
    AddressString: string;
    Comment: string;
    original_hex_bytes: string;
    Code: string;
    Size: integer;
    Disassembler: t_disassembler;

    procedure Init(_address: ptrUint; _mi: TModuleInfo);
    procedure Shorten(_newsize: integer);
    function is_starter: boolean;
    function is_ender: boolean;
    function IsValid: boolean;
    function get_hex_bytes: string;
    function get_mask_flags: TBooleanArray;
    constructor Create;
    destructor Destroy; override;
  end;

  taob_find = object
    Address: ptrUint;
    CodeSize: integer;
    Size: integer;
    Bytes: array of byte;

    procedure Init(_address: ptrUint; _codesize: integer);
    function IsMatch(var mask_bytes: array of byte; var mask_flags: TBooleanArray;
      startIndex, endIndex: integer): boolean;
  end;

  t_script_mode = (sm_auto_assembler, sm_lua, sm_gnu_assembler);

  t_auto_assembler_template_callback = procedure(script: TStrings; Sender: TObject) of object;

  t_auto_assembler_template = record
    Name: string;
    m: t_auto_assembler_template_callback;
    shortcut: TShortCut;
  end;

  t_auto_assembler_templates = array of t_auto_assembler_template;

type

  tfrm_auto_inject = class(TForm)
    aa_image_list: TImageList;
    btn_execute: TButton;
    MainMenu1: TMainMenu;
    File1: TMenuItem;
    menu_aob_injection: TMenuItem;
    menu_full_injection: TMenuItem;
    MenuItem1: TMenuItem;
    mi1_byte_exception_jmp: TMenuItem;
    mi14_byte_jmp: TMenuItem;
    mi5_byte_jmp: TMenuItem;
    N1: TMenuItem;
    mi_move_left: TMenuItem;
    mi_move_right: TMenuItem;
    mi_lua_syntax_check: TMenuItem;
    mi_rename_tab: TMenuItem;
    mi_replace: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    mi_redo: TMenuItem;
    mi_find_next: TMenuItem;
    mi_find_previous: TMenuItem;
    mi_call_lua: TMenuItem;
    mi_new_window: TMenuItem;
    Panel1: TPanel;
    Load1: TMenuItem;
    Panel2: TPanel;
    Panel3: TPanel;
    replace_dialog1: TReplaceDialog;
    Save1: TMenuItem;
    OpenDialog1: TOpenDialog;
    SaveDialog1: TSaveDialog;
    Exit1: TMenuItem;
    Assigntocurrentcheattable1: TMenuItem;
    emplate1: TMenuItem;
    Codeinjection1: TMenuItem;
    cheat_tablecompliantcodee1: TMenuItem;
    api_hook1: TMenuItem;
    save_as1: TMenuItem;
    PopupMenu1: TPopupMenu;
    Coderelocation1: TMenuItem;
    mi_new_tab: TMenuItem;
    N2: TMenuItem;
    Separator1: TMenuItem;
    Syntaxhighlighting1: TMenuItem;
    tab_menu: TPopupMenu;
    Close1: TMenuItem;
    Inject1: TMenuItem;
    Injectincurrentprocess1: TMenuItem;
    Injectintocurrentprocessandexecute1: TMenuItem;
    mi_find: TMenuItem;
    miPaste: TMenuItem;
    miCopy: TMenuItem;
    miCut: TMenuItem;
    mi_undo: TMenuItem;
    N6: TMenuItem;
    find_dialog1: TFindDialog;
    undotimer: TTimer;
    View1: TMenuItem;
    aa_pref1: TMenuItem;
    procedure btn_execute_click(Sender: TObject);
    procedure emplate1_click(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure load1_click(Sender: TObject);
    procedure menu_aob_injection_click(Sender: TObject);
    procedure menu_full_injection_click(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi1_byte_exception_jmp_click(Sender: TObject);
    procedure mi_lua_syntax_check_click(Sender: TObject);
    procedure mi_move_left_click(Sender: TObject);
    procedure mi_move_right_click(Sender: TObject);
    procedure mi_rename_tab_click(Sender: TObject);
    procedure mi_replace_click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure menu_item3_click(Sender: TObject);
    procedure mi_find_next_click(Sender: TObject);
    procedure mi_find_previous_click(Sender: TObject);
    procedure mi_call_lua_click(Sender: TObject);
    procedure mi_new_window_click(Sender: TObject);
    procedure mi_redo_click(Sender: TObject);
    procedure n1_click(Sender: TObject);
    procedure replace_dialog1_find(Sender: TObject);
    procedure replace_dialog1_replace(Sender: TObject);
    procedure save1_click(Sender: TObject);
    procedure exit1_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure codeinjection1_click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
    procedure cheat_tablecompliantcodee1_click(Sender: TObject);

    procedure assigntocurrentcheattable1_click(Sender: TObject);
    procedure api_hook1_click(Sender: TObject);
    procedure save_as1_click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure assemblescreen_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure coderelocation1_click(Sender: TObject);
    procedure mi_new_tab_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure tab_menu_popup(Sender: TObject);
    procedure TabControl1Change(Sender: TObject);
    procedure syntaxhighlighting1_click(Sender: TObject);
    procedure close1_click(Sender: TObject);
    procedure injectincurrentprocess1_click(Sender: TObject);
    procedure injectintocurrentprocessandexecute1_click(Sender: TObject);
    procedure mi_cut_click(Sender: TObject);
    procedure mi_copy_click(Sender: TObject);
    procedure miPasteClick(Sender: TObject);
    procedure mi_find_click(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure aa_pref1_click(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure mi_undo_click(Sender: TObject);
  private

    loaded_form_position: boolean;

    aa_highlighter: t_syn_aa_syn;
    cpp_highlighter: TSynCppSyn;
    lua_highlighter: t_syn_lua_syn;

    assemblescreen_caret: TSynPluginMultiCaret;
    assemble_search: TSynEditSearch;

    newtab_count: integer;
    selected_tab: integer;

    f_script_mode: t_script_mode;
    f_custom_type_script: boolean;

    shownonce: boolean;

    procedure setluamode(state: boolean);
    procedure set_script_mode(mode: t_script_mode);

    procedure injectscript(createthread: boolean);
    procedure tlist_on_tab_change(Sender: TObject; oldselection: integer);
    procedure tlist_on_tab_create(Sender: TObject; index: integer);
    procedure tlist_on_tab_destroy(Sender: TObject; index: integer);

    procedure set_custom_type_script(x: boolean);
    procedure gutterclick(Sender: TObject; X, Y, Line: integer; mark: TSynEditMark);
    procedure assemblescreen_change(Sender: TObject);

    procedure custom_template_click(Sender: TObject);
    function get_is_editing: boolean;
    function getTabCount: integer;
    procedure set_tab_count(Count: integer);

    function get_tab_script(index: integer): string;
    procedure set_tab_script(index: integer; script: string);
  public

    assemblescreen: t_syn_edit_plus;
    tablist: t_tablist;

    editscript: boolean;
    editscript2: boolean;
    memrec: t_memory_record;

    customtype: t_custom_type;

    callbackroutine: t_callback_routine;
    custom_type_callback: t_custom_callback_routine;
    injectintomyself: boolean;

    procedure deleteTab(index: integer);

    procedure reload_highlighter_settings;
    procedure addTemplate(id: integer);
    procedure remove_template(id: integer);
    procedure loadfile(filename: string);
    property custom_type_script: boolean read f_custom_type_script write set_custom_type_script;
    property tab_script[index: integer]: string read get_tab_script write set_tab_script;
  published
    property script_mode: t_script_mode read f_script_mode write set_script_mode;
    property isEditing: boolean read get_is_editing;
    property TabCount: integer read getTabCount write set_tab_count;
  end;

procedure generate_api_hook_script(script: TStrings; address: string;
  addresstogoto: string; addresstostoreneworiginalfunction: string = '';
  nameextension: string = '0'; targetself: boolean = False);
procedure generate_code_injection_script(script: TStrings; addressstring: string;
  farjmp: boolean = False; jmp1: boolean = False; original_code_min_size: integer = 1);
procedure generate_aob_injection_script(script: TStrings; address: string;
  symbolname: string; comment_radius: integer = 10; farjmp: boolean = False;
  jmp1: boolean = False; original_code_min_size: integer = 1);
procedure generate_full_injection_script(Script: TStrings; address: string;
  comment_radius: integer = 10; farjmp: boolean = False; jmp1: boolean = False;
  original_code_min_size: integer = 1);

function register_auto_assembler_template(Name: string; m: t_auto_assembler_template_callback;
  shortcut: TShortCut = 0): integer;
procedure unregister_auto_assembler_template(id: integer);

function get_unique_aob(mi: TModuleInfo; address: ptrUint; codesize: integer;
  var result_offset: integer): string;
function get_next_alloc_number(script: TStrings): integer;
procedure add_snapshot_as_comment(script: TStrings; address: ptruint; radius: integer = 10);

procedure get_original_instruction(var address: ptruint; instructioncode: TStrings;
  farjmp: boolean; skipsymbols: boolean = False);

procedure reload_all_auto_inject_highlighters;

implementation

uses frmAAEditPrefsUnit, MainUnit, memorybrowserformunit, APIhooktemplatesettingsfrm,
  Globals, Parsers, MemoryQuery, {$ifdef windows}GnuAssembler,{$endif} LuaCaller, SynEditTypes, CEFuncProc,
  StrUtils, types, ComCtrls, LResources, NewKernelHandler, MainUnit2, Assemblerunit,
  autoassembler, registry, luahandler, memscan, foundlisthelper, ProcessHandlerUnit,
  frmLuaEngineUnit, frmSyntaxHighlighterEditor, lua, lualib, lauxlib, LuaClass,
  LuaForm, SymbolListHandler, contexthandler;

resourcestring
  rs_execute_script = 'Execute script';
  rs_lua_filter = 'LUA Script (*.LUA)|*.LUA|All Files ( *.*)|*.*';
  rs_lua_script = 'LUA Script';
  rs_gnua_script = 'GNU Assembler Script';
  rs_write_code = 'Write code';
  rs_cea_filter = strDebloatEngine + ' Assembly (*.CEA)|*.CEA|All Files ( *.*)|*.*';
  rs_cega_filter = strDebloatEngine + ' GNU Assembly (*.CEGA)|*.CEGA|All Files ( *.*)|*.*';
  rs_auto_assembler = 'Auto assembler';
  rs_code_needs_enable_and_disable =
    'The code needs an [ENABLE] and a [DISABLE] section if you want to use this script as a table entry';
  rs_not_all_code_is_injectable =
    'Not all code is injectable.'#13#10'%s'#13#10'Are you sure you want to edit it to this?';
  rs_code_inject_template = 'Code inject template';
  rs_on_what_address_do_you_want_the_jump = 'On what address do you want the jump?';
  rs_failed_to_add_to_table_not_all_code_is_injectable =
    'Failed to add to table. Not all code is injectable';
  rs_start_address = 'Start address';
  rs_code_relocation_template = 'Code relocation template';
  rs_end_address_last_bytes_are_included_if_necesary =
    'End address (last bytes are included if necessary)';
  rs_are_you_sure_you_want_to_close = 'Are you sure you want to close %s ?';
  rs_what_identifier_do_you_want_to_use =
    'What do you want to name the symbol for the injection point?';
  rs_thumb_instructions_are_not_yet_implemented = 'Thumb instructions are not yet implemented';
  rs_script1 = 'Script 1';
  rs_script = 'Script ';
  rs_failed_allocating_memory_for_the_script = 'Failed allocating memory for the script';
  rs_failed_writing_the_script_to_the_process = 'failed writing the script to the process';
  rs_failure_loading_undercdll = 'Failure loading undercdll';
  rs_failed_creating_calling_stub_for_script_located_at_address =
    'Failed creating calling stub for script located at address ';
  rs_error_could_not_find_unique_aob_tried_code = 'ERROR: Could not find unique AOB, tried code "';
  rs_error_in_script = 'Error in script %s : %s';
  rs_error_in_script_no_tab = 'Error in script : %s';
  rs_everything_ok = 'Everything ok';
  rs_rename_tab = 'Rename tab';
  rs_new_name_question = 'What should the new name be?';
  rs_describe_that_this_code_will_disable_the_script =
    'code from here till the end of the code will be used to disable the cheat';
  rs_describe_that_this_code_will_enable_the_script =
    'code from here to ''[DISABLE]'' will be used to enable the cheat';
  rs_aa_describe_allocated_memory =
    'this is allocated memory, you have read,write' + ',execute access';
  rs_place_your_code_here = 'place your code here';
  rs_aaaob_template_game = 'Game';
  rs_aaaob_template_version = 'Version';
  rs_aaaob_template_date = 'Date';
  rs_aaaob_template_author = 'Author';
  rs_aaaob_template_blabla = 'This script does blah blah blah';
  rs_original_code = 'Original code';
  rs_less_than2gb_distance = '<2GB Distance';
  rs_more_than2gb_distance = '>2GB Distance';
  rs5_byte_jmp = '5 Byte JMP (<2GB Distance)';
  rs14_byte_jmp = '14 Byte JMP (>2GB Distance)';

var
  auto_assembler_templates: t_auto_assembler_templates;

procedure reload_all_auto_inject_highlighters;
var
  i: integer;
  f: TCustomForm;
  aif: tfrm_auto_inject absolute f;
begin
  for i := 0 to screen.FormCount - 1 do
  begin
    f := screen.Forms[i];
    if f is tfrm_auto_inject then
      aif.reload_highlighter_settings;
  end;

end;

function register_auto_assembler_template(Name: string; m: t_auto_assembler_template_callback;
  shortcut: TShortCut = 0): integer;
var
  i: integer;
begin

  Result := -1;
  for i := 0 to length(auto_assembler_templates) - 1 do
    if not assigned(auto_assembler_templates[i].m) then
    begin
      auto_assembler_templates[i].Name := Name;
      auto_assembler_templates[i].m := m;
      auto_assembler_templates[i].shortcut := shortcut;
      Result := i;
      break;
    end;

  if Result = -1 then
  begin
    i := length(auto_assembler_templates);
    setlength(auto_assembler_templates, i + 1);
    auto_assembler_templates[i].Name := Name;
    auto_assembler_templates[i].m := m;
    auto_assembler_templates[i].shortcut := shortcut;
    Result := i;
  end;

  for i := 0 to screen.FormCount - 1 do
  begin
    if screen.Forms[i] is tfrm_auto_inject then
      tfrm_auto_inject(screen.Forms[i]).addTemplate(Result);
  end;
end;

procedure unregister_auto_assembler_template(id: integer);
var
  i: integer;
begin
  if id < length(auto_assembler_templates) then
  begin

    for i := 0 to screen.FormCount - 1 do
    begin
      if screen.Forms[i] is tfrm_auto_inject then
        tfrm_auto_inject(screen.Forms[i]).remove_template(id);
    end;

    cleanup_lua_call(TMethod(auto_assembler_templates[id].m));

    auto_assembler_templates[id].Name := '';
    auto_assembler_templates[id].m := nil;
  end;
end;

procedure tfrm_auto_inject.remove_template(id: integer);
var
  i: integer;
begin
  for i := emplate1.Count - 1 downto 0 do
    if emplate1.Items[i].Tag = id + 1 then
      emplate1.Items[i].Free;

end;

procedure tfrm_auto_inject.addTemplate(id: integer);
var
  mi: TMenuItem;
  t: t_auto_assembler_template;
begin
  if id < length(auto_assembler_templates) then
  begin
    t := auto_assembler_templates[id];
    if assigned(t.m) then
    begin
      if script_mode = sm_auto_assembler then
      begin
        mi := TMenuItem.Create(MainMenu1);
        mi.Caption := t.Name;
        mi.Tag := id + 1;
        mi.OnClick := custom_template_click;
        mi.ShortCut := t.shortcut;
        emplate1.Add(mi);
      end;
    end;
  end;
end;

procedure tfrm_auto_inject.custom_template_click(Sender: TObject);
var
  i: integer;
  t: t_auto_assembler_template;
begin
  if Sender is TMenuItem then
  begin
    i := TMenuItem(Sender).Tag - 1;
    if i < length(auto_assembler_templates) then
    begin
      t := auto_assembler_templates[i];
      if assigned(t.m) then
        t.m(assemblescreen.Lines, self);
    end;
  end;
end;

procedure tfrm_auto_inject.set_custom_type_script(x: boolean);
begin
  f_custom_type_script := x;
  if x then
    editscript := True;
end;

procedure tfrm_auto_inject.set_script_mode(mode: t_script_mode);
begin
  f_script_mode := mode;
  case mode of
    sm_lua:
    begin
      if assemblescreen <> nil then
        assemblescreen.Highlighter := lua_highlighter;

      btn_execute.Caption := rs_execute_script;
      opendialog1.DefaultExt := 'LUA';
      opendialog1.Filter := rs_lua_filter;
      savedialog1.DefaultExt := 'LUA';
      savedialog1.Filter := rs_lua_filter;
      Assigntocurrentcheattable1.Visible := False;
      emplate1.Visible := False;
      Caption := rs_lua_script;

      helpcontext := 19;

      Syntaxhighlighting1.Visible := True;

      mi_lua_syntax_check.Visible := True;
    end;

    sm_auto_assembler:
    begin
      if assemblescreen <> nil then
        assemblescreen.Highlighter := aa_highlighter;

      btn_execute.Caption := rs_write_code;
      opendialog1.DefaultExt := 'CEA';
      opendialog1.Filter := rs_cea_filter;
      savedialog1.DefaultExt := 'CEA';
      savedialog1.Filter := rs_cea_filter;
      Assigntocurrentcheattable1.Visible := True;
      emplate1.Visible := processhandler.system_architecture = arch_x86;
      Caption := rs_auto_assembler;
      inject1.Visible := False;
      helpcontext := 18;

      Syntaxhighlighting1.Visible := True;
    end;

    sm_gnu_assembler:
    begin
      if assemblescreen <> nil then
        assemblescreen.Highlighter := nil;

      btn_execute.Caption := rs_write_code;
      opendialog1.DefaultExt := 'CEGA';
      opendialog1.Filter := rs_cega_filter;
      savedialog1.DefaultExt := 'CEGA';
      savedialog1.Filter := rs_cega_filter;
      Assigntocurrentcheattable1.Visible := True;
      emplate1.Visible := False;
      Caption := rs_gnua_script;

      Syntaxhighlighting1.Visible := False;
    end;

  end;
end;

procedure tfrm_auto_inject.setluamode(state: boolean);
begin

end;

procedure tfrm_auto_inject.btn_execute_click(Sender: TObject);
var
  a, b, i: integer;

  disableinfo: t_disable_info;

  check: boolean;
  errmsg: string;

  sl: TStringList;
begin
  {$ifndef standalonetrainerwithassembler}
  disableinfo := t_disable_info.Create;

  case script_mode of
    sm_lua:
    begin

      lua_do_script(assemblescreen.Text);
      modalresult := mrOk;
      if editscript2 or custom_type_script then Close;
    end;

    sm_auto_assembler:
    begin
      if editscript then
      begin

        getenableanddisablepos(assemblescreen.Lines, a, b);
        if not custom_type_script then
          if (a = -1) and (b = -1) then raise Exception.Create(rs_code_needs_enable_and_disable);

        try
          check := auto_assemble(assemblescreen.Lines, False, True, True, injectintomyself,
            disableinfo, memrec) and auto_assemble(assemblescreen.Lines,
            False, False, True, injectintomyself, disableinfo, memrec);

          if not check then
            errmsg := format(rs_not_all_code_is_injectable, ['']);
        except
          on e: Exception do
          begin
            check := False;
            errmsg := format(rs_not_all_code_is_injectable, ['(' + e.Message + ')']);
          end;
        end;

        if check then
        begin
          modalresult := mrOk;
          if editscript2 or custom_type_script then Close;
        end
        else
        begin
          if messagedlg(errmsg, mtWarning, [mbYes, mbNo], 0) = mrYes then
          begin
            modalresult := mrOk;
            if editscript2 or custom_type_script then Close;
          end;
        end;
      end
      else
      begin
        try
          disableinfo.ccodesymbols.Name := 'AA Single Execute';

          auto_assemble(assemblescreen.Lines, True, True, False, False, disableinfo);
          if disableinfo.ccodesymbols.Count > 0 then
          begin
            sl := TStringList.Create;
            disableinfo.ccodesymbols.get_symbol_list(sl);
            if MessageDlg('The following C-Code symbols where registered:' +
              sl.Text + #13#10 + 'Do you wish to keep these?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
            begin
              disableinfo.ccodesymbols.refcount := 0;
              disableinfo.donotfreeccodedata := True;

            end;

            sl.Free;
          end;

        except
          on e: Exception do
            MessageDlg(e.message, mtError, [mbOK], 0);
        end;
      end;
    end;

    sm_gnu_assembler:
    begin
      {$ifdef windows}
      GnuAssemble(assemblescreen.lines);
      {$endif}

    end;

  end;

  disableinfo.Free;
  {$endif}
end;

procedure tfrm_auto_inject.emplate1_click(Sender: TObject);
begin
  mi5_byte_jmp.Visible := processhandler.is64Bit and (processhandler.system_architecture = arch_x86);
  mi14_byte_jmp.Visible := mi5_byte_jmp.Visible;
  n1.Visible := mi5_byte_jmp.Visible;
  mi1_byte_exception_jmp.Visible := processhandler.system_architecture = arch_x86;
  n2.Visible := mi1_byte_exception_jmp.Visible;
end;

procedure tfrm_auto_inject.FormDropFiles(Sender: TObject; const FileNames: array of string);
var
  load: boolean;
begin
  if length(filenames) = 0 then exit;

  if mainform.editedsincelastsave then
    load := MessageDlg('Your last changes will be lost if you proceed. Continue?',
      mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes
  else
    load := True;

  if load then
    loadfile(FileNames[0]);
end;

procedure tfrm_auto_inject.loadFile(filename: string);
begin
  assemblescreen.Lines.Clear;
  assemblescreen.Lines.LoadFromFile(filename
    {$if FPC_FULLVERSION >= 030200}
    , True
    {$endif}
    );
  savedialog1.FileName := filename;
  assemblescreen.AfterLoadFromFile;

  case script_mode of
    sm_auto_assembler: Caption := rs_auto_assembler + ':' + extractfilename(opendialog1.FileName);
    sm_lua: Caption := rs_lua_script + ':' + extractfilename(opendialog1.FileName);
    sm_gnu_assembler: Caption := rs_gnua_script + ':' + extractfilename(opendialog1.FileName);
  end;
end;

procedure tfrm_auto_inject.load1_click(Sender: TObject);
begin
  if opendialog1.Execute then
    loadFile(opendialog1.filename);
end;

procedure tfrm_auto_inject.mi_find_next_click(Sender: TObject);
begin
  find_dialog1.Options := find_dialog1.Options + [frFindNext];
  find_dialog1.OnFind(find_dialog1);
end;

procedure tfrm_auto_inject.mi_find_previous_click(Sender: TObject);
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

procedure tfrm_auto_inject.mi_new_window_click(Sender: TObject);
var
  f: tfrm_auto_inject;
begin
  f := tfrm_auto_inject.Create(application);
  f.script_mode := script_mode;

  f.Show;
end;

procedure tfrm_auto_inject.mi_redo_click(Sender: TObject);
begin
  assemblescreen.Redo;
end;

procedure tfrm_auto_inject.n1_click(Sender: TObject);
begin

end;

procedure tfrm_auto_inject.replace_dialog1_find(Sender: TObject);
var
  so: TSynSearchOptions;
begin
  so := [];
  if not (frDown in replace_dialog1.Options) then
    so := so + [ssoBackwards];

  if (frEntireScope in replace_dialog1.Options) then
    so := so + [ssoEntireScope];

  if (frMatchCase in replace_dialog1.Options) then
    so := so + [ssoMatchCase];

  if (frPromptOnReplace in replace_dialog1.Options) then
    so := so + [ssoPrompt];

  if (frFindNext in replace_dialog1.Options) then
    so := so + [ssoFindContinue];

  if (frWholeWord in replace_dialog1.Options) then
    so := so + [ssoWholeWord];

  assemblescreen.SearchReplace(replace_dialog1.FindText, '', so);
end;

procedure tfrm_auto_inject.replace_dialog1_replace(Sender: TObject);
var
  so: TSynSearchOptions;
begin
  so := [];
  if not (frDown in replace_dialog1.Options) then
    so := so + [ssoBackwards];

  if (frEntireScope in replace_dialog1.Options) then
    so := so + [ssoEntireScope];

  if (frMatchCase in replace_dialog1.Options) then
    so := so + [ssoMatchCase];

  if (frPromptOnReplace in replace_dialog1.Options) then
    so := so + [ssoPrompt];

  if (frReplace in replace_dialog1.Options) then
    so := so + [ssoReplace];

  if (frReplaceAll in replace_dialog1.Options) then
    so := so + [ssoReplaceAll];

  if (frFindNext in replace_dialog1.Options) then
    so := so + [ssoFindContinue];

  if (frWholeWord in replace_dialog1.Options) then
    so := so + [ssoWholeWord];

  if assemblescreen.SelAvail then
    so := so + [ssoSelectedOnly];

  assemblescreen.SearchReplace(replace_dialog1.FindText, replace_dialog1.ReplaceText, so);
end;

procedure tfrm_auto_inject.save1_click(Sender: TObject);
var
  f: tfilestream;
  s: string;
begin
  if (savedialog1.filename = '') and (not savedialog1.Execute) then exit;

  f := tfilestream.Create(savedialog1.filename, fmcreate);
  try
    s := assemblescreen.Text;
    f.Write(s[1], length(assemblescreen.Text));

    assemblescreen.MarkTextAsSaved;

    case script_mode of
      sm_auto_assembler: Caption := rs_auto_assembler + ':' + extractfilename(savedialog1.FileName);
      sm_lua: Caption := rs_lua_script + ':' + extractfilename(savedialog1.FileName);
      sm_gnu_assembler: Caption := rs_gnua_script + ':' + extractfilename(savedialog1.FileName);
    end;

    OpenDialog1.FileName := SaveDialog1.FileName;

  finally
    f.Free;
  end;
end;

procedure tfrm_auto_inject.exit1_click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_auto_inject.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  {$ifndef standalonetrainerwithassembler}

  if not editscript then
  begin
    if self <> MainForm.frmLuaTableScript then
      action := cafree;
  end
  else
  begin
    try
      if editscript2 then
      begin

        if modalresult = mrOk then
          callbackroutine(memrec, assemblescreen.Text, True)
        else
          callbackroutine(memrec, assemblescreen.Text, False);

        action := cafree;
      end
      else
      if custom_type_script then
      begin

        if modalresult = mrOk then
          custom_type_callback(customtype, assemblescreen.Text, True, script_mode = sm_lua)
        else
          custom_type_callback(customtype, assemblescreen.Text, False, script_mode = sm_lua);

        action := cafree;
      end;

    except
      on e: Exception do
      begin
        modalresult := mrNone;
        raise Exception.Create(e.message);
      end;
    end;
  end;
  {$endif}
end;

function can_be_used_as_address_storage(regname: string; out actualregname: string): boolean;
begin
  regname := lowercase(regname);
  Result := False;
  if (regname = 'rax') or (regname = 'eax') then
  begin
    actualregname := 'rax';
    exit(True);
  end;

  if (regname = 'rbx') or (regname = 'ebx') then
  begin
    actualregname := 'rbx';
    exit(True);
  end;

  if (regname = 'rcx') or (regname = 'ecx') then
  begin
    actualregname := 'rcx';
    exit(True);
  end;

  if (regname = 'rdx') or (regname = 'edx') then
  begin
    actualregname := 'rdx';
    exit(True);
  end;

  if (regname = 'rsi') or (regname = 'esi') then
  begin
    actualregname := 'rsi';
    exit(True);
  end;

  if (regname = 'rdi') or (regname = 'edi') then
  begin
    actualregname := 'rdi';
    exit(True);
  end;

  if (regname = 'rbp') or (regname = 'ebp') then
  begin
    actualregname := 'rbp';
    exit(True);
  end;

  if (regname = 'rsp') or (regname = 'esp') then
  begin
    actualregname := 'rsp';
    exit(True);
  end;

  if (regname = 'r8') or (regname = 'r8d') then
  begin
    actualregname := 'r8';
    exit(True);
  end;

  if (regname = 'r9') or (regname = 'r9d') then
  begin
    actualregname := 'r9';
    exit(True);
  end;

  if (regname = 'r10') or (regname = 'r10d') then
  begin
    actualregname := 'r10';
    exit(True);
  end;

  if (regname = 'r11') or (regname = 'r11d') then
  begin
    actualregname := 'r11';
    exit(True);
  end;

  if (regname = 'r12') or (regname = 'r12d') then
  begin
    actualregname := 'r12';
    exit(True);
  end;

  if (regname = 'r13') or (regname = 'r13d') then
  begin
    actualregname := 'r13';
    exit(True);
  end;

  if (regname = 'r14') or (regname = 'r14d') then
  begin
    actualregname := 'r14';
    exit(True);
  end;

  if (regname = 'r15') or (regname = 'r15d') then
  begin
    actualregname := 'r15';
    exit(True);
  end;
end;

procedure get_original_instruction(var address: ptruint; instructioncode: TStrings;
  farjmp: boolean; skipsymbols: boolean = False);
var
  d: t_disassembler;

  i: integer;
  address_specifier_index_pos: integer;
  address_specifier_string: string;

  paramsplit: array of string;
  usedreg, usedreg2: string;
  temps: string;

  rewritten: boolean;
  commapos: integer;
begin
  d := t_disassembler.Create;
  if skipsymbols then
    d.showsymbols := False
  else
    d.showsymbols := symhandler.showsymbols;

  d.showmodules := symhandler.showmodules;
  d.showsections := symhandler.showsections;
  d.disassemble(address);

  address_specifier_index_pos := d.LastDisassembleData.parameters.IndexOf('[');
  commapos := d.LastDisassembleData.parameters.IndexOf(',');

  if (processhandler.system_architecture = arch_x86) and (farjmp) and
    (d.LastDisassembleData.riprelative > 0) and (address_specifier_index_pos <> -1) then
  begin

    rewritten := False;

    instructioncode.add('//' + rs_original_code + ':' + d.LastDisassembleData.opcode +
      ' ' + d.LastDisassembleData.parameters);
    address_specifier_string := d.LastDisassembleData.parameters.Substring(
      d.LastDisassembleData.parameters.IndexOf('[') + 1);
    address_specifier_string := address_specifier_string.Substring(0,
      address_specifier_string.IndexOf(']'));

    if (address_specifier_index_pos > 0) and (d.LastDisassembleData.parameters.Contains(',')) then
    begin

      paramsplit := d.LastDisassembleData.parameters.Split(',');
      if length(paramsplit) = 2 then
      begin
        paramsplit[0] := trim(paramsplit[0]);

        if d.LastDisassembleData.opcode = 'lea' then
        begin

          instructioncode.add('mov ' + paramsplit[0] + ',' + address_specifier_string);
          rewritten := True;
        end
        else
        if can_be_used_as_address_storage(paramsplit[0], usedreg) then
        begin
          instructioncode.add('mov ' + usedreg + ',' + address_specifier_string);
          instructioncode.add(d.LastDisassembleData.opcode + ' ' +
            d.LastDisassembleData.parameters.Replace(address_specifier_string, usedreg));
          rewritten := True;
        end;
      end;
    end;

    if not rewritten then
    begin

      usedReg := '';
      usedReg2 := '';
      if not (d.LastDisassembleData.parameters.Contains('rax') or
        d.LastDisassembleData.parameters.Contains('eax') or
        d.LastDisassembleData.parameters.Contains('ax') or
        d.LastDisassembleData.parameters.Contains('ah') or
        d.LastDisassembleData.parameters.Contains('al')) then
        usedReg := 'rax'
      else
      if not (d.LastDisassembleData.parameters.Contains('rbx') or
        d.LastDisassembleData.parameters.Contains('ebx') or
        d.LastDisassembleData.parameters.Contains('bx') or
        d.LastDisassembleData.parameters.Contains('bh') or
        d.LastDisassembleData.parameters.Contains('bl')) then
      begin
        if usedReg = '' then
          usedreg := 'rbx'
        else
          usedreg2 := 'rbx';
      end
      else
      if not (d.LastDisassembleData.parameters.Contains('rcx') or
        d.LastDisassembleData.parameters.Contains('ecx') or
        d.LastDisassembleData.parameters.Contains('cx') or
        d.LastDisassembleData.parameters.Contains('ch') or
        d.LastDisassembleData.parameters.Contains('cl')) then
      begin
        if usedReg = '' then
          usedreg := 'rcx'
        else
          usedreg2 := 'rcx';
      end
      else
      if not (d.LastDisassembleData.parameters.Contains('rdx') or
        d.LastDisassembleData.parameters.Contains('edx') or
        d.LastDisassembleData.parameters.Contains('dx') or
        d.LastDisassembleData.parameters.Contains('dh') or
        d.LastDisassembleData.parameters.Contains('dl')) then
      begin
        if usedReg = '' then
          usedreg := 'rdx'
        else
          usedreg2 := 'rdx';
      end
      else
      if not d.LastDisassembleData.parameters.Contains('r8') then
      begin
        if usedReg = '' then
          usedreg := 'r8'
        else
          usedreg2 := 'r8';
      end;

      if not d.LastDisassembleData.parameters.Contains('rsp') then
      begin
        instructioncode.add('push ' + usedreg);
        instructioncode.add('mov ' + usedreg + ',' + address_specifier_string);
        instructioncode.add(d.LastDisassembleData.opcode + ' ' +
          d.LastDisassembleData.parameters.Replace(address_specifier_string, usedreg));
        instructioncode.add('pop ' + usedreg);
        rewritten := True;
      end
      else
      begin

        if usedreg2 <> '' then
        begin
          instructioncode.add('push ' + usedreg);
          instructioncode.add('push ' + usedreg2);
          instructioncode.add('mov ' + usedreg2 + ',rsp');
          instructioncode.add('add ' + usedreg2 + ',10');

          instructioncode.add('mov ' + usedreg + ',' + address_specifier_string);

          temps := d.LastDisassembleData.parameters.Replace(address_specifier_string, usedreg);
          temps := temps.replace('rsp', usedreg2);

          instructioncode.add(d.LastDisassembleData.opcode + ' ' + temps);
          instructioncode.add('pop ' + usedreg2);
          instructioncode.add('pop ' + usedreg);

          rewritten := True;
        end;
      end;
    end;
  end
  else
    instructioncode.add(d.LastDisassembleData.opcode + ' ' + d.LastDisassembleData.parameters);

  d.Free;
end;

procedure generate_code_injection_script(script: TStrings; addressstring: string;
  farjmp: boolean = False; jmp1: boolean = False; original_code_min_size: integer = 1);

  function IntToStr(i: int64): string;
  begin
    if i = 0 then Result := ''
    else
      Result := SysUtils.IntToStr(i);
  end;

var
  originalcode: TStringList;
  originalbytes: array of byte;
  codesize: integer;
  a: ptrUint;
  br: ptruint;

  c: ptrUint;
  x: string;
  i, j, k: integer;
  injectnr: integer;

  enablepos: integer;
  disablepos: integer;
  enablecode: TStringList;
  disablecode: TStringList;
  jmpsize: integer;

  rewrite: TStringList;
begin

  if not processhandler.is64Bit then
    farjmp := False;

  if processhandler.system_architecture = arch_arm then
  begin
    jmpsize := 16;
  end
  else
  begin
    if jmp1 then
      jmpsize := 1
    else
      jmpsize := ifthen(farjmp, 14, 5);
  end;

  try
    a := str_to_q_word_ex('$' + addressstring);
  except
    a := symhandler.get_address_from_name(addressstring);
  end;

  c := a;

  injectnr := get_next_alloc_number(script);

  codesize := 0;

  originalcode := TStringList.Create;
  enablecode := TStringList.Create;
  disablecode := TStringList.Create;

  if original_code_min_size < jmpsize then
    original_code_min_size := jmpsize;

  while codesize < original_code_min_size do
  begin
    get_original_instruction(c, originalcode, farjmp);
    codesize := c - a;
  end;

  setlength(originalbytes, codesize);
  ReadProcessMemory(processhandle, pointer(a), @originalbytes[0], codesize, br);

  try
    with enablecode do
    begin
      if (processhandler.system_architecture = arch_x86) and processhandler.is64bit and
        (not farjmp) then
        add('alloc(newmem' + IntToStr(injectnr) + ',2048,' + addressstring + ') ')
      else
        add('alloc(newmem' + IntToStr(injectnr) + ',2048)');

      add('label(returnhere' + IntToStr(injectnr) + ')');
      add('label(originalcode' + IntToStr(injectnr) + ')');
      add('label(exit' + IntToStr(injectnr) + ')');
      add('');
      add('newmem' + IntToStr(injectnr) + ': //' + rs_aa_describe_allocated_memory);
      add('//' + rs_place_your_code_here);

      add('');
      add('originalcode' + IntToStr(injectnr) + ':');
      for i := 0 to originalcode.Count - 1 do
        add(originalcode[i]);
      add('');
      add('exit' + IntToStr(injectnr) + ':');
      if processhandler.system_architecture = arch_arm then
      begin
        if processhandler.is64Bit then
        begin
          add('ldr r#,returnhereaddress //you have to replace # with an unused register');
          add('br r#');
          add('returnhereaddress:');
          add('dq returnhere');
        end
        else
          add('b returnhere');
      end
      else
        add('jmp returnhere' + IntToStr(injectnr) + '');

      add('');
      add(addressstring + ':');

      if processhandler.system_architecture = arch_arm then
      begin
        add('ldr r#,newmemaddress //you have to replace # with an unused register');
        add('br r#');
        add('newmemaddress:');
        add('dq newmem');
      end
      else
      begin

        if jmp1 then
          add('jmp1 newmem')
        else
        begin
          if farjmp then
            add('jmp far newmem' + IntToStr(injectnr) + '')
          else
            add('jmp newmem' + IntToStr(injectnr) + '');
        end;
      end;

      if codesize > jmpsize then
      begin
        if codesize - jmpsize > 1 then
          add('nop ' + inttohex(codesize - jmpsize, 1))
        else
          add('nop');
      end;

      add('returnhere' + IntToStr(injectnr) + ':');
      add('');
    end;

    with disablecode do
    begin
      add('dealloc(newmem' + IntToStr(injectnr) + ')');
      add(addressstring + ':');
      x := 'db';
      for i := 0 to length(originalbytes) - 1 do
        x := x + ' ' + inttohex(originalbytes[i], 2);
      add(x);

      for i := 0 to originalcode.Count - 1 do
      begin
        add('//' + originalcode[i]);
      end;

    end;

    getenableanddisablepos(script, enablepos, disablepos);

    if enablepos >= 0 then
    begin
      while enablepos < script.Count - 1 do
      begin
        if pos('//', trim(script[enablepos + 1])) = 1 then Inc(enablepos)
        else
          break;
      end;
    end;

    for i := enablecode.Count - 1 downto 0 do
      script.Insert(enablepos + 1, enablecode[i]);

    getenableanddisablepos(script, enablepos, disablepos);

    if disablepos >= 0 then
    begin
      while disablepos < script.Count - 1 do
      begin
        if pos('//', trim(script[disablepos + 1])) = 1 then Inc(enablepos)
        else
          break;
        Inc(disablepos);
      end;

      for i := disablecode.Count - 1 downto 0 do
        script.Insert(disablepos + 1, disablecode[i]);
    end;
  finally
    enablecode.Free;
    disablecode.Free;
    originalcode.Free;
  end;

end;

procedure tfrm_auto_inject.codeinjection1_click(Sender: TObject);
var
  a: ptruint;
  mi: TModuleInfo;
  address: string;
  original_code_min_size: integer;
begin
  if parent is t_memory_browser then
  begin
    a := min(t_memory_browser(parent).disassemblerview.selected_address,
      t_memory_browser(parent).disassemblerview.selected_address2);
    original_code_min_size := t_memory_browser(parent).disassemblerview.selectionsize;
  end
  else
  begin
    a := min(memory_browser.disassemblerview.selected_address,
      memory_browser.disassemblerview.selected_address2);
    original_code_min_size := memory_browser.disassemblerview.selectionsize;
  end;

  if symhandler.get_module_by_address(a, mi) then
    address := '"' + mi.modulename + '"+' + inttohex(a - mi.baseaddress, 1)
  else
    address := symhandler.get_name_from_address(a);

  if processhandler.is64Bit and mi5_byte_jmp.Checked and
    (find_free_block_for_region(a, 4096) = nil) then
    mi14_byte_jmp.Checked := True;

  if inputquery(rs_code_inject_template, rs_on_what_address_do_you_want_the_jump, address) then
  begin
    generate_code_injection_script(assemblescreen.Lines, address,
      (ssCtrl in GetKeyShiftState) or mi14_byte_jmp.Checked, mi1_byte_exception_jmp.Checked,
      original_code_min_size);
  end;
end;

procedure tfrm_auto_inject.panel1_resize(Sender: TObject);
begin

end;

procedure tfrm_auto_inject.cheat_tablecompliantcodee1_click(Sender: TObject);
var
  e, d: integer;
begin
  {$ifndef standalonetrainerwithassembler}

  getenableanddisablepos(assemblescreen.Lines, e, d);

  if e = -1 then
  begin
    assemblescreen.Lines.Insert(0, '[ENABLE]');
    assemblescreen.Lines.Insert(1, '//' + rs_describe_that_this_code_will_enable_the_script);
    assemblescreen.Lines.Insert(2, '');
  end;

  if d = -1 then
  begin
    assemblescreen.Lines.Add(' ');
    assemblescreen.Lines.Add(' ');
    assemblescreen.Lines.Add('[DISABLE]');
    assemblescreen.Lines.Add('//' + rs_describe_that_this_code_will_disable_the_script);
  end;
  {$endif}
end;

procedure tfrm_auto_inject.assemblescreen_change(Sender: TObject);
begin
  if self = mainform.frmLuaTableScript then
    mainform.editedsincelastsave := True;
end;

procedure tfrm_auto_inject.assigntocurrentcheattable1_click(Sender: TObject);
var
  a, b: integer;
  di: t_disable_info;
begin

  getenableanddisablepos(assemblescreen.Lines, a, b);
  if (a = -1) and (b = -1) then
  begin
    MessageDlg(rs_code_needs_enable_and_disable, mtError, [mbOK], 0);
    exit;
  end;

  di := t_disable_info.Create;
  try
    if auto_assemble(assemblescreen.Lines, True, True, True, False, di) and
      auto_assemble(assemblescreen.Lines, True, False, True, False, di) then
    begin

      mainform.add_auto_assemble_script(assemblescreen.Text);
    end
    else
      ShowMessage(rs_failed_to_add_to_table_not_all_code_is_injectable);

  except
    on e: Exception do
      MessageDlg(e.Message, mtError, [mbOK], 0);
  end;

  di.Free;

end;

procedure generate_api_hook_script(script: TStrings; address: string;
  addresstogoto: string; addresstostoreneworiginalfunction: string = '';
  nameextension: string = '0'; targetself: boolean = False);
var
  originalcode: array of string;
  original_address: array of ptrUint;
  i, j: integer;
  codesize: integer;
  a, b, c: ptrUint;

  _address: ptruint;
  _addresstogoto: ptruint;
  br: ptruint;
  x: string;

  enablepos, disablepos: integer;
  disablescript: TStringList;
  enablescript: TStringList;

  originalcodebuffer: Pbytearray;
  ab: t_assembler_bytes;

  jumpsize: integer;
  tempaddress: ptrUint;

  specifier: array of ptrUint;
  specifiernr: integer;
  s, s2: string;

  d: t_disassembler;

  originalcodestart: integer;

  is_thumb_origin: boolean;
  is_thumb_destination: boolean;

  oldhandle: thandle;
  oldsymhandler: t_sym_handler;
  processhandle: THandle;
  ProcessID: DWORD;

  unusedlocalreg: integer;
  found: boolean;
begin
  if targetself then
  begin

    oldhandle := processhandlerunit.ProcessHandle;
    processid := getcurrentprocessid;
    processhandle := getcurrentprocess;
    oldsymhandler := symhandler;
    symhandler := selfsymhandler;
    processhandler.processhandle := processhandle;
  end
  else
  begin
    processhandle := processhandler.processhandle;
  end;

  try

    d := t_disassembler.Create;
    d.showmodules := False;
    d.showsymbols := False;
    d.showsections := False;

    setlength(specifier, 0);
    setlength(originalcode, 0);
    setlength(ab, 0);
    specifiernr := 0;

    try
      a := symhandler.get_address_from_name(address);
    except
      on e: Exception do
        raise Exception.Create(address + ':' + e.message);
    end;

    try
      b := symhandler.get_address_from_name(addresstogoto);
    except
      on e: Exception do
        raise Exception.Create(addresstogoto + ':' + e.message);
    end;

    if processhandler.system_architecture = arch_arm then
    begin
      if processhandler.is64Bit then
      begin

        _address := a;
        _addresstogoto := b;

        if a > b then
        begin
          c := a;
          a := b;
          b := c;
        end;

        if b - a < $7ffff000 then
        begin

          if _addresstogoto and $fff = 0 then
            jumpsize := 8
          else
            jumpsize := 12;
        end
        else
        begin
          jumpsize := 16;
        end;

      end
      else
      begin
        is_thumb_origin := (a and 1) = 1;
        is_thumb_destination := (b and 1) = 1;

        if is_thumb_origin or is_thumb_destination then
          raise Exception.Create('The thumb instruction set is not yet suppported');

        jumpsize := 8;
        c := ptruint(find_free_block_for_region(a, 2048));
        if (c > 0) and (abs(integer(c - a)) < 31 * 1024 * 1024) then
          jumpsize := 4;
      end;
    end
    else
    begin
      if processhandler.is64bit then
      begin

        if find_free_block_for_region(a, 2048) = nil then
        begin
          Assemble('jmp ' + inttohex(b, 8), a, ab);
          jumpsize := length(ab);
        end
        else
          jumpsize := 5;
      end
      else
        jumpsize := 5;
    end;

    disablescript := TStringList.Create;
    enablescript := TStringList.Create;

    codesize := 0;
    b := a;
    while codesize < jumpsize do
    begin
      setlength(originalcode, length(originalcode) + 1);
      setlength(original_address, length(originalcode));

      original_address[length(original_address) - 1] := a;
      originalcode[length(originalcode) - 1] := d.disassemble(a, x);
      i := posex('-', originalcode[length(originalcode) - 1]);
      i := posex('-', originalcode[length(originalcode) - 1], i + 1);
      originalcode[length(originalcode) - 1] :=
        copy(originalcode[length(originalcode) - 1], i + 2, length(originalcode[length(originalcode) - 1]));

      codesize := a - b;
    end;

    getmem(originalcodebuffer, codesize);
    if ReadProcessMemory(processhandle, pointer(b), originalcodebuffer, codesize, br) then
    begin
      disablescript.Add(address + ':');
      x := 'db';

      for i := 0 to br - 1 do
        x := x + ' ' + inttohex(originalcodebuffer[i], 2);

      disablescript.Add(x);
    end;

    freememandnil(originalcodebuffer);
    originalcodebuffer := nil;

    with enablescript do
    begin
      if (processhandler.system_architecture = arch_x86) and (not processhandler.is64bit) then
        add('alloc(originalcall' + nameextension + ',1024)')
      else
      begin
        add('alloc(originalcall' + nameextension + ',1024,' + address + ')');

        if processhandler.system_architecture = arch_x86 then
        begin
          add('alloc(jumptrampoline' + nameextension + ',64,' + address +
            '); //special jump trampoline in the current region (64-bit)');
          add('label(jumptrampoline' + nameextension + 'address)');
        end;
      end;

      add('label(returnhere' + nameextension + ')');
      add('');
      if addresstostoreneworiginalfunction <> '' then
      begin
        add(addresstostoreneworiginalfunction + ':');
        if processhandler.is64Bit then
          add('dq originalcall' + nameextension)
        else
          add('dd originalcall' + nameextension);
      end;
      add('');
      add('originalcall' + nameextension + ':');

      originalcodestart := enablescript.Count;

      if (processhandler.system_architecture = arch_arm) and processhandler.is64Bit then
      begin
        unusedlocalreg := 9;
        found := False;
        while not found do
        begin
          found := True;
          for i := 0 to length(originalcode) - 1 do
          begin
            s := uppercase(originalcode[i]);
            if s.Contains('X' + unusedlocalreg.ToString) or
              s.Contains('W' + unusedlocalreg.ToString) then
            begin
              found := False;
              break;
            end;
          end;

          if not found then
            Inc(unusedlocalreg);
        end;
      end;

      for i := 0 to length(originalcode) - 1 do
      begin

        add(originalcode[i]);
      end;

      Inc(originalcodestart, specifiernr);
      for i := 0 to length(specifier) - 1 do
      begin
        for j := 0 to length(original_address) - 1 do
        begin
          if specifier[i] = original_address[j] then
          begin
            enablescript[originalcodestart + j] :=
              'specifier' + nameextension + IntToStr(i) + ':' + enablescript[originalcodestart + j];
          end;
        end;
      end;

      i := 0;

      while i < enablescript.Count do
      begin
        j := pos(':', enablescript[i]);

        if j > 0 then
        begin
          s := enablescript[i];
          s2 := copy(s, j + 1, length(s));
          Delete(i);
          Insert(i, copy(s, 1, j));
          Inc(i);
          Insert(i, s2);
        end;

        Inc(i);
      end;

      if processhandler.system_architecture = arch_arm then
      begin
        if processhandler.is64Bit then
        begin
          add('ldr x' + unusedlocalreg.tostring + ',returnaddress');
          add('br x' + unusedlocalreg.tostring);
          add('returnaddress:');
          add('dq returnhere');
        end
        else
        begin
          add('b returnhere' + nameextension);
        end;
      end
      else
        add('jmp returnhere' + nameextension);

      add('');

      if processhandler.system_architecture = arch_arm then
      begin
        if processhandler.is64Bit then
        begin
        end
        else
        begin
          add('jumptrampoline' + nameextension + ':');
          if is_thumb_destination then
          begin
            raise Exception.Create(rs_thumb_instructions_are_not_yet_implemented);
            if is_thumb_origin then
            begin
              add('thumb:b ' + addresstogoto);
            end
            else
            begin
              add('bx jumptrampoline_armtothumb+1');
              add('jumptrampoline_armtothumb:');
              add('thumb:bl ' + addresstogoto);
              add('thumb:bx jumptrampoline_thumbtoarm');
              add('jumptrampoline_thumbtoarm');
              add('bx lr');
            end;
          end
          else
            add('b ' + addresstogoto);
        end;
      end
      else
      if processhandler.is64bit and (processhandler.system_architecture = arch_x86) then
      begin
        add('jumptrampoline' + nameextension + ':');
        add('jmp [jumptrampoline' + nameextension + 'address]');
        add('jumptrampoline' + nameextension + 'address:');
        add('dq ' + addresstogoto);
        add('');
      end;

      add(address + ':');

      if processhandler.system_architecture = arch_arm then
      begin
        if processhandler.is64Bit then
        begin
          if jumpsize = 8 then
          begin
            add('adrp x0,' + _addresstogoto.ToHexString(8));
            add('br x0');
          end;
          if jumpsize = 12 then
          begin
            add('adrp x0,' + (_addresstogoto and $fffffffffffff000).ToHexString(8));
            add('add x0,x0,' + (_addresstogoto and $fff).ToHexString(1));
            add('br x0');
          end
          else
          begin
            add('ldr x0,targetaddress');
            add('br x0');
            add('targetaddress:');
            add('dq ' + addresstogoto);
          end;
        end
        else
        begin
          add('B jumptrampoline' + nameextension);
        end;
      end
      else
      begin
        if processhandler.is64bit then
          add('jmp jumptrampoline' + nameextension)
        else
          add('jmp ' + addresstogoto);

        while codesize > jumpsize do
        begin
          add('nop');
          Dec(codesize);
        end;
      end;

      add('returnhere' + nameextension + ':');

      add('');
    end;

    getenableanddisablepos(script, enablepos, disablepos);

    if disablepos <> -1 then
    begin
      with disablescript do
      begin
        add('dealloc(originalcall' + nameextension + ')');
        if processhandler.is64bit then
          add('dealloc(jumptrampoline' + nameextension + ')');
      end;

      for i := 0 to disablescript.Count - 1 do
        script.Insert(disablepos + i + 1, disablescript[i]);
    end;

    getenableanddisablepos(script, enablepos, disablepos);

    if enablepos <> -1 then
    begin
      for i := 0 to enablescript.Count - 1 do
        script.Insert(enablepos + i + 1, enablescript[i]);
    end
    else
      script.AddStrings(enablescript);

    disablescript.Free;
    enablescript.Free;

    d.Free;

  finally
    if targetself then
    begin
      processhandler.processhandle := oldhandle;
      symhandler := oldsymhandler;
    end;
  end;
end;

procedure tfrm_auto_inject.api_hook1_click(Sender: TObject);

  function IntToStr(i: int64): string;
  begin
    if i = 0 then Result := ''
    else
      Result := SysUtils.IntToStr(i);
  end;

var
  address: string;

  a: ptrUint;
  x: string;
  i, j, k: integer;

  injectnr: integer;
begin
  if parent is t_memory_browser then
    a := t_memory_browser(parent).disassemblerview.selected_address
  else
    a := memory_browser.disassemblerview.selected_address;

  address := inttohex(a, 8);

  with tfrm_ap_ihook_template_settings.Create(self) do

  begin
    try
      injectnr := 0;
      for i := 0 to assemblescreen.Lines.Count - 1 do
      begin
        j := pos('alloc(newmem', lowercase(assemblescreen.Lines[i]));
        if j <> 0 then
        begin
          x := copy(assemblescreen.Lines[i], j + 12, length(assemblescreen.Lines[i]));
          x := copy(x, 1, pos(',', x) - 1);
          try
            k := StrToInt(x);
            if injectnr <= k then
              injectnr := k + 1;
          except
            Inc(injectnr);
          end;
        end;
      end;

      edit1.Text := address;
      if showmodal <> mrOk then exit;

      generate_api_hook_script(assemblescreen.Lines, edit1.Text, edit2.Text,
        edit3.Text, IntToStr(injectnr));

    finally
      Free;
    end;
  end;

end;

procedure tfrm_auto_inject.save_as1_click(Sender: TObject);
begin
  if savedialog1.Execute then
    save1.Click;
end;

procedure tfrm_auto_inject.FormShow(Sender: TObject);
var
  reg: Tregistry;

  preferedwidth, prefered_height: integer;
begin
  if not shownonce then
  begin
    if overridefont <> nil then
      assemblescreen.Font.Assign(overridefont)
    else
      assemblescreen.Font.Size := 10;

    reg := tregistry.Create;
    try
      if reg.OpenKey('\Software\' + strDebloatEngine + '\Auto Assembler\', False) then
      begin
        if reg.valueexists('Font.name') then
          assemblescreen.Font.Name := reg.readstring('Font.name');

        if reg.valueexists('Font.size') then
          assemblescreen.Font.size := reg.ReadInteger('Font.size');

        if reg.valueexists('Font.quality') then
          assemblescreen.Font.quality := TFontQuality(reg.ReadInteger('Font.quality'));
      end;
    finally
      reg.Free;
    end;

    if not loaded_form_position then
    begin
      preferedwidth := assemblescreen.CharWidth * 50 + assemblescreen.Gutter.Width;
      prefered_height := assemblescreen.LineHeight * 8 + panel1.Height;

      if clientwidth < preferedwidth then
        clientwidth := preferedwidth;

      if clientheight < prefered_height then
        clientheight := prefered_height;
    end;

    shownonce := True;
  end;

  if editscript then
    btn_execute.Caption := str_ok;

  assemblescreen.SetFocus;
end;

procedure tfrm_auto_inject.assemblescreen_key_down(Sender: TObject; var Key: word;
  Shift: TShiftState);
begin
end;

procedure tfrm_auto_inject.mi_call_lua_click(Sender: TObject);
var
  luaserverinit: TStringList;
  i: integer;

  needsinit1: boolean;
begin
  needsinit1 := True;

  for i := 0 to assemblescreen.Lines.Count - 1 do
    if trim(assemblescreen.Lines[i]) = 'luacall(openLuaServer(''CELUASERVER''))' then
      needsinit1 := False;

  if needsinit1 then
  begin
    luaserverinit := TStringList.Create;
    if processhandler.is64bit then
      luaserverinit.add('loadlibrary(luaclient-x86_64.dll)')
    else
      luaserverinit.add('loadlibrary(luaclient-i386.dll)');

    luaserverinit.add('luacall(openLuaServer(''CELUASERVER''))');

    luaserverinit.add('');
    luaserverinit.add('CELUA_ServerName:');
    luaserverinit.add('db ''CELUASERVER'',0');
    luaserverinit.add('');

    luaserverinit.add('{');
    luaserverinit.add('//luacall call example:');
    if processhandler.is64bit then
    begin
      luaserverinit.add('//Make sure rsp is aligned on a 16-byte boundary when calling this function');
      luaserverinit.add(
        'mov rcx, addresstostringwithfunction //(The lua function will have access to the variable passed by name "parameter")');
      luaserverinit.add('mov rdx, integervariableyouwishtopasstolua');
      luaserverinit.add('sub rsp,20');
      luaserverinit.add(
        'call CELUA_ExecuteFunction // or CELUA_ExecuteFunctionAsync if you don''t need GUI access or want to handle it yourself');
      luaserverinit.add('add rsp,20');
      luaserverinit.add('');
      luaserverinit.add('//------');
      luaserverinit.add('//Alternate call by ref example:');
      luaserverinit.add('');
      luaserverinit.add('mov ecx,[addresswithluafunctionidstored]');
      luaserverinit.add('test ecx,ecx');
      luaserverinit.add('jne short hasrefid');
      luaserverinit.add('');
      luaserverinit.add('mov rcx,addresswithluafunctionname');
      luaserverinit.add(
        'call CELUA_GetFunctionReferenceFromName  //Basically calls createRef(functionname) and returns the value');
      luaserverinit.add('mov [addresswithluafunctionidstored],eax');
      luaserverinit.add('mov ecx,eax');
      luaserverinit.add('');
      luaserverinit.add('hasrefid:');
      luaserverinit.add('mov edx,numberofparameterstopass');
      luaserverinit.add('mov r8,addresswithparameterlist  //could be the stack.  e.g lea r8,[rsp+8]');
      luaserverinit.add('mov [r8],param1');
      luaserverinit.add('mov [r8+8],param2');
      luaserverinit.add('mov [r8+c],param3');
      luaserverinit.add('//...');
      luaserverinit.add(
        'mov r9,0 //0=no async, 1=async.  Use async if you do not wish to update the GUI. Faster');
      luaserverinit.add('call CELUA_ExecuteFunctionByReference');
      luaserverinit.add('');
      luaserverinit.add('When done RAX will contain the result of the lua function');
      luaserverinit.add(
        'And as per 64-bit calling convention, RCX, RDX, R8, R9, R10, R11 may have been altered. So save/restore them beforehand');

    end
    else
    begin
      luaserverinit.add('push integervariableyouwishtopasstolua');
      luaserverinit.add(
        'push addresstostringwithfunction  //(The lua function will have access to the variable passed by name "parameter")');
      luaserverinit.add('call CELUA_ExecuteFunction');
      luaserverinit.add('');
      luaserverinit.add('//------');
      luaserverinit.add('//Alternate call by ref example:');
      luaserverinit.add('');
      luaserverinit.add('mov eax,[addresswithluafunctionidstored]');
      luaserverinit.add('test eax,eax');
      luaserverinit.add('jne short hasrefid');
      luaserverinit.add('');
      luaserverinit.add('push addresswithluafunctionname');
      luaserverinit.add(
        'call CELUA_GetFunctionReferenceFromName  //Basically calls createRef(functionname) and returns the value');
      luaserverinit.add('mov [addresswithluafunctionidstored],eax');

      luaserverinit.add('hasrefid:');
      luaserverinit.add('mov [addresswithparameterlist],param1');
      luaserverinit.add('mov [addresswithparameterlist+4],param2');
      luaserverinit.add('mov [addresswithparameterlist+8],param3');
      luaserverinit.add('//...');
      luaserverinit.add(
        'push 0 //0=no async, 1=async.  Use async if you do not wish to update the GUI. Faster');
      luaserverinit.add('push addresswithparameterlist');
      luaserverinit.add('push numberofparameterstopass');
      luaserverinit.add('push eax //push the reference ID of the function');
      luaserverinit.add('call CELUA_ExecuteFunctionByReference');
      luaserverinit.add('');

      luaserverinit.add('When done EAX will contain the result of the lua function');
      luaserverinit.add(
        'And as per common 32-bit calling convention, EDX and ECX could have been altered. So save/restore them beforehand');
    end;

    luaserverinit.add('}');

    for i := 0 to luaserverinit.Count - 1 do
      assemblescreen.Lines.Insert(0 + i, luaserverinit[i]);

    luaserverinit.Free;
  end;

end;

procedure tfrm_auto_inject.coderelocation1_click(Sender: TObject);
var
  starts, stops: string;
  start, stop, current: ptrUint;
  x: ptrUint;
  i, j: integer;

  labels: TStringList;
  output: TStringList;
  s: string;

  a, b: string;
  prev: ptrUint;

  ok: boolean;
begin
  {$ifndef standalonetrainerwithassembler}
  starts := inttohex(memory_browser.disassemblerview.selected_address, 8);
  stops := inttohex(memory_browser.disassemblerview.selected_address + 128, 8);

  if inputquery(rs_start_address + ':', rs_code_relocation_template, starts) then
  begin
    start := str_to_q_word_ex('$' + starts);
    if inputquery(rs_end_address_last_bytes_are_included_if_necesary,
      rs_code_relocation_template, stops) then
    begin
      stop := str_to_q_word_ex('$' + stops);

      output := TStringList.Create;
      labels := TStringList.Create;
      labels.Duplicates := dupIgnore;
      labels.Sorted := True;

      output.add('alloc(newmem,' + IntToStr(abs(integer(stop - start)) * 2) + ')');
      output.add('');
      output.add('newmem:');

      try
        current := start;

        while current < stop do
        begin
          prev := current;
          s := disassemble(current);
          i := posex('-', s);
          i := posex('-', s, i + 1);
          s := copy(s, i + 2, length(s));

          i := pos(' ', s);
          a := copy(s, 1, i - 1);
          b := copy(s, i + 1, length(s));

          if length(a) > 1 then
          begin
            if (lowercase(a) = 'loop') or (lowercase(a[1]) = 'j') or (lowercase(a) = 'call') then
            begin
              try
                x := symhandler.get_address_from_name(b);
                if (x >= start) and (x <= stop) then
                begin
                  labels.Add('orig_' + inttohex(x, 8));
                  s := a + ' orig_' + inttohex(x, 8);
                end;
              except

              end;
            end;
          end;

          output.add('orig_' + inttohex(prev, 8) + ':');
          output.add(s);
        end;

        labels.Sort;

        for i := 0 to labels.Count - 1 do
          output.Insert(2 + i, 'label(' + labels[i] + ')');

        output.Insert(2 + labels.Count, '');

        i := 2 + labels.Count + 1;
        while i < output.Count do
        begin
          if pos('orig_', output[i]) > 0 then
          begin

            ok := False;
            for j := 0 to labels.Count - 1 do
              if labels[j] + ':' = output[i] then
              begin
                ok := True;
                break;
              end;

            if not ok then
              output.Delete(i)
            else
            begin
              output.Insert(i, '');
              Inc(i, 2);
            end;
          end
          else
            Inc(i);
        end;

        assemblescreen.Lines.AddStrings(output);

      finally
        output.Free;
      end;

    end;

  end;
  {$endif}
end;

function tfrm_auto_inject.getTabCount: integer;
begin
  if tablist <> nil then
    Result := tablist.Count
  else
    Result := 1;
end;

procedure tfrm_auto_inject.set_tab_count(Count: integer);
begin
  if tablist = nil then
    mi_new_tab.Click;

  while tablist.Count > Count do
    deleteTab(TabCount - 1);

  while tablist.Count < Count do
    mi_new_tab.Click;

  if Count = 1 then
    tablist.Visible := False;
end;

function tfrm_auto_inject.get_tab_script(index: integer): string;
begin
  Result := '';
  if index >= 0 then
  begin
    if (tablist = nil) and (index = 0) then
      exit(assemblescreen.Lines.Text);

    if index < tablist.Count then
    begin
      if tablist.selected_tab = index then
        exit(assemblescreen.Lines.Text)
      else
        exit(taa_script_tab_data(tablist.TabData[index]).script);
    end;
  end;

end;

procedure tfrm_auto_inject.set_tab_script(index: integer; script: string);
var
  i: integer;
  td: taa_script_tab_data;
begin
  if index >= 0 then
  begin
    if (tablist = nil) and (index = 0) then
    begin
      assemblescreen.Lines.Text := script;
      exit;
    end;

    if index < tablist.Count then
    begin
      if tablist.selected_tab = index then
      begin
        assemblescreen.Lines.Text := script;
        assemblescreen.ClearUndo;
      end
      else
      begin
        td := taa_script_tab_data(tablist.TabData[index]);
        td.script := script;

        if td.undogroups <> nil then
        begin
          for i := 0 to td.undogroups.Count - 1 do
            TSynEditUndoGroup(td.undogroups[i]).Free;

          td.undogroups.Clear;
        end;
      end;
    end;
  end;
end;

procedure tfrm_auto_inject.mi_new_tab_click(Sender: TObject);
var
  i: integer;
begin
  {$ifndef standalonetrainerwithassembler}
  if not mi_new_tab.Visible then exit;

  if tablist = nil then
  begin
    tablist := t_tablist.Create(self);
    tablist.Height := 20;
    tablist.Align := alTop;
    tablist.Visible := False;
    tablist.on_tab_change := tlist_on_tab_change;
    tablist.on_tab_create := tlist_on_tab_create;
    tablist.on_tab_destroy := tlist_on_tab_destroy;

    tablist.color := GetRGBColorResolvingParent;

    tablist.Parent := panel2;

    tablist.Height := tablist.Canvas.TextHeight('WwJjDdQq') + 4;
    tablist.BorderSpacing.Top := 4;
    tablist.PopupMenu := tab_menu;

    Inc(newtab_count);
    i := tablist.AddTab(rs_script1);
  end;

  tablist.Visible := True;

  Inc(newtab_count);
  i := tablist.AddTab(rs_script + IntToStr(newtab_count));
  tablist.selected_tab := i;
  {$endif}
end;

procedure tfrm_auto_inject.tlist_on_tab_change(Sender: TObject; oldselection: integer);
var
  undolist: TSynEditUndoList;
  undoitem: TSynEditUndoItem;
  undogroup: TSynEditUndoGroup;

  ssl: TSynEditStringList;
  sel: TSynEditLines;
  i, j: integer;

  p: tpoint;

  l: TList;
begin
  {$ifndef standalonetrainerwithassembler}

  ssl := TSynEditStringList(assemblescreen.s_lines);

  if oldselection >= 0 then
  begin
    taa_script_tab_data(tablist.TabData[oldselection]).script := assemblescreen.Text;
    taa_script_tab_data(tablist.TabData[oldselection]).filename := opendialog1.FileName;
    taa_script_tab_data(tablist.TabData[oldselection]).topline := assemblescreen.TopLine;
    p := assemblescreen.CaretXY;
    taa_script_tab_data(tablist.TabData[oldselection]).carretpos := p;

    if ssl is TSynEditStringList then
    begin
      if taa_script_tab_data(tablist.TabData[oldselection]).undogroups = nil then
        taa_script_tab_data(tablist.TabData[oldselection]).undogroups := TList.Create;

      taa_script_tab_data(tablist.TabData[oldselection]).undogroups.Clear;

      repeat
        undogroup := ssl.UndoList.PopItem;
        if undogroup <> nil then
          taa_script_tab_data(tablist.TabData[oldselection]).undogroups.Add(undogroup);

      until undogroup = nil;

      setlength(taa_script_tab_data(tablist.TabData[oldselection]).flags, ssl.Count);
      for i := 0 to ssl.Count - 1 do
        taa_script_tab_data(tablist.TabData[oldselection]).flags[i] := ssl.Flags[i];
    end;

  end;

  assemblescreen.BeginUpdate(False);
  assemblescreen.Text := taa_script_tab_data(tablist.current_tab_data).script;
  opendialog1.FileName := taa_script_tab_data(tablist.current_tab_data).filename;
  assemblescreen.TopLine := taa_script_tab_data(tablist.current_tab_data).topline;
  p := taa_script_tab_data(tablist.current_tab_data).carretpos;
  assemblescreen.CaretXY := p;
  assemblescreen.EndUpdate;

  assemblescreen.ClearUndo;
  l := TList.Create;

  if (ssl is TSynEditStringList) and
    (taa_script_tab_data(tablist.current_tab_data).undogroups <> nil) then
  begin
    for i := taa_script_tab_data(tablist.current_tab_data).undogroups.Count - 1 downto 0 do
    begin
      l.Clear;
      undogroup := taa_script_tab_data(tablist.current_tab_data).undogroups[i];

      repeat
        undoitem := undogroup.Pop;
        if undoitem <> nil then
          l.add(undoitem)
        else
          undogroup.Free;
      until undoitem = nil;

      ssl.UndoList.BeginBlock;
      for j := l.Count - 1 downto 0 do
      begin
        undoitem := l[j];
        ssl.UndoList.AddChange(undoitem);
      end;
      ssl.UndoList.EndBlock;
    end;

    taa_script_tab_data(tablist.current_tab_data).undogroups.Clear;

    for i := 0 to length(taa_script_tab_data(tablist.current_tab_data).flags) - 1 do
      ssl.Flags[i] := taa_script_tab_data(tablist.current_tab_data).flags[i];
  end;

  l.Free;

  {$endif}
end;

procedure tfrm_auto_inject.tlist_on_tab_create(Sender: TObject; index: integer);
begin
  t_tablist(Sender).TabData[index] := taa_script_tab_data.Create;
end;

procedure tfrm_auto_inject.tlist_on_tab_destroy(Sender: TObject; index: integer);
var
  d: taa_script_tab_data;
begin
  if t_tablist(Sender).TabData[index] <> nil then
  begin
    d := taa_script_tab_data(t_tablist(Sender).TabData[index]);
    if d.undogroups <> nil then
    begin
      while d.undogroups.Count > 0 do
      begin
        TSynEditUndoGroup(d.undogroups[0]).Free;
        d.undogroups.Delete(0);
      end;

      d.undogroups.Free;
    end;
    d.Free;
    t_tablist(Sender).TabData[index] := nil;
  end;
end;

function checkScript(script: string; out errorreason: string): boolean;
var
  r: integer;
begin
  r := luaL_loadstring(lua_vm, PChar(script));

  Result := (r = 0) and lua_isfunction(lua_vm, -1);
  if not Result then
    errorReason := lua_tostring(lua_vm, -1);

  lua_pop(lua_vm, 1);
end;

procedure tfrm_auto_inject.mi_lua_syntax_check_click(Sender: TObject);
var
  i, r: integer;
  s: string;
  hasError: boolean;
begin
  hasError := False;

  if tablist = nil then
  begin
    if not checkscript(assemblescreen.Text, s) then
    begin
      hasError := True;
      lua_getglobal(lua_vm, 'print');
      lua_pushstring(lua_vm, format(rs_error_in_script_no_tab, [s]));
      lua_pcall(lua_vm, 1, 0, 0);
    end;
  end
  else
  begin
    taa_script_tab_data(tablist.current_tab_data).script := assemblescreen.Text;

    for i := 0 to tablist.Count - 1 do
    begin
      if not checkscript(taa_script_tab_data(tablist.TabData[i]).script, s) then
      begin
        hasError := True;
        s := format(rs_error_in_script, [tablist.TabText[i], s]);

        lua_getglobal(lua_vm, 'print');
        lua_pushstring(lua_vm, s);
        lua_pcall(lua_vm, 1, 0, 0);

      end;
    end;
  end;

  if not hasError then
    ShowMessage(rs_everything_ok);
end;

procedure tfrm_auto_inject.mi_move_left_click(Sender: TObject);
begin

  tablist.move_tab_left(selected_tab);
end;

procedure tfrm_auto_inject.mi_move_right_click(Sender: TObject);
begin
  tablist.move_tab_right(selected_tab);
end;

procedure tfrm_auto_inject.mi_rename_tab_click(Sender: TObject);
var
  v: string;
begin
  v := tablist.TabText[selected_tab];
  if InputQuery(rs_rename_tab, rs_new_name_question, v) then
    tablist.TabText[selected_tab] := v;
end;

procedure tfrm_auto_inject.gutterclick(Sender: TObject; X, Y, Line: integer; mark: TSynEditMark);
begin
  if assemblescreen.Lines.Count > line then
  begin
    assemblescreen.CaretY := line;
    assemblescreen.CaretX := 0;
    assemblescreen.SelectLine(True);
  end;
end;

procedure tfrm_auto_inject.FormCreate(Sender: TObject);
var
  i: integer;
  x: array of integer;
  reg: tregistry;

  fq: TFontQuality;
begin
  {$ifndef ONEBYTEJUMPS}
  mi1_byte_exception_jmp.Visible := False;
  Separator1.Visible := False;
  {$endif}

  {$ifndef standalonetrainerwithassembler}

  aa_highlighter := t_syn_aa_syn.Create(self);
  cpp_highlighter := TSynCppSyn.Create(self);
  lua_highlighter := t_syn_lua_syn.Create(self);
  reload_highlighter_settings;

  assemble_search := TSyneditSearch.Create;

  assemblescreen := t_syn_edit_plus.Create(self);
  assemblescreen.BorderStyle := bsNone;
  assemblescreen.Highlighter := aa_highlighter;
  assemblescreen.Options := SYNEDIT_DEFAULT_OPTIONS - [eoScrollPastEol] + [eoTabIndent] + [eoKeepCaretX];
  fq := assemblescreen.Font.Quality;
  if not (fq in [fqCleartypeNatural, fqDefault]) then
    assemblescreen.Font.quality := fqDefault;

  assemblescreen.WantTabs := True;
  assemblescreen.TabWidth := 4;

  assemblescreen_caret := TSynPluginMultiCaret.Create(assemblescreen);
  assemblescreen_caret.EnableWithColumnSelection := True;
  assemblescreen_caret.DefaultMode := mcmMoveAllCarets;
  assemblescreen_caret.DefaultColumnSelectMode := mcmCancelOnCaretMove;

  assemblescreen.Gutter.MarksPart.Visible := False;
  assemblescreen.Gutter.Visible := True;
  assemblescreen.Gutter.LineNumberPart.Visible := True;
  assemblescreen.Gutter.LeftOffset := 1;
  assemblescreen.Gutter.RightOffset := 1;

  assemblescreen.Align := alClient;
  assemblescreen.PopupMenu := PopupMenu1;
  assemblescreen.Parent := panel2;

  assemblescreen.Gutter.OnGutterClick := gutterclick;

  assemblescreen.Name := 'Assemblescreen';
  assemblescreen.Text := '';

  assemblescreen.OnChange := assemblescreen_change;

  assemblescreen.Color := colorset.TextBackground;
  assemblescreen.Font.color := colorset.FontColor;
  assemblescreen.Gutter.Color := clBtnFace;
  assemblescreen.Gutter.LineNumberPart.MarkupInfo.Background := clBtnFace;
  assemblescreen.Gutter.SeparatorPart.MarkupInfo.Background := clBtnFace;

  setlength(x, 0);
  loaded_form_position := load_form_position(self, x);

  reg := tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\Auto Assembler\', False) then
    begin
      if reg.valueexists('Show Line Numbers') then
        assemblescreen.Gutter.linenumberpart.Visible := reg.ReadBool('Show Line Numbers');

      if reg.valueexists('Show Gutter') then
        assemblescreen.Gutter.Visible := reg.ReadBool('Show Gutter');

      if reg.valueexists('smart tabs') then
        if reg.ReadBool('smart tabs') then
          assemblescreen.Options := assemblescreen.options + [eoSmartTabs]
        else
          assemblescreen.Options := assemblescreen.options - [eoSmartTabs];

      if reg.valueexists('tabs to spaces') then
        if reg.ReadBool('tabs to spaces') then
          assemblescreen.Options := assemblescreen.options + [eoTabsToSpaces]
        else
          assemblescreen.Options := assemblescreen.options - [eoTabsToSpaces];

      if reg.valueexists('tab width') then
        assemblescreen.tabwidth := reg.ReadInteger('tab width');
    end;

  finally
    reg.Free;
  end;

  for i := 0 to length(auto_assembler_templates) - 1 do
    addTemplate(i);

  {$endif}

  {$ifdef darwin}
  miCut.ShortCut:=TextToShortCut('Meta+X');
  miCopy.ShortCut:=TextToShortCut('Meta+C');
  miPaste.ShortCut:=TextToShortCut('Meta+V');
  mi_undo.ShortCut:=TextToShortCut('Meta+Z');
  mi_redo.ShortCut:=TextToShortCut('Shift+Meta+X');
  mi_find.ShortCut:=TextToShortCut('Meta+F');
  mi_find_next.ShortCutKey2:=TextToShortcut('Meta+G');

  mi_new_window.Shortcut:=TextToShortCut('Meta+N');
  load1.Shortcut:=TextToShortCut('Meta+O');
  save1.Shortcut:=TextToShortCut('Meta+S');

  if assemblescreen<>nil then
  begin
    i:=assemblescreen.Keystrokes.FindCommand(ecSelectAll);
    if i<>-1 then assemblescreen.Keystrokes[i].ShortCut:=TextToShortCut('Meta+A');

    i:=assemblescreen.Keystrokes.FindCommand(ecLineStart);
    if i<>-1 then assemblescreen.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Left');

    i:=assemblescreen.Keystrokes.FindCommand(ecLineEnd);
    if i<>-1 then assemblescreen.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Right');

    i:=assemblescreen.Keystrokes.FindCommand(ecEditorTop);
    if i<>-1 then assemblescreen.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Up');

    i:=assemblescreen.Keystrokes.FindCommand(ecEditorBottom);
    if i<>-1 then assemblescreen.Keystrokes[i].ShortCut:=TextToShortCut('Meta+Down');

  end;

  if processhandler.system_architecture=arch_arm then emplate1.visible:=false;

  {$endif}

end;

procedure tfrm_auto_inject.tab_menu_popup(Sender: TObject);
var
  p: tpoint;
begin
  p := tablist.ScreenToClient(mouse.CursorPos);
  selected_tab := tablist.get_tab_index_at(p.x, p.y);

  mi_move_left.Enabled := selected_tab > 0;
  mi_move_right.Enabled := selected_tab < tablist.Count - 1;
end;

procedure tfrm_auto_inject.TabControl1Change(Sender: TObject);
begin

end;

procedure tfrm_auto_inject.syntaxhighlighting1_click(Sender: TObject);
begin
  {$ifndef standalonetrainerwithassembler}

  Syntaxhighlighting1.Checked := not Syntaxhighlighting1.Checked;
  if Syntaxhighlighting1.Checked then
  begin
    if script_mode = sm_lua then
      assemblescreen.Highlighter := lua_highlighter
    else if script_mode = sm_auto_assembler then
      assemblescreen.Highlighter := aa_highlighter;
  end
  else
    assemblescreen.Highlighter := nil;

  {$endif}
end;

procedure tfrm_auto_inject.deleteTab(index: integer);
var
  oldtabindex: integer;
begin
  if (tablist <> nil) and (index >= 0) and (tablist.Count > 1) and (index < tablist.Count) then
  begin
    oldtabindex := tablist.selected_tab;
    taa_script_tab_data(tablist.current_tab_data).script := assemblescreen.Text;
    taa_script_tab_data(tablist.current_tab_data).filename := OpenDialog1.FileName;
    tablist.RemoveTab(index);

    if tablist.selected_tab = -1 then
    begin
      if tablist.Count > oldtabindex then
        tablist.selected_tab := oldtabindex
      else
        tablist.selected_tab := tablist.Count - 1;
    end;

    if tablist.Count = 1 then
      tablist.Visible := False;
  end;
end;

procedure tfrm_auto_inject.close1_click(Sender: TObject);
begin
  {$ifndef standalonetrainerwithassembler}

  if messagedlg(Format(rs_are_you_sure_you_want_to_close, [tablist.TabText[selected_tab]]),
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    deleteTab(selected_tab);
  {$endif}
end;

procedure tfrm_auto_inject.injectscript(createthread: boolean);
var
  i: integer;
  setenvscript: TStringList;
  ce_alloc_array: tce_alloc_array;
  callscriptscript: TStringList;

  totalmem: dword;
  totalwritten: dword;
  address: pointer;
  mi: TModuleInfo;
  hasjustloadedundercdll: boolean;

  aawindowwithstub: tfrm_auto_inject;

  s: string;

  ignore: dword;
  th: thandle;
begin
  {$ifndef standalonetrainerwithassembler}

  {$endif}
end;

procedure tfrm_auto_inject.injectincurrentprocess1_click(Sender: TObject);
begin
  injectscript(False);

end;

procedure tfrm_auto_inject.injectintocurrentprocessandexecute1_click(Sender: TObject);
begin
  injectscript(True);
end;

procedure tfrm_auto_inject.mi_cut_click(Sender: TObject);
begin
  assemblescreen.CutToClipboard;
end;

procedure tfrm_auto_inject.mi_copy_click(Sender: TObject);
begin
  assemblescreen.CopyToClipboard;
end;

procedure tfrm_auto_inject.miPasteClick(Sender: TObject);
begin
  assemblescreen.PasteFromClipboard;
end;

procedure tfrm_auto_inject.mi_find_click(Sender: TObject);
begin
  find_dialog1.Options := find_dialog1.Options - [frFindNext];
  if find_dialog1.Execute then
  begin
    mi_find_next.Visible := True;
    mi_find_previous.Visible := True;
  end;
end;

procedure tfrm_auto_inject.find_dialog1_find(Sender: TObject);
begin

  replace_dialog1.Options := find_dialog1.Options;
  replace_dialog1.FindText := find_dialog1.FindText;
  replace_dialog1.OnFind(replace_dialog1);

  find_dialog1.options := find_dialog1.options + [frFindNext];
end;

function tfrm_auto_inject.get_is_editing: boolean;
begin
  Result := editscript or editscript2;
end;

procedure tfrm_auto_inject.aa_pref1_click(Sender: TObject);
var
  reg: tregistry;
begin
  with tfrm_aa_edit_prefs.Create(self) do
  begin
    try
      if Execute(assemblescreen) then
      begin

        reg := tregistry.Create;
        try
          if reg.OpenKey('\Software\' + strDebloatEngine + '\Auto Assembler\', True) then
          begin
            reg.WriteString('Font.name', assemblescreen.Font.Name);
            reg.WriteInteger('Font.size', assemblescreen.Font.size);
            reg.WriteInteger('Font.quality', integer(assemblescreen.Font.Quality));

            reg.WriteBool('Show Line Numbers', assemblescreen.Gutter.linenumberpart.Visible);
            reg.WriteBool('Show Gutter', assemblescreen.Gutter.Visible);

            reg.WriteBool('smart tabs', eoSmartTabs in assemblescreen.Options);
            reg.WriteBool('tabs to spaces', eoTabsToSpaces in assemblescreen.Options);
            reg.WriteInteger('tab width', assemblescreen.TabWidth);
          end;

        finally
          reg.Free;
        end;
      end;
    finally
      Free;
    end;
  end;
end;

procedure tfrm_auto_inject.FormDestroy(Sender: TObject);
begin

  begin
    saveformposition(self);

  end;
end;

procedure tfrm_auto_inject.mi_undo_click(Sender: TObject);
begin
  assemblescreen.Undo;
end;

procedure add_snapshot_as_comment(script: TStrings; address: ptruint; radius: integer = 10);
var
  i, j: integer;
  a: ptruint;
  s, tmps: string;
  addressString: string;
  bytes_string: string;
  opcode_string: string;
  special_string: string;

  addresslist: TStringList;
  bytes_list: TStringList;
  code_list: TStringList;
  max_bytes_size: integer;
  address_linenr: integer;

  d: t_disassembler;
begin
  script.Add('');
  script.Add('{');
  script.Add('// ORIGINAL CODE - INJECTION POINT: ' + symhandler.get_name_from_address(address));
  script.Add('');

  max_bytes_size := 0;

  d := t_disassembler.Create;
  d.showmodules := symhandler.showmodules;
  d.showsymbols := symhandler.showsymbols;
  d.showsections := symhandler.showsections;

  addresslist := TStringList.Create;
  bytes_list := TStringList.Create;
  code_list := TStringList.Create;

  try
    a := address;

    for i := 1 to radius do
      a := previous_opcode(a);

    address_linenr := radius;

    for i := 1 to radius * 2 + 1 do
    begin
      addressString := symhandler.get_name_from_address(a);
      s := d.disassemble(a, tmps);
      split_disassembled_string(s, False, tmps, bytes_string, opcode_string, special_string);

      bytes_string := '';
      if (a > address) and (d.LastDisassembleData.address < address) then
      begin

        opcode_string := 'db ';

        setlength(d.LastDisassembleData.Bytes, length(d.LastDisassembleData.Bytes) - (a - address));
        for j := 0 to length(d.LastDisassembleData.Bytes) - 1 do
        begin
          opcode_string := opcode_string + inttohex(d.LastDisassembleData.Bytes[j], 2) + ' ';
          bytes_string := bytes_string + inttohex(d.LastDisassembleData.Bytes[j], 2) + ' ';
        end;

        a := address;
      end
      else
      begin
        for j := 0 to length(d.LastDisassembleData.Bytes) - 1 do
          bytes_string := bytes_string + inttohex(d.LastDisassembleData.Bytes[j], 2) + ' ';
      end;

      addressList.add(addressString);
      bytes_list.add(bytes_string);
      code_list.add(opcode_string);

      max_bytes_size := max(length(bytes_string), max_bytes_size);
    end;

    for i := 0 to addresslist.Count - 1 do
    begin
      if i = address_linenr then script.Add('// ---------- INJECTING HERE ----------');
      script.Add(addressList[i] + ': ' + PadRight(bytes_list[i], max_bytes_size) +
        ' - ' + code_list[i]);
      if i = address_linenr then script.Add('// ---------- DONE INJECTING  ----------');
    end;

    script.Add('}');

  finally
    addresslist.Free;
    bytes_list.Free;
    code_list.Free;

    d.Free;

  end;
end;

function get_next_alloc_number(Script: TStrings): integer;
var
  i, j: integer;
  injectnr: integer;
  x: string;
begin
  Result := 0;
  for i := 0 to script.Count - 1 do
  begin
    x := lowercase(trim(script[i]));

    if copy(x, 1, 12) = 'alloc(newmem' then
    begin
      x := copy(x, 13, pos(',', x) - 13);
      try
        if x = '' then
        begin
          if Result = 0 then
            Result := 2;
        end
        else
        begin
          j := StrToInt(x);
          if Result <= j then
            Result := j + 1;
        end;
      except
        Inc(Result);
      end;
    end;
  end;
end;

procedure generate_full_injection_script(Script: TStrings; address: string;
  comment_radius: integer = 10; farjmp: boolean = False; jmp1: boolean = False;
  original_code_min_size: integer = 1);
var
  originalcode: TStringList;
  originalbytes: array of byte;
  codesize: integer;
  a: ptrUint;
  br: ptruint;
  c: ptrUint;
  x: string;
  i, j, k: integer;
  injectnr: integer;
  nr: string;
  aob_string: string;
  p: integer;

  enablepos: integer;
  disablepos: integer;
  initialcode: TStringList;
  enablecode: TStringList;
  disablecode: TStringList;

  original_address: ptrUint;
  AddressString: string;
  max_bytes_size: integer;
  addressList: TStringList;
  bytes_list: TStringList;
  code_list: TStringList;
  startIndex: integer;

  inject_first_line: integer;
  inject_last_line: integer;
  dline: t_disassembly_line;
  dd_bytes: string;

  mi: TModuleInfo;
  jmpsize: integer;
begin
  if not processhandler.is64Bit then
    farjmp := False;

  if jmp1 then
    jmpsize := 1
  else
    jmpsize := ifthen(farjmp, 14, 5);

  try
    a := str_to_q_word_ex('$' + address);
  except
    a := symhandler.get_address_from_name(address);
  end;

  ZeroMemory(@mi, sizeof(mi));
  symhandler.get_module_by_address(a, mi);

  c := a;
  injectnr := get_next_alloc_number(script);
  if injectnr = 0 then nr := ''
  else
    nr := SysUtils.IntToStr(injectnr);

  originalcode := TStringList.Create;
  codesize := 0;

  if original_code_min_size < jmpsize then
    original_code_min_size := jmpsize;

  while codesize < original_code_min_size do
  begin
    get_original_instruction(c, originalcode, farjmp);
    codesize := c - a;
  end;

  setlength(originalbytes, codesize);
  ReadProcessMemory(processhandle, pointer(a), @originalbytes[0], codesize, br);

  getenableanddisablepos(script, enablepos, disablepos);

  if enablepos = -1 then
  begin
    script.Insert(0, '[ENABLE]');
    script.Insert(1, '');
  end;

  if disablepos = -1 then
  begin
    script.Add('[DISABLE]');
    script.Add('');
  end;

  dline := t_disassembly_line.Create;
  initialcode := TStringList.Create;
  enablecode := TStringList.Create;
  disablecode := TStringList.Create;
  addressList := TStringList.Create;
  bytes_list := TStringList.Create;
  code_list := TStringList.Create;

  try
    aob_string := '';
    for i := 0 to length(originalbytes) - 1 do
    begin
      if i > 0 then
        aob_string := aob_string + ' ';
      aob_string := aob_string + inttohex(originalbytes[i], 2);
    end;

    with initialcode do
    begin
      add('define(address' + nr + ',' + address + ')');
      add('define(bytes' + nr + ',' + aob_string + ')');
      add('');
    end;

    with enablecode do
    begin
      add('assert(address' + nr + ',bytes' + nr + ')');
      if processhandler.is64bit and (not farjmp) then
        add('alloc(newmem' + nr + ',$1000,' + address + ')')
      else
        add('alloc(newmem' + nr + ',$1000)');
      add('');
      add('label(code' + nr + ')');
      add('label(return' + nr + ')');
      add('');
      add('newmem' + nr + ':');

      add('');
      add('code' + nr + ':');
      for i := 0 to originalcode.Count - 1 do
        add('  ' + originalcode[i]);
      add('  jmp return' + nr + '');

      add('');
      add('address' + nr + ':');
      if jmp1 then
        add('  jmp1 newmem')
      else
      begin
        if farjmp then
          add('  jmp far newmem' + nr + '')
        else
          add('  jmp newmem' + nr + '');
      end;

      if codesize > jmpsize then
      begin
        if codesize - jmpsize > 1 then
          add('  nop ' + inttohex(codesize - jmpsize, 1))
        else
          add('  nop');
      end;

      add('return' + nr + ':');
      add('');
    end;

    with disablecode do
    begin
      add('address' + nr + ':');
      add('  db bytes' + nr);
      for i := 0 to originalcode.Count - 1 do
        add('  // ' + originalcode[i]);
      add('');
      add('dealloc(newmem' + nr + ')');
    end;

    getenableanddisablepos(script, enablepos, disablepos);
    p := 0;
    if (enablepos > 0) then
      p := enablepos;
    for i := initialcode.Count - 1 downto 0 do
      script.Insert(p, initialcode[i]);

    getenableanddisablepos(script, enablepos, disablepos);
    p := script.Count - 1;
    if (disablepos > 0) then
      p := disablepos;
    for i := enablecode.Count - 1 downto 0 do
      script.Insert(p, enablecode[i]);

    for i := 0 to disablecode.Count - 1 do
      script.Add(disablecode[i]);

    script.Insert(0, '{ Game   : ' + copy(mainform.ProcessLabel.Caption,
      pos('-', mainform.ProcessLabel.Caption) + 1, length(mainform.ProcessLabel.Caption)));
    script.Insert(1, '  Version: ');
    script.Insert(2, '  Date   : ' + FormatDateTime('YYYY-MM-DD', Now));
    script.Insert(3, '  Author : ' + UserName);
    script.Insert(4, '');
    script.Insert(5, '  This script does blah blah blah');
    script.Insert(6, '}');
    script.Insert(7, '');

    add_snapshot_as_comment(script, a, comment_radius);

  finally
    initialcode.Free;
    enablecode.Free;
    disablecode.Free;
    addressList.Free;
    bytes_list.Free;
    code_list.Free;
    dline.Free;

    originalcode.Free;
  end;

end;

procedure tfrm_auto_inject.menu_full_injection_click(Sender: TObject);
var
  a: ptruint;
  address: string;
  mi: TModuleInfo;
begin
  a := min(memory_browser.disassemblerview.selected_address,
    memory_browser.disassemblerview.selected_address2);

  if symhandler.get_module_by_address(a, mi) then
    address := '"' + mi.modulename + '"+' + inttohex(a - mi.baseaddress, 1)
  else
    address := inttohex(a, 8);

  if processhandler.is64Bit and mi5_byte_jmp.Checked and
    (find_free_block_for_region(a, 4096) = nil) then
    mi14_byte_jmp.Checked := True;

  if inputquery(rs_code_inject_template, rs_on_what_address_do_you_want_the_jump, address) then
    generate_full_injection_script(assemblescreen.Lines, address, 10,
      (ssCtrl in GetKeyShiftState) or mi14_byte_jmp.Checked, mi1_byte_exception_jmp.Checked,
      memory_browser.disassemblerview.SelectionSize);
end;

procedure tfrm_auto_inject.mi_replace_click(Sender: TObject);
begin
  replace_dialog1.Execute;
end;

procedure tfrm_auto_inject.reload_highlighter_settings;
begin
  lua_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);
  aa_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\AA Highlighter' + darkmodestring);
  cpp_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\CPP Highlighter' + darkmodestring);
end;

procedure tfrm_auto_inject.MenuItem2Click(Sender: TObject);
var
  frm_highlighter_editor: tfrm_highlighter_editor;
begin
  frm_highlighter_editor := tfrm_highlighter_editor.Create(self);
  lua_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);
  frm_highlighter_editor.highlighter := lua_highlighter;
  if frm_highlighter_editor.showmodal = mrOk then
  begin
    lua_highlighter.SaveToRegistry(HKEY_CURRENT_USER,
      '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);
    reload_highlighter_settings;
    reload_all_lua_engine_highlighters;
  end;

  frm_highlighter_editor.Free;

end;

procedure tfrm_auto_inject.menu_item3_click(Sender: TObject);
var
  frm_highlighter_editor: tfrm_highlighter_editor;
begin
  frm_highlighter_editor := tfrm_highlighter_editor.Create(self);
  aa_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\AA Highlighter' + darkmodestring);
  frm_highlighter_editor.highlighter := aa_highlighter;
  if frm_highlighter_editor.showmodal = mrOk then
  begin
    aa_highlighter.SaveToRegistry(HKEY_CURRENT_USER,
      '\Software\' + strDebloatEngine + '\AA Highlighter' + darkmodestring);
    reload_all_auto_inject_highlighters;
  end;

  frm_highlighter_editor.Free;
end;

procedure tfrm_auto_inject.MenuItem1Click(Sender: TObject);
var
  frm_highlighter_editor: tfrm_highlighter_editor;
begin
  frm_highlighter_editor := tfrm_highlighter_editor.Create(self);
  cpp_highlighter.load_from_registry_default(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\CPP Highlighter' + darkmodestring);

  frm_highlighter_editor.highlighter := cpp_highlighter;
  if frm_highlighter_editor.showmodal = mrOk then
  begin
    cpp_highlighter.SaveToRegistry(HKEY_CURRENT_USER,
      '\Software\' + strDebloatEngine + '\CPP Highlighter' + darkmodestring);
    reload_all_auto_inject_highlighters;
  end;

  frm_highlighter_editor.Free;
end;

procedure tfrm_auto_inject.mi1_byte_exception_jmp_click(Sender: TObject);
begin
  if mi1_byte_exception_jmp.Checked then
  begin
    mi5_byte_jmp.Caption := rs_less_than2gb_distance;
    mi14_byte_jmp.Caption := rs_more_than2gb_distance;
  end
  else
  begin
    mi5_byte_jmp.Caption := rs5_byte_jmp;
    mi14_byte_jmp.Caption := rs14_byte_jmp;
  end;

end;

procedure generate_aob_injection_script(script: TStrings; address: string;
  symbolname: string; comment_radius: integer = 10; farjmp: boolean = False;
  jmp1: boolean = False; original_code_min_size: integer = 1);
var
  a, a2: ptrUint;
  originalcode: TStringList;
  originalbytes: array of byte;
  codesize: integer;
  aob_string: string;
  injectnr: integer;
  nr: string;

  enablepos: integer;
  disablepos: integer;

  br: ptruint;
  c: ptrUint;
  x: string;
  i, j, k: integer;
  p: integer;
  Count: integer;

  initialcode: TStringList;
  enablecode: TStringList;
  disablecode: TStringList;

  max_bytes_size: integer;
  addressList: TStringList;
  bytes_list: TStringList;
  code_list: TStringList;
  dd_bytes: string;

  mi: TModuleInfo;
  dline: t_disassembly_line;
  inject_first_line: integer;
  inject_last_line: integer;
  result_aob: string;
  result_offset: integer;
  symbol_name_with_offset: string;
  jmpsize: integer;
begin
  if not processhandler.is64Bit then
    farjmp := False;

  if jmp1 then
    jmpsize := 1
  else
    jmpsize := ifthen(farjmp, 14, 5);

  try
    a := str_to_q_word_ex('$' + address);
  except
    a := symhandler.get_address_from_name(address);
  end;

  mi.baseaddress := 0;
  symhandler.get_module_by_address(a, mi);

  c := a;
  injectnr := get_next_alloc_number(script);
  if injectnr = 0 then nr := ''
  else
    nr := SysUtils.IntToStr(injectnr);

  originalcode := TStringList.Create;
  codesize := 0;

  if original_code_min_size < jmpsize then
    original_code_min_size := jmpsize;

  while codesize < original_code_min_size do
  begin
    get_original_instruction(c, originalcode, farjmp);
    codesize := c - a;
  end;

  setlength(originalbytes, codesize);
  ReadProcessMemory(processhandle, pointer(a), @originalbytes[0], codesize, br);

  getenableanddisablepos(script, enablepos, disablepos);

  if enablepos = -1 then
  begin
    script.Insert(0, '[ENABLE]');
    script.Insert(1, '');
  end;

  if disablepos = -1 then
  begin
    script.Add('[DISABLE]');
    script.Add('');
  end;

  dline := t_disassembly_line.Create;
  initialcode := TStringList.Create;
  enablecode := TStringList.Create;
  disablecode := TStringList.Create;
  addressList := TStringList.Create;
  bytes_list := TStringList.Create;
  code_list := TStringList.Create;

  try

    result_aob := get_unique_aob(mi, a, codesize, result_offset);

    if result_offset <> 0 then
      symbol_name_with_offset := symbolName + '+' + IntToHex(result_offset, 2)
    else
      symbol_name_with_offset := symbolName;

    aob_string := '';
    for i := 0 to length(originalbytes) - 1 do
    begin
      if i > 0 then
        aob_string := aob_string + ' ';
      aob_string := aob_string + IntToHex(originalbytes[i], 2);
    end;

    with enablecode do
    begin
      if (mi.baseAddress > 0) then
        add('aobscanmodule(' + symbolName + ',' + mi.modulename + ',' +
          result_aob + ') // should be unique')
      else
        add('aobscan(' + symbolName + ',' + result_aob + ') // should be unique');

      if processhandler.is64bit and (not farjmp) then
        add('alloc(newmem' + nr + ',$1000,' + symbolname + ')')
      else
        add('alloc(newmem' + nr + ',$1000)');
      add('');
      add('label(code' + nr + ')');
      add('label(return' + nr + ')');
      add('');
      add('newmem' + nr + ':');

      add('');
      add('code' + nr + ':');
      for i := 0 to originalcode.Count - 1 do
        add('  ' + originalcode[i]);
      add('  jmp return' + nr + '');

      add('');
      add(symbol_name_with_offset + ':');
      if jmp1 then
        add('  jmp1 newmem')
      else
      begin
        if farjmp then
          add('  jmp far newmem' + nr + '')
        else
          add('  jmp newmem' + nr + '');
      end;

      if codesize > jmpsize then
      begin
        if codesize - jmpsize > 1 then
          add('  nop ' + inttohex(codesize - jmpsize, 1))
        else
          add('  nop');
      end;

      add('return' + nr + ':');
      add('registersymbol(' + symbolName + ')');
      add('');
    end;

    with disablecode do
    begin
      add(symbol_name_with_offset + ':');
      add('  db ' + aob_string);
      add('');
      add('unregistersymbol(' + symbolName + ')');
      add('dealloc(newmem' + nr + ')');
    end;

    getenableanddisablepos(script, enablepos, disablepos);
    p := 0;
    if (enablepos > 0) then
      p := enablepos;
    for i := initialcode.Count - 1 downto 0 do
      script.Insert(p, initialcode[i]);

    getenableanddisablepos(script, enablepos, disablepos);
    p := script.Count - 1;
    if (disablepos > 0) then
      p := disablepos;
    for i := enablecode.Count - 1 downto 0 do
      script.Insert(p, enablecode[i]);

    for i := 0 to disablecode.Count - 1 do
      script.Add(disablecode[i]);

    script.Insert(0, '{ ' + rs_aaaob_template_game + '   : ' +
      copy(mainform.ProcessLabel.Caption, pos('-', mainform.ProcessLabel.Caption) +
      1, length(mainform.ProcessLabel.Caption)));
    script.Insert(1, '  ' + rs_aaaob_template_version + ': ');
    script.Insert(2, '  ' + rs_aaaob_template_date + '   : ' + FormatDateTime('YYYY-MM-DD', Now));
    script.Insert(3, '  ' + rs_aaaob_template_author + ' : ' + UserName);
    script.Insert(4, '');
    script.Insert(5, '  ' + rs_aaaob_template_blabla);
    script.Insert(6, '}');
    script.Insert(7, '');

    add_snapshot_as_comment(script, a, comment_radius);

  finally
    initialcode.Free;
    enablecode.Free;
    disablecode.Free;
    addressList.Free;
    bytes_list.Free;
    code_list.Free;
    dline.Free;
  end;

end;

procedure tfrm_auto_inject.menu_aob_injection_click(Sender: TObject);
var
  a: ptruint;
  address: string;
  nr: string;
  i, j, k: integer;
  injectnr: integer;
  x: string;
  mi: TModuleInfo;
  symbolname: string;
begin
  a := min(memory_browser.disassemblerview.selected_address,
    memory_browser.disassemblerview.selected_address2);

  if symhandler.get_module_by_address(a, mi) then
    address := '"' + mi.modulename + '"+' + inttohex(a - mi.baseaddress, 1)
  else
    address := inttohex(a, 8);

  if processhandler.is64Bit and mi5_byte_jmp.Checked and
    (find_free_block_for_region(a, 4096) = nil) then
    mi14_byte_jmp.Checked := True;

  if inputquery(rs_code_inject_template, rs_on_what_address_do_you_want_the_jump, address) then
  begin
    injectnr := get_next_alloc_number(assemblescreen.Lines);
    if injectnr = 0 then nr := ''
    else
      nr := SysUtils.IntToStr(injectnr);

    symbolname := 'INJECT' + nr;

    if inputquery(rs_code_inject_template, rs_what_identifier_do_you_want_to_use, symbolName) then
      generate_aob_injection_script(assemblescreen.Lines, address, symbolname,
        10, (ssCtrl in GetKeyShiftState) or mi14_byte_jmp.Checked, mi1_byte_exception_jmp.Checked,
        memory_browser.disassemblerview.SelectionSize);
  end;
end;

function get_unique_aob(mi: TModuleInfo; address: ptrUint; codesize: integer;
  var result_offset: integer): string;
var
  size: integer;
  dline: t_disassembly_line;

  mask_flags: array of boolean;
  mask_bytes: array of byte;
  flags: array of boolean;
  br: ptruint;
  aob: string;
  i, j, k: integer;

  ms: t_mem_scan;
  minaddress: ptruint;
  maxaddress: ptrUint;
  found_address: ptrUint;
  foundCount: integer;
  fl: t_found_list;

  instructionOffset: integer;
  shortest_after: integer;
  shortest_before_index: integer;
  shortest_before_length: integer;

  finds: array of taob_find;

  function CountMatches(offset: integer; size: integer): integer;
  var
    i: integer;
    Count: integer;
    flength: integer;
  begin
    Count := 0;
    for i := 0 to Length(finds) - 1 do
    begin
      if finds[i].IsMatch(mask_bytes, mask_flags, offset, offset + size - 1) then
        Count := Count + 1;
      if Count > 1 then break;
    end;
    Result := Count;
  end;

begin
  size := 40 + codesize;
  SetLength(mask_bytes, size);
  SetLength(mask_flags, size);
  ReadProcessMemory(processhandle, pointer(address - 20), @mask_bytes[0], size, br);

  dline := t_disassembly_line.Create;

  aob := '';
  for i := 0 to codesize - 1 do
  begin
    if (i > 0) then aob := aob + ' ';
    aob := aob + inttohex(mask_bytes[20 + i], 2);
  end;

  ms := t_mem_scan.Create(nil);
  ms.parse_protectionflags('');
  ms.onlyone := False;
  if mi.baseaddress > 0 then
  begin
    minaddress := mi.baseaddress;
    maxaddress := mi.baseaddress + mi.basesize;
  end else
  begin
    minaddress := 0;
    {$ifdef cpu64}
    if processhandler.is64Bit then
      maxaddress := qword($7fffffffffffffff)
    else
    {$endif}
    begin
      if Is64bitOS then
        maxaddress := $ffffffff
      else
        maxaddress := $7fffffff;
    end;
  end;
  ms.OnlyOne := False;
  fl := t_found_list.Create(nil, ms, '');
  ms.first_scan(so_exact_value, vt_byte_array, rt_truncated, aob, '', minaddress,
    maxaddress, True, False, False, True, fsm_aligned, '1');
  ms.WaitTillReallyDone;
  foundCount := fl.Initialize(vt_byte_array, nil);

  if foundCount = 1 then
  begin
    result_offset := 0;
    Result := aob;
    fl.Free;
    ms.Free;
    exit;
  end;

  dline.Init(address - 128, mi);

  while (dline.Address <= (address + 20)) do
  begin

    if (dline.Address < address) and ((dline.Address + dline.Size) > address) then
      dline.Shorten(address - dline.Address);
    j := (dline.Address + 20) - address;
    k := j + dline.Size - 1;
    if (k >= 0) and (j <= (codesize + 39)) then
    begin

      flags := dline.get_mask_flags();
      for i := j to k do
      begin
        instructionOffset := i - j;
        if (i >= 0) and (i <= 39 + codesize) and (instructionOffset >= 0) then
        begin
          if (i < 20) or (i >= (20 + codesize)) then
            mask_flags[i] := flags[instructionOffset]
          else
            mask_flags[i] := False;
        end;
      end;
    end;

    dline.Init(dline.Address + dline.Size, mi);
  end;

  SetLength(finds, foundCount);
  for i := 0 to foundCount - 1 do
  begin
    finds[i].Init(fl.GetAddress(i), codesize);
  end;

  fl.Free;
  ms.Free;

  shortest_after := 100;
  shortest_before_index := 19;
  shortest_before_length := 100;
  for i := codesize + 1 to codesize + 20 do
  begin
    if CountMatches(20, i) = 1 then
    begin
      shortest_after := i;
      break;
    end;
  end;

  for i := 19 downto 0 do
  begin

    for j := codesize + (20 - i) to Min(shortest_before_length - 1,
        Min(shortest_after - 6, (40 + codesize) - i)) do
    begin
      if CountMatches(i, j) = 1 then
      begin
        shortest_before_index := i;
        shortest_before_length := j;
        break;
      end;
    end;
  end;

  if shortest_after < shortest_before_length then
  begin
    shortest_before_length := shortest_after;
    shortest_before_index := 20;
  end;

  if shortest_before_length >= 100 then begin
    Result := rs_error_could_not_find_unique_aob_tried_code + aob + '"';
    exit;
  end;

  aob := '';
  for i := 0 to shortest_before_length - 1 do
  begin
    if i <> 0 then aob := aob + ' ';
    if mask_flags[i + shortest_before_index] then
      aob := aob + '*'
    else
      aob := aob + IntToHex(mask_bytes[i + shortest_before_index], 2);
  end;

  dline.Free;

  result_offset := 20 - shortest_before_index;
  Result := aob;
end;

procedure t_disassembly_line.Init(_address: ptrUint; _mi: TModuleInfo);
var
  x: string;
  pos1: integer;
  pos2: integer;
  i: integer;
  original: string;
begin
  Address := _address;
  Original := disassembler.disassemble(_address, Comment);

  Size := _address - Address;
  original_hex_bytes := disassembler.get_last_bytestring;
  Code := disassembler.LastDisassembleData.prefix + ' ' + Disassembler.LastDisassembleData.opcode +
    ' ' + disassembler.LastDisassembleData.parameters;

  if (_mi.basesize = 0) or (_address < _mi.baseaddress) or
    (_address > (_mi.baseaddress + _mi.basesize)) then
    AddressString := inttohex(Address, 8)
  else
    AddressString := '"' + _mi.modulename + '"+' + inttohex(Address - _mi.baseaddress, 1);
end;

function t_disassembly_line.get_hex_bytes: string;
var
  i: integer;
begin
  Result := '';

  if length(Disassembler.LastDisassembleData.Bytes) >= size then
  begin
    for i := 0 to size - 1 do
      Result := Result + inttohex(Disassembler.LastDisassembleData.Bytes[i], 2) + ' ';
  end;
end;

function t_disassembly_line.is_starter: boolean;
begin
  Result := code = 'push ebp';
end;

function t_disassembly_line.is_ender: boolean;
begin
  Result := Disassembler.LastDisassembleData.isret;
end;

function t_disassembly_line.IsValid: boolean;
begin
  Result := True;
  if size > 0 then
  begin
    if Disassembler.LastDisassembleData.Bytes[0] = $cc then
      Result := False
    else
    if size > 1 then
    begin
      if (Disassembler.LastDisassembleData.Bytes[0] = 0) and
        (Disassembler.LastDisassembleData.Bytes[1] = 0) then
        Result := False;
    end;
  end;
end;

function t_disassembly_line.get_mask_flags: TBooleanArray;
var
  masked: TBooleanArray;
  index: integer;
  i, pos1, pos2: integer;
  part: string;
  mask: boolean;
  Count: integer;
begin
  Result := [];
  setlength(Result, size);

  pos1 := Disassembler.LastDisassembleData.prefixsize;
  for i := 0 to Disassembler.LastDisassembleData.seperator_count - 1 do
  begin
    pos2 := Disassembler.LastDisassembleData.Seperators[i];
    if pos2 > size then
      pos2 := size;

    mask := (pos2 <= size) and (pos2 - pos1 = 4) and
      (abs(pinteger(@Disassembler.LastDisassembleData.Bytes[pos1])^) >= $10000);

    for index := pos1 to pos2 - 1 do
      Result[index] := mask;

    pos1 := pos2;
  end;

  for index := pos1 to size - 1 do
    Result[index] := False;
end;

procedure t_disassembly_line.Shorten(_newSize: integer);
var
  i, j: integer;
  hexbytes: string;
begin

  Size := _newSize;
  original_hex_bytes := get_hex_bytes;
  Code := 'db ' + original_hex_bytes + ' // SHORTENED TO HIT INJECTION FROM: ' + Code;
end;

constructor t_disassembly_line.Create;
begin
  disassembler := t_disassembler.Create;
  Disassembler.showsymbols := False;
  Disassembler.showmodules := True;
  Disassembler.showsections := False;
  Disassembler.dataOnly := False;
end;

destructor t_disassembly_line.Destroy;
begin
  if assigned(Disassembler) then
    Disassembler.Free;

  inherited Destroy;
end;

procedure taob_find.Init(_address: ptrUint; _codesize: integer);
var
  i: integer;
  br: ptruint;
begin
  Address := _address;
  Size := _codeSize + 40;
  SetLength(Bytes, Size);
  ReadProcessMemory(processhandle, pointer(Address - 20), @Bytes[0], Size, br);
end;

function taob_find.IsMatch(var mask_bytes: array of byte; var mask_flags: TBooleanArray;
  startIndex, endIndex: integer): boolean;
var
  i: integer;
  mf: boolean;
  mb: byte;
  b: byte;
begin
  for i := startIndex to endIndex do
  begin
    if (i > 0) and (i < Length(Bytes)) then
    begin
      mf := mask_flags[i];
      mb := mask_bytes[i];
      b := Bytes[i];
      if not mask_flags[i] then
      begin
        if mask_bytes[i] <> Bytes[i] then
        begin
          Result := False;
          exit;
        end;
      end;
    end;
  end;
  Result := True;
end;

function lua_get_tab_script(L: PLua_State): integer; cdecl;
var
  frm: tfrm_auto_inject;
  index: integer;
begin
  Result := 0;
  frm := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_tointeger(L, 1);
    lua_pushstring(L, frm.tab_script[index]);
    Result := 1;
  end;
end;

function lua_set_tab_script(L: PLua_State): integer; cdecl;
var
  frm: tfrm_auto_inject;
  index: integer;
begin
  Result := 0;
  frm := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    index := lua_tointeger(L, 1);
    frm.tab_script[index] := lua_tostring(L, 2);
  end;
end;

function lua_add_tab(L: PLua_State): integer; cdecl;
var
  frm: tfrm_auto_inject;
begin
  frm := luaclass_get_class_object(L);
  frm.mi_new_tab.Click;
  if frm.tablist <> nil then
    lua_pushinteger(L, frm.tablist.Count - 1)
  else
    lua_pushinteger(L, 0);

  Result := 1;
end;

function lua_delete_tab(L: PLua_State): integer; cdecl;
var
  frm: tfrm_auto_inject;
  index: integer;
  oldtabindex: integer;
begin
  frm := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, 1);
    frm.deleteTab(index);
  end;
  Result := 0;
end;

procedure frm_auto_inject_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  custom_form_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'addTab', lua_add_tab);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteTab', lua_delete_tab);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'TabScript',
    lua_get_tab_script, lua_set_tab_script);
end;

initialization
  luaclass_register(tfrm_auto_inject, frm_auto_inject_add_meta_data);

  {$i frmautoinjectunit.lrs}

end.
