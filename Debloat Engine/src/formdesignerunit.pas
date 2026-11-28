unit formdesignerunit;

{$mode DELPHI}

interface

uses
  LCLIntf, LCLStrConsts, strutils, Classes, SysUtils, FileUtil, Forms, Controls, Graphics,
  Dialogs, ComCtrls, StdCtrls, ExtCtrls, Buttons, Menus, JvDesignSurface,
  JvDesignImp, JvDesignUtils, typinfo, PropEdits, ObjectInspector, LResources,
  maps, ExtDlgs, PopupNotifier, IDEDialogs, ceguicomponents, LMessages, luacaller,
  luahandler, cefuncproc, ListViewPropEdit, TreeViewPropEdit,
  LCLType, GraphicPropEdit, GraphPropEdits, registry, Math, LCLVersion,
  frmAnchorEditor, betterControls;

type

  t_form_designer = class(TForm)
    laz_virtual_string_tree: TToolButton;
    find_dialog: TToolButton;
    ImageList1: TImageList;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    mi_anchor_editor: TMenuItem;
    mi_anchor_editor2: TMenuItem;
    mi_menu_sep: TMenuItem;
    mi_menu_move_up: TMenuItem;
    mi_menu_move_down: TMenuItem;
    mi_add_sub_menu: TMenuItem;
    mi_setup_main_menu: TMenuItem;
    mi_add_tab: TMenuItem;
    mi_add_items: TMenuItem;
    miDelete: TMenuItem;
    miSave: TMenuItem;
    mi_save_lfm: TMenuItem;
    miLoad: TMenuItem;
    mi_load_lfm: TMenuItem;
    miBringToFront: TMenuItem;
    miSendToBack: TMenuItem;
    OpenDialog1: TOpenDialog;
    PopupMenu1: TPopupMenu;
    control_popup: TPopupMenu;
    pm_toolbar: TPopupMenu;
    SaveDialog1: TSaveDialog;
    ToolBar1: TToolBar;
    ce_button: TToolButton;
    ce_label: TToolButton;
    NoSelection: TToolButton;
    ce_panel: TToolButton;
    ce_memo: TToolButton;
    ce_edit: TToolButton;
    ce_toggle_box: TToolButton;
    ce_checkbox: TToolButton;
    ce_group_box: TToolButton;
    ce_radio_group: TToolButton;
    ce_list_box: TToolButton;
    ce_combo_box: TToolButton;
    ToolButton1: TToolButton;
    ce_timer: TToolButton;
    ce_open_dialog: TToolButton;
    ce_savedialog: TToolButton;
    ce_progressbar: TToolButton;
    ce_track_bar: TToolButton;
    ce_list_view: TToolButton;
    ce_splitter: TToolButton;
    paint_box: TToolButton;
    ce_treeview: TToolButton;
    ce_page_control: TToolButton;
    MainMenu: TToolButton;
    PopupMenu: TToolButton;
    Calendar: TToolButton;
    SelectDirectoryDialog: TToolButton;
    RadioButton: TToolButton;
    ScrollBox: TToolButton;
    CheckListBox: TToolButton;
    CECustomButton: TToolButton;
    ToolButton6: TToolButton;
    ce_image: TToolButton;
    procedure control_popup_popup(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure foundlist3_data(Sender: TObject; Item: TListItem);
    procedure MenuItem2Click(Sender: TObject);
    procedure mi_add_items_click(Sender: TObject);
    procedure mi_add_sub_menu_click(Sender: TObject);
    procedure mi_add_tab_click(Sender: TObject);
    procedure mi_anchor_editor_click(Sender: TObject);
    procedure mi_delete_click(Sender: TObject);
    procedure miLoadClick(Sender: TObject);
    procedure mi_load_lfm_click(Sender: TObject);
    procedure mi_menu_move_down_click(Sender: TObject);
    procedure mi_menu_move_up_click(Sender: TObject);
    procedure mi_save_click(Sender: TObject);
    procedure mi_save_lfm_click(Sender: TObject);
    procedure mi_bring_to_front_click(Sender: TObject);
    procedure mi_send_to_back_click(Sender: TObject);
    procedure mi_setup_main_menu_click(Sender: TObject);
    procedure PopupMenu1Popup(Sender: TObject);
    procedure tb_click(Sender: TObject);
    procedure ce_label_click(Sender: TObject);
    procedure no_selection_click(Sender: TObject);
  private

    component_to_add: string;

    saved: tmemorystream;

    surface_list: TList;

    f_on_close2: TCloseEvent;
    loadedfromsave: boolean;

    methodlist: TStringList;
    lastupdate: uint64;

    component_tree_window_proc: TWndMethod;

    object_inspector_selection_change_count: integer;
    designer_selection_change_count: integer;

    procedure update_method_list_if_needed;

    procedure oid_destroy(Sender: TObject);
    function MethodExists(const Name: string; TypeData: PTypeData;
      var MethodIsCompatible, MethodIsPublished, IdentIsMethod: boolean): boolean;
    function CompatibleMethodExists(const Name: string; InstProp: PInstProp;
      var MethodIsCompatible, MethodIsPublished, IdentIsMethod: boolean): boolean;

    procedure on_object_selected(const ASelection: TPersistentSelectionList);
    procedure OnObjectPropertyChanged(Sender: TObject);
    procedure OnComponentRenamed(AComponent: TComponent);
    procedure onRefreshPropertyValues;
    function onMethodFromLookupRoot(const Method: TMethod): boolean;

    procedure setFormName;
    procedure mousedownhack(var TheMessage: TLMessage);
  public
    oid: TObjectInspectorDlg;
    procedure designer_get_add_class(Sender: TObject; var io_class: string);
    procedure designer_selection_change(Sender: TObject);
    procedure designer_change(Sender: TObject);
    procedure object_inspector_selection_change(Sender: TObject);

    procedure surface_on_change(Sender: TObject);

    function ide_select_directory(const Title, InitialDir: string): string;
    procedure InitIDEFileDialog(AFileDialog: TFileDialog);
    function IDEMessageDialog(const aCaption, aMsg: string; DlgType: TMsgDlgType;
      Buttons: TMsgDlgButtons; const HelpKeyword: string = ''): integer;
    function IDEQuestionDialog(const aCaption, aMsg: string; DlgType: TMsgDlgType;
      Buttons: array of const; const HelpKeyword: string = ''): integer;
    procedure Modified(Sender: TObject);

    procedure DeletePersistent(var APersistent: TPersistent);

    procedure oid_on_delete(Sender: TObject);
    procedure oid_component_tree_key_down(Sender: TObject; var Key: word; Shift: TShiftState);

    function GetDesignerForm(APersistent: TPersistent): TCustomForm;

    procedure onRenameMethod(const CurName, NewName: string);
    procedure onShowMethod(const Name: string);
    function onCreateMethod(const Name: shortstring; ATypeInfo: PTypeInfo;
      APersistent: TPersistent; const APropertyPath: string): TMethod;

    function ogm(const Method: TMethod; CheckOwner: TObject; OrigLookupRoot: TPersistent): string;

    procedure OnGetMethods(TypeData: PTypeData; Proc: TGetStrProc);
    procedure on_get_compatible_methods(InstProp: PInstProp; const Proc: TGetStrProc);

    procedure on_write_method(Writer: TWriter; Instance: TPersistent;
      PropInfo: PPropInfo; const MethodValue, DefMethodValue: TMethod; var Handled: boolean);

    procedure ofm(Reader: TReader; const MethodName: string; var Address: Pointer;
      var Error: boolean);

    procedure SAD(Sender: TObject);
    procedure designForm(f: tce_form);
    procedure check_box_forboolean_click(Sender: TObject);
    property on_close2: TCloseEvent read f_on_close2 write f_on_close2;
  end;

var
  form_designer: t_form_designer;
  globalcounter: integer;

implementation

{$R *.lfm}

uses mainunit, DPIHelper, lazdialogs{$ifdef windows}, DwmApi, UxTheme{$endif}, mainunit2;

resourcestring
  rs_invalid_object = '{Invalid object}';
  rs_form_designer_caption = 'Form Designer';
  rs_form_files_frm_frm = 'Form files(*.frm)|*.FRM';
  rs_form_files_lfm_lfm = 'Form files(*.lfm)|*.LFM';
  rs_show_checkboxes_for_boolean = 'Show checkboxes for boolean';

procedure t_form_designer.setFormName;
begin
  if (GlobalDesignHook.LookupRoot <> nil) and (GlobalDesignHook.LookupRoot is TComponent) then
    Caption := rs_form_designer_caption + ':' + TComponent(GlobalDesignHook.LookupRoot).Name;
end;

procedure t_form_designer.foundlist3_data(Sender: TObject; Item: TListItem);
begin
  item.Caption := IntToStr(item.index);
  item.SubItems.Add(IntToStr(globalcounter * (1 + item.index)));
end;

procedure t_form_designer.MenuItem2Click(Sender: TObject);
var
  ClassName: string;
begin
  ClassName := '';
  if inputquery('Custom class', 'Enter the component you wish to add. (E.g TButton)', ClassName) then
  begin
    component_to_add := ClassName;
    NoSelection.Down := False;
  end;
end;

procedure t_form_designer.mi_add_items_click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to oid.PropertyGrid.RowCount - 1 do
    if oid.PropertyGrid.Rows[i].Name = 'Items' then
    begin
      oid.PropertyGrid.Rows[i].Editor.Edit;
      exit;
    end;

end;

procedure t_form_designer.mi_add_sub_menu_click(Sender: TObject);
var
  m: TMenuItem;

  mi: TMenuitem;
begin
  m := TMenuItem(oid.selection[0]);

  mi := TMenuItem.Create(tce_form(GlobalDesignHook.LookupRoot));
  mi.Name := design_unique_name(m, 'TMenuItem');

  m.Add(mi);

  tce_form(GlobalDesignHook.LookupRoot).designsurface.Change;
end;

procedure t_form_designer.mi_add_tab_click(Sender: TObject);
var
  ts: TTabSheet;
  pc: tce_page_control;
var
  b: TButton;
begin
  pc := tce_page_control(control_popup.PopupComponent);

  ts := TTabSheet.Create(tce_form(GlobalDesignHook.LookupRoot));
  ts.PageControl := pc;
  ts.Name := design_unique_name(pc, 'TTabSheet');

  tce_form(GlobalDesignHook.LookupRoot).designsurface.Messenger.design_component(ts, True);
  tce_form(GlobalDesignHook.LookupRoot).designsurface.Change;
end;

procedure t_form_designer.on_object_selected(const ASelection: TPersistentSelectionList);
begin
  if anchor_editor <> nil then
    anchor_editor.setselection(aselection);
end;

procedure t_form_designer.OnObjectPropertyChanged(Sender: TObject);
begin
  if anchor_editor <> nil then
    anchor_editor.OnObjectPropertyChanged(Sender);

  if oid <> nil then
    oid.RefreshPropertyValues;
end;

procedure t_form_designer.mi_anchor_editor_click(Sender: TObject);
var
  defaultwidth: integer;
begin
  if anchor_editor = nil then
  begin
    GlobalDesignHook.AddHandlerSetSelection(on_object_selected);
    GlobalDesignHook.AddHandlerModified(OnObjectPropertyChanged);

    anchor_editor := t_anchor_editor.Create(self);

    with anchor_editor do
    begin
      Show;

      DoAutoSize;

    end;
    anchor_editor.setSelection(oid.Selection);
  end
  else
    anchor_editor.Show;
end;

procedure t_form_designer.mi_delete_click(Sender: TObject);
begin
  if GlobalDesignHook.LookupRoot is tce_form then
    tce_form(GlobalDesignHook.LookupRoot).designsurface.delete_components;

end;

procedure t_form_designer.miLoadClick(Sender: TObject);
var
  f: tce_form;
begin
  OpenDialog1.DefaultExt := '.FRM';
  OpenDialog1.Filter := rs_form_files_frm_frm;
  if (GlobalDesignHook.LookupRoot <> nil) and (GlobalDesignHook.LookupRoot is tce_form) and
    (OpenDialog1.Execute) then
  begin

    f := tce_form(GlobalDesignHook.LookupRoot);
    GlobalDesignHook.LookupRoot := nil;

    f.LoadFromFile(UTF8ToAnsi(OpenDialog1.filename));
    GlobalDesignHook.LookupRoot := f;

    surface_on_change(self);
    setFormName;
  end;
end;

procedure t_form_designer.mi_load_lfm_click(Sender: TObject);
var
  f: tce_form;
begin
  OpenDialog1.DefaultExt := '.LFM';
  OpenDialog1.Filter := rs_form_files_lfm_lfm;
  if (GlobalDesignHook.LookupRoot <> nil) and (GlobalDesignHook.LookupRoot is tce_form) and
    (OpenDialog1.Execute) then
  begin
    f := tce_form(GlobalDesignHook.LookupRoot);

    GlobalDesignHook.LookupRoot := nil;
    f.load_from_file_lfm(UTF8ToAnsi(OpenDialog1.filename));
    GlobalDesignHook.LookupRoot := f;

    surface_on_change(self);
    setFormName;
  end;
end;

procedure t_form_designer.mi_menu_move_down_click(Sender: TObject);
var
  mi: menus.TMenuItem;
  p: menus.TMenuItem;
  i: integer;
begin
  mi := TMenuItem(oid.selection[0]);

  p := mi.parent;

  if p <> nil then
  begin
    i := p.IndexOf(mi);

    if i + 1 < p.Count then
    begin
      p.Delete(i);
      p.Insert(i + 1, mi);

      tce_form(GlobalDesignHook.LookupRoot).designsurface.Change;
      {$if lcl_fullversion < 2020000}
      oid.ComponentTree.RebuildComponentNodes;
      {$else}
      oid.ComponentTree.BuildComponentNodes(true);
{$endif}
    end;

  end;
end;

procedure t_form_designer.mi_menu_move_up_click(Sender: TObject);
var
  mi: menus.TMenuItem;
  p: menus.TMenuItem;
  i: integer;
begin
  mi := TMenuItem(oid.selection[0]);

  p := mi.parent;

  if p <> nil then
  begin
    i := p.IndexOf(mi);
    if i > 0 then
    begin
      p.Delete(i);
      p.Insert(i - 1, mi);

      tce_form(GlobalDesignHook.LookupRoot).designsurface.Change;
      {$if lcl_fullversion < 2020000}
      oid.ComponentTree.RebuildComponentNodes;
      {$else}
      oid.ComponentTree.BuildComponentNodes(true);
{$endif}
    end;

  end;
end;

procedure t_form_designer.mi_save_click(Sender: TObject);
var
  f: tce_form;
begin

  SaveDialog1.DefaultExt := '.FRM';
  SaveDialog1.Filter := rs_form_files_frm_frm;
  if (GlobalDesignHook.LookupRoot <> nil) and (GlobalDesignHook.LookupRoot is tce_form) and
    (SaveDialog1.Execute) then
  begin
    f := tce_form(GlobalDesignHook.LookupRoot);
    f.SaveToFile(Utf8ToAnsi(Savedialog1.filename));
  end;

end;

procedure t_form_designer.mi_save_lfm_click(Sender: TObject);
var
  f: tce_form;
begin
  SaveDialog1.DefaultExt := '.LFM';
  SaveDialog1.Filter := rs_form_files_lfm_lfm;
  if (GlobalDesignHook.LookupRoot <> nil) and (GlobalDesignHook.LookupRoot is tce_form) and
    (SaveDialog1.Execute) then
  begin
    f := tce_form(GlobalDesignHook.LookupRoot);

    f.save_to_file_lfm(Utf8ToAnsi(Savedialog1.filename));
  end;
end;

procedure t_form_designer.mi_bring_to_front_click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to oid.Selection.Count - 1 do
  begin
    if (oid.Selection.Items[i] is TControl) then
      tcontrol(oid.Selection.Items[i]).BringToFront;
  end;
end;

procedure t_form_designer.mi_send_to_back_click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to oid.Selection.Count - 1 do
  begin
    if (oid.Selection.Items[i] is TControl) then
      tcontrol(oid.Selection.Items[i]).SendToBack;
  end;
end;

procedure t_form_designer.mi_setup_main_menu_click(Sender: TObject);
var
  m: TMainMenu;

  mi: TMenuitem;
begin
  m := TMainMenu(oid.selection[0]);

  mi := TMenuItem.Create(tce_form(GlobalDesignHook.LookupRoot));
  mi.Name := design_unique_name(m, 'TMenuItem');

  m.Items.Add(mi);

  tce_form(GlobalDesignHook.LookupRoot).designsurface.Change;
end;

procedure t_form_designer.PopupMenu1Popup(Sender: TObject);
begin
  mi_setup_main_menu.Visible := (oid.Selection.Count > 0) and
    ((oid.selection[0] is TMainMenu) or (oid.selection[0] is TPopupMenu));
  mi_add_sub_menu.Visible := (oid.Selection.Count > 0) and (oid.selection[0] is TMenuItem);

  miBringToFront.Visible := (oid.Selection.Count > 0) and (oid.selection[0] is TControl);
  miSendToBack.Visible := miBringToFront.Visible;

  mi_anchor_editor2.Visible := miBringToFront.Visible and not (oid.selection[0] is TCustomForm);
  ;

  mi_menu_sep.Visible := mi_add_sub_menu.Visible;
  mi_menu_move_up.Visible := mi_menu_sep.Visible;
  mi_menu_move_down.Visible := mi_menu_sep.Visible;
end;

procedure t_form_designer.tb_click(Sender: TObject);
begin
  component_to_add := 'T' + (Sender as TToolbutton).Name;
end;

procedure t_form_designer.ce_label_click(Sender: TObject);
begin
end;

procedure t_form_designer.no_selection_click(Sender: TObject);
begin
  component_to_add := '';
end;

function t_form_designer.ide_select_directory(const Title, InitialDir: string): string;
begin
  Result := '';
end;

procedure t_form_designer.InitIDEFileDialog(AFileDialog: TFileDialog);
begin

end;

function t_form_designer.IDEMessageDialog(const aCaption, aMsg: string;
  DlgType: TMsgDlgType; Buttons: TMsgDlgButtons; const HelpKeyword: string = ''): integer;
begin
  Result := messagedlg(acaption, amsg, dlgtype, Buttons, HelpKeyword);
end;

function t_form_designer.IDEQuestionDialog(const aCaption, aMsg: string;
  DlgType: TMsgDlgType; Buttons: array of const; const HelpKeyword: string = ''): integer;
begin
  Result := messagedlg(acaption, amsg, dlgtype, [mbOK], HelpKeyword);
end;

procedure t_form_designer.modified(Sender: TObject);
begin
  if (GlobalDesignHook.LookupRoot <> nil) and
    (tce_form(GlobalDesignHook.LookupRoot).designsurface <> nil) then
    tce_form(GlobalDesignHook.LookupRoot).designsurface.UpdateDesigner;
end;

procedure t_form_designer.DeletePersistent(var APersistent: TPersistent);
begin

end;

procedure t_form_designer.oid_on_delete(Sender: TObject);
var
  ol: array of TObject;
  i: integer;
begin

  setlength(ol, oid.Selection.Count);
  for i := 0 to length(ol) - 1 do
    ol[i] := oid.selection[i];

  for i := 0 to length(ol) - 1 do
  begin
    if not (ol[i] is TCustomForm) then
      ol[i].Free;
  end;

  tce_form(GlobalDesignHook.LookupRoot).designsurface.ClearSelection;
  tce_form(GlobalDesignHook.LookupRoot).designsurface.UpdateDesigner;

  {$if lcl_fullversion < 2020000}
  oid.ComponentTree.RebuildComponentNodes;
  {$else}
  oid.ComponentTree.BuildComponentNodes(true);
{$endif}

end;

procedure t_form_designer.oid_component_tree_key_down(Sender: TObject;
  var Key: word; Shift: TShiftState);
begin
  if key = vk_delete then
    oid_on_delete(nil);
end;

function t_form_designer.GetDesignerForm(APersistent: TPersistent): TCustomForm;
begin
  Result := nil;

  if (GlobalDesignHook.LookupRoot <> nil) then
    Result := TCustomForm(GlobalDesignHook.LookupRoot);
end;

function t_form_designer.MethodExists(const Name: string; TypeData: PTypeData;
  var MethodIsCompatible, MethodIsPublished, IdentIsMethod: boolean): boolean;
begin
  MethodIsCompatible := True;
  MethodIsPublished := True;
  IdentIsMethod := True;
  Result := True;
end;

function t_form_designer.CompatibleMethodExists(const Name: string;
  InstProp: PInstProp; var MethodIsCompatible, MethodIsPublished, IdentIsMethod: boolean): boolean;
begin
  Result := MethodExists(Name, nil, MethodIsCompatible, MethodIsPublished, IdentIsMethod);
end;

procedure t_form_designer.OnComponentRenamed(AComponent: TComponent);
begin
  if (AComponent is TCustomForm) then
  begin
    lua_register_object(AComponent.Name, AComponent);
    setFormName;
  end
  else
    lua_register_object(TCustomForm(GlobalDesignHook.LookupRoot).Name + '_' + AComponent.Name,
      AComponent);
end;

procedure t_form_designer.onRefreshPropertyValues;
begin
end;

function t_form_designer.onMethodFromLookupRoot(const Method: TMethod): boolean;
begin
  Result := (method.code <> nil) and (TObject(method.Data) is t_lua_caller);
end;

procedure t_form_designer.FormCreate(Sender: TObject);
var
  h: TPropertyEditorHook;
  gc: TOICustomPropertyGrid;
  i: integer;
  r: TOIPropertyGridRow;
  x: array of integer;
begin
  OnGetDesignerForm := GetDesignerForm;
  LazIDESelectDirectory := ide_select_directory;
  idedialogs.InitIDEFileDialog := self.InitIDEFileDialog;
  idedialogs.StoreIDEFileDialog := self.InitIDEFileDialog;

  surface_list := TList.Create;

  GlobalDesignHook := TPropertyEditorHook.Create(self);
  GlobalDesignHook.AddHandlerCreateMethod(onCreateMethod);
  GlobalDesignHook.AddHandlerGetMethodName(ogm);
  GlobalDesignHook.AddHandlerGetMethods(onGetMethods);

  GlobalDesignHook.AddHandlerGetCompatibleMethods(on_get_compatible_methods);

  GlobalDesignHook.AddHandlerModified(Modified);

  GlobalDesignHook.AddHandlerShowMethod(onShowMethod);
  GlobalDesignHook.AddHandlerRenameMethod(onRenameMethod);

  GlobalDesignHook.AddHandlerMethodExists(MethodExists);
  GlobalDesignHook.AddHandlerCompatibleMethodExists(CompatibleMethodExists);

  GlobalDesignHook.AddHandlerComponentRenamed(OnComponentRenamed);

  GlobalDesignHook.AddHandlerRefreshPropertyValues(onRefreshPropertyValues);

  GlobalDesignHook.AddHandlerMethodFromLookupRoot(OnMethodFromLookuproot);

  setlength(x, 0);
  loadedfromsave := load_form_position(self, x);

  methodlist := TStringList.Create;
  update_method_list_if_needed;
end;

procedure t_form_designer.oid_destroy(Sender: TObject);
var
  x: array of integer;
begin
  setlength(x, 1);
  x[0] := TObjectInspectorDlg(Sender).PropertyGrid.SplitterX;
  saveformposition(TObjectInspectorDlg(Sender), x);
end;

procedure t_form_designer.FormDestroy(Sender: TObject);
begin
  saveformposition(self);
  if methodlist <> nil then
    FreeAndNil(methodlist);
end;

procedure t_form_designer.FormShow(Sender: TObject);
var
  w: integer;
  i: integer;
begin
  if not loadedfromsave then
  begin
    w := 0;
    for i := 0 to toolbar1.ButtonCount - 1 do
      Inc(w, toolbar1.Buttons[i].Width);

    if screen.Width < oid.Width + 10 + w then
      w := screen.Width - oid.Width + 10;

    self.clientwidth := w + 2;
  end;

  toolbar1.ButtonHeight := scaley(32, 96);

  self.clientheight := max(toolbar1.Height, toolbar1.ButtonHeight);
end;

procedure t_form_designer.designer_get_add_class(Sender: TObject; var io_class: string);
begin
  io_class := component_to_add;
  component_to_add := '';
  NoSelection.down := True;

  if io_class <> '' then
    oid.OnSelectPersistentsInOI := nil;

end;

procedure t_form_designer.object_inspector_selection_change(Sender: TObject);
var
  s: TPersistentSelectionList;
  i: integer;
  surface: t_jv_design_surface;

  p: TPersistent;
begin
  if object_inspector_selection_change_count <> 0 then exit;

  object_inspector_selection_change_count := 1;

  if GlobalDesignHook.LookupRoot <> nil then
  begin
    surface := tce_form(GlobalDesignHook.LookupRoot).designsurface;

    if surface <> nil then
    begin
      if surface.active then
      begin
        surface.onselectionchange := nil;
        surface.Selector.ClearSelection;

        s := oid.Selection;

        for i := 0 to s.Count - 1 do
        begin
          p := s[i];

          if p is tcontrol then
            surface.Selector.AddToSelection(tcontrol(p));
        end;

        if anchor_editor <> nil then
          GlobalDesignHook.SetSelection(oid.Selection);

        surface.onselectionchange := designer_selection_change;
      end;

    end;
  end;

  object_inspector_selection_change_count := 0;

end;

procedure t_form_designer.designer_change(Sender: TObject);
begin
end;

procedure t_form_designer.designer_selection_change(Sender: TObject);
var
  s: t_jv_design_object_array;
  i: integer;

  dr: trect;
  c: tcontrol;
  it: pinterfacetable;

  surface: t_jv_design_surface;

  sl: TPersistentSelectionList;
begin
  if designer_selection_change_count <> 0 then exit;
  designer_selection_change_count := 1;

  try

    if GlobalDesignHook = nil then exit;

    surface := t_jv_design_surface(Sender);

    if GlobalDesignHook.LookupRoot <> nil then
    begin
      if GlobalDesignHook.LookupRoot <> surface.Container then
      begin
        if (tce_form(GlobalDesignHook.LookupRoot).designsurface <> nil) and
          (tce_form(GlobalDesignHook.LookupRoot).designsurface.Selector <> nil) then
          tce_form(GlobalDesignHook.LookupRoot).designsurface.Selector.ClearSelection;
      end;

    end;

    GlobalDesignHook.LookupRoot := surface.Container;

    surface.OnSelectionChange := nil;

    s := Surface.Selected;
    if oid <> nil then
    begin

      oid.Selection.Clear;
      if length(s) > 0 then
      begin
        for i := 0 to length(s) - 1 do
        begin
          oid.Selection.Add(TPersistent(s[i]));
        end;
      end
      else
        oid.selection.add(GlobalDesignHook.LookupRoot);

      oid.RefreshSelection;
    end;

    GlobalDesignHook.SetSelection(oid.Selection);

    oid.RefreshPropertyValues;

    surface.OnSelectionChange := designer_selection_change;

    setFormName;

  finally
    designer_selection_change_count := 0;
  end;

end;

procedure t_form_designer.surface_on_change(Sender: TObject);
begin
  {$if lcl_fullversion < 2020000}
  oid.FillComponentList;
  {$else}
  oid.FillComponentList(true);
{$endif}

  oid.RefreshPropertyValues;
  oid.RefreshComponentTreeSelection;

  if GlobalDesignHook = nil then exit;

  if (GlobalDesignHook.LookupRoot <> nil) and (GlobalDesignHook.LookupRoot is tce_form) then
    tce_form(GlobalDesignHook.LookupRoot).resync_with_lua;

  oid.OnSelectPersistentsInOI := object_inspector_selection_change;
end;

function t_form_designer.onCreateMethod(const Name: shortstring; ATypeInfo: PTypeInfo;
  APersistent: TPersistent; const APropertyPath: string): TMethod;
var
  f: t_lua_caller;
  z: procedure of object;
  td: PTypeData;

  old: TMethod;

  pn: string;

  needs_to_be_created: boolean;
  header: TStringList;

  ns: string;
begin
  f := t_lua_caller.Create;

  ns := Name;
  ns := TComponent(GlobalDesignHook.LookupRoot).Name + '_' + copy(ns, RPos('.', ns) + 1);

  needs_to_be_created := False;

  if methodlist.IndexOf(Name) <> -1 then
    ns := Name
  else
    needs_to_be_created := methodlist.IndexOf(ns) = -1;

  f.luaroutine := ns;
  f.owner := APersistent;

  try
    pn := copy(APropertyPath, RPos('.', APropertyPath) + 1);
    old := GetMethodProp(APersistent, pn);
    if (old.code <> nil) and (TObject(old.Data) is t_lua_caller) then
      t_lua_caller(old.Data).Free;

  except
  end;

  header := TStringList.Create;
  Result := luacaller_get_function_header_and_method_for_type(ATypeInfo, f, ns, header);

  if needs_to_be_created then
  begin
    header.add('');
    mainform.frmLuaTableScript.assemblescreen.Lines.AddStrings(header);
  end;

  header.Free;

  onShowMethod(ns);

end;

procedure t_form_designer.onShowMethod(const Name: string);
var
  i: integer;
begin
  update_method_list_if_needed;

  i := methodlist.IndexOf(Name);
  if i <> -1 then
  begin
    mainform.frmLuaTableScript.Show;

    mainform.frmLuaTableScript.assemblescreen.SelStart := integer(methodlist.Objects[i]) + 1;
    mainform.frmLuaTableScript.assemblescreen.SelEnd := integer(methodlist.Objects[i]) + 1;
    mainform.frmLuaTableScript.assemblescreen.CaretY :=
      mainform.frmLuaTableScript.assemblescreen.CaretY + 1;

    mainform.frmLuaTableScript.assemblescreen.SetFocus;
  end;

end;

procedure t_form_designer.onRenameMethod(const CurName, NewName: string);
var
  i: integer;
  c: integer;
  wp: tpoint;
begin
  update_method_list_if_needed;

  i := methodlist.IndexOf(Name);
  if i <> -1 then
  begin
    c := integer(methodlist.objects[i]);

    mainform.frmLuaTableScript.assemblescreen.SelStart := c + 2;
    mainform.frmLuaTableScript.assemblescreen.SelEnd := c + 2;

    wp := mainform.frmLuaTableScript.assemblescreen.NextWordPos;
    mainform.frmLuaTableScript.assemblescreen.CaretXY := wp;
    mainform.frmLuaTableScript.assemblescreen.SelectWord;
  end;

end;

function t_form_designer.ogm(const Method: TMethod; CheckOwner: TObject;
  OrigLookupRoot: TPersistent): string;
begin
  if method.code = nil then
    Result := ''
  else
  begin
    if TObject(method.Data) is t_lua_caller then
      Result := t_lua_caller(method.Data).luaroutine
    else
      Result := rs_invalid_object;
  end;
end;

procedure t_form_designer.update_method_list_if_needed;
var
  s: string;
  i: integer;
  z: pchar;
  sp: TStringSearchOptions;
  sd: TSysCharSet;
  fn: string;
begin
  sd := WordDelimiters - ['_'];

  if lastupdate < MainForm.frmLuaTableScript.assemblescreen.ChangeStamp then
  begin
    lastupdate := MainForm.frmLuaTableScript.assemblescreen.ChangeStamp;

    methodlist.Clear;

    s := MainForm.frmLuaTableScript.assemblescreen.Text;

    z := nil;
    sp := [soDown, soWholeWord];
    z := PChar(s);
    repeat
      z := SearchBuf(z, length(z), 0, 0, 'function', sp);
      if z <> nil then
      begin
        fn := ExtractWord(2, z, sd);
        methodlist.AddObject(fn, TObject(z - PChar(s)));
        Inc(z, 9);
      end;

    until z = nil;
  end;
end;

procedure t_form_designer.OnGetMethods(TypeData: PTypeData; Proc: TGetStrProc);
var
  i: integer;
begin

  update_method_list_if_needed;

  for i := 0 to methodlist.Count - 1 do
    proc(methodlist[i]);

end;

procedure t_form_designer.on_get_compatible_methods(InstProp: PInstProp; const Proc: TGetStrProc);
begin
  OnGetMethods(nil, proc);
end;

procedure t_form_designer.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  if oid <> nil then
    FreeAndNil(oid);

  if anchor_editor <> nil then
    FreeAndNil(anchor_editor);

  if GlobalDesignHook <> nil then
    FreeAndNil(GlobalDesignHook);

  if assigned(f_on_close2) then
    f_on_close2(Sender, CloseAction);

end;

procedure t_form_designer.control_popup_popup(Sender: TObject);
begin
  miDelete.Visible := not (control_popup.PopupComponent is TCustomForm);
  mi_anchor_editor.Visible := miDelete.Visible;

  mi_add_items.Visible := control_popup.PopupComponent is tce_treeview;
  mi_add_tab.Visible := control_popup.PopupComponent is tce_page_control;

end;

procedure t_form_designer.on_write_method(Writer: TWriter; Instance: TPersistent;
  PropInfo: PPropInfo; const MethodValue, DefMethodValue: TMethod; var Handled: boolean);
begin
  if (MethodValue.Data <> nil) and (TObject(MethodValue.Data) is t_lua_caller) then
  begin
    writer.Driver.BeginProperty(propinfo.Name);
    writer.Driver.WriteMethodName(t_lua_caller(MethodValue.Data).luaroutine);
    writer.Driver.EndProperty;
  end;
  handled := True;
end;

procedure t_form_designer.ofm(Reader: TReader; const MethodName: string;
  var Address: Pointer; var Error: boolean);
begin
  address := nil;
  error := False;
end;

procedure t_form_designer.mousedownhack(var TheMessage: TLMessage);
var
  bm: ^TLMRButtonDown;
  n: ttreenode;
begin
  if TheMessage.msg = LM_RBUTTONDOWN then
  begin
    bm := @TheMessage;

    n := oid.ComponentTree.GetNodeAt(bm.XPos, bm.YPos);
    if n <> nil then
      oid.ComponentTree.Items.SelectOnlyThis(n);

  end;

  if assigned(component_tree_window_proc) then
    component_tree_window_proc(TheMessage);
end;

procedure t_form_designer.SAD(Sender: TObject);
begin
  if anchor_editor = nil then
    anchor_editor := t_anchor_editor.Create(self);

  anchor_editor.Show;
end;

procedure t_form_designer.check_box_forboolean_click(Sender: TObject);
var
  reg: tregistry;
begin

  {$ifndef OLDLAZARUS11}

  oid.GridControl[oipgpProperties].CheckboxForBoolean := tmenuitem(Sender).Checked;
  oid.RebuildPropertyLists;

  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine, True) then
      reg.WriteBool('FormDesigner CheckboxForBoolean',
        oid.GridControl[oipgpProperties].CheckboxForBoolean);
  finally
    reg.Free;
  end;
  {$endif}
end;

{$ifdef windows}

procedure darken_components(c: TComponent);
var
  i: integer;
  wc: TWinControl;
begin
  if c is TPageControl then
  begin
    asm
    nop
    end;
  end;

  if c is twincontrol then
  begin
    wc:=twincontrol(c);
    allow_dark_mode_for_window(wc.handle,1);
    SetWindowTheme(wc.Handle, 'explorer', nil);

    wc.Color:=clWindow;
    wc.font.color:=clWindowtext;
  end;

  for i:=0 to c.ComponentCount-1 do
    darken_components(c.Components[i]);
end;

{$endif}

procedure t_form_designer.designForm(f: tce_form);
var
  x: array of integer;
  r: trect;

  m: tmethod;

  mi_change_checkbox_setting: TMenuItem;
  reg: Tregistry;
  i: integer;
  dpmi: tmenuitem;
  ldark: dword;

  ip: TObjectInspectorPage;
  wc: TWinControl;
begin

  GlobalDesignHook.LookupRoot := f;

  setFormName;

  if oid = nil then
  begin
    oid := TObjectInspectorDlg.Create(self);
    {$ifdef windows}
    if should_apps_use_dark_mode then
    begin

      with oid do
      begin

        allow_dark_mode_for_window(handle,1);

        color:=$242424;
        if font.color=clDefault then
          font.color:=colorset.FontColor;

        if InitDwmLibrary then
        begin
          ldark:=1;
          DwmSetWindowAttribute(handle, 19, @Ldark, sizeof(Ldark));
        end;

        darken_components(oid);

        for ip:=oipgpProperties to oipgpRestricted do
        begin
          GridControl[ip].BackgroundColor:=clWindow;
          GridControl[ip].GutterColor:=clWindow;
          GridControl[ip].GutterEdgeColor:=clGray;
          GridControl[ip].HighlightColor:=clGreen;

          GridControl[ip].SubPropertiesColor:=clBlue;
          GridControl[ip].ReadOnlyColor:=clGray;
          GridControl[ip].NameFont.color:=clWindowtext;
          GridControl[ip].DefaultValueFont.color:=clWindowtext;
          GridControl[ip].ValueFont.color:=clWindowtext;
          GridControl[ip].HighlightFont.color:=clAqua;

          GridControl[ip].CheckboxForBoolean:=false;
        end;

        ComponentTree.BackgroundColor:=clWindow;
        ComponentTree.ExpandSignColor:=clWindowtext;
        ComponentTree.TreeLineColor:=clWindowtext;
        ComponentTree.Font.color:=clWindowtext;

        ComponentTree.options:=ComponentTree.options-[tvoThemedDraw];
      end;
    end;
{$endif}

    oid.AutoSize := False;
    oid.PropertyEditorHook := GlobalDesignHook;
    oid.ShowFavorites := False;
    oid.ComponentTree.PopupMenu := popupmenu1;

    oid.EnableHookGetSelection := True;

    {$ifndef OLDLAZARUS11}
    reg := tregistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
      begin
        if reg.ValueExists('FormDesigner CheckboxForBoolean') then
          oid.GridControl[oipgpProperties].CheckboxForBoolean :=
            reg.ReadBool('FormDesigner CheckboxForBoolean')
        else
          oid.GridControl[oipgpProperties].CheckboxForBoolean := True;
      end;
    finally
      reg.Free;
    end;

    if should_apps_use_dark_mode then
      oid.PropertyGrid.CheckboxForBoolean := False;

    mi_change_checkbox_setting := tmenuitem.Create(oid.MainPopupMenu);
    mi_change_checkbox_setting.Caption := rs_show_checkboxes_for_boolean;
    mi_change_checkbox_setting.Checked := oid.GridControl[oipgpProperties].CheckboxForBoolean;
    mi_change_checkbox_setting.OnClick := check_box_forboolean_click;
    mi_change_checkbox_setting.AutoCheck := True;

    oid.MainPopupMenu.Items.Add(mi_change_checkbox_setting);
    {$endif}

    component_tree_window_proc := oid.ComponentTree.WindowProc;

    oid.OnSelectPersistentsInOI := object_inspector_selection_change;

    dpmi := tmenuitem(oid.FindComponent('DeletePopupmenuItem'));
    if dpmi <> nil then
      dpmi.OnClick := oid_on_delete;
    oid.ComponentTree.OnKeyDown := oid_component_tree_key_down;

    oid.Selection.Add(f);

    setlength(x, 0);
    if not load_form_position(oid, x) then
    begin
      oid.left := 0;
      oid.top := 0;
      oid.Height := screen.WorkAreaHeight;
      oid.Show;

      oid.PropertyGrid.PreferredSplitterX := oid.canvas.TextWidth('XXXXXXXXXXXXXXXX');
      oid.EventGrid.PreferredSplitterX := oid.canvas.TextWidth('XXXXXXXXXXXXXXXX');

      oid.PropertyGrid.SplitterX := oid.propertygrid.preferredSplitterX;
      oid.EventGrid.SplitterX := oid.propertygrid.preferredSplitterX;
      oid.Width := oid.PropertyGrid.PreferredSplitterX * 2 + oid.PropertyGrid.Indent;

      oid.AutoSize := False;
    end
    else
    begin
      oid.Show;
      if length(x) > 0 then
      begin
        oid.PropertyGrid.PreferredSplitterX := x[0];
        oid.EventGrid.PreferredSplitterX := x[0];
        oid.PropertyGrid.SplitterX := x[0];
        oid.EventGrid.SplitterX := x[0];
      end;
    end;

    oid.DefaultItemHeight := max(oid.DefaultItemHeight, oid.Canvas.TextHeight('QFDZj') + 2);
    oid.OnDestroy := oid_destroy;

    if not loadedfromsave then
    begin
      LCLIntf.GetWindowRect(oid.handle, r);
      left := r.Right + 5;
      top := 0;
    end;
  end;

  oid.Selection.Clear;
  oid.Selection.Add(f);

  oid.Refresh;

  f.active := True;
  f.designsurface.PopupMenu := control_popup;
  f.Show;

  tce_form(GlobalDesignHook.LookupRoot).designsurface.Change;
  {$if lcl_fullversion < 2020000}
  oid.ComponentTree.RebuildComponentNodes;
  {$else}
  oid.ComponentTree.BuildComponentNodes(true);
{$endif}

  oid.RefreshPropertyValues;
  oid.RebuildPropertyLists;
  {$if lcl_fullversion < 2020000}
  oid.FillComponentList;
  {$else}
  oid.FillComponentList(true);
{$endif}
  oid.UpdateComponentValues;

end;

initialization
  {$i formdesignerunit.lrs}

  {$R designerimages.res}

end.
