unit ceguicomponents;

{$warn 3057 off}

{$mode delphi}

interface

uses
  zstream, Classes, SysUtils, Controls, Forms, ComCtrls, StdCtrls, ExtCtrls, Buttons, lcltype,
  Dialogs, JvDesignSurface, DOM, typinfo, LResources, JvDesignImp, JvDesignUtils,
  Graphics, Math, xmlread, xmlwrite, WSStdCtrls, custombase85, PropEdits,
  ComponentEditors, CEListviewItemEditor, TreeViewPropEdit, Menus, MenuIntf, LCLProc,
  Calendar, CECustomButton, laz.VirtualTrees, synedit, betterControls;

type
  tce_page_control = class(TPageControl);

type
  tce_treeview = class(TTreeview)
  public
    {$ifdef cpu32}
    destructor destroy; override;
{$endif}
  end;

type
  tce_splitter = class(TSplitter);

type
  tce_timer = class(Ttimer);

type
  tce_save_dialog = class(TSaveDialog);

type
  tce_open_dialog = class(TOpendialog);

type
  tce_list_view = class(TListView);

type
  tce_progress_bar = class(TProgressBar);

type
  tce_track_bar = class(TTrackBar);

type
  tce_list_box = class(TListBox);

type
  tce_combo_box = class(TComboBox);

type
  tce_group_box = class(TGroupBox);

type
  tce_radio_group = class(TRadioGroup);

type
  tce_check_box = class(TCheckBox);

type
  tce_toggle_box = class(TToggleBox);

type
  tce_edit = class(TEdit)
  private
    f_text_hint_font_color: TColor;
    f_text_hint_font_style: TFontStyle;
  public
    property AutoSelected;
  published

    property SelStart;
    property SelLength;
    property SelText;

    property TextHint;
    property text_hint_font_color: Tcolor read f_text_hint_font_color write f_text_hint_font_color;
    property text_hint_font_style: TFontStyle read f_text_hint_font_style
      write f_text_hint_font_style;
  end;

type
  tce_form = class(TForm)
  private
    saving: boolean;
    fVisible: boolean;
    saved_design: TMemorystream;
    f_do_not_save_in_table: boolean;

    procedure on_write_method(Writer: TWriter; Instance: TPersistent;
      PropInfo: PPropInfo; const MethodValue, DefMethodValue: TMethod; var Handled: boolean);
    procedure write_component_as_binary_to_stream_with_methods(Astream: TStream);
    procedure setActive(state: boolean);
    function getActive: boolean;

    procedure set_method_property(Reader: TReader; Instance: TPersistent;
      PropInfo: PPropInfo; const TheMethodName: string; var Handled: boolean);
  protected
    procedure paint; override;
  public
    designsurface: t_jv_design_surface;
    procedure resync_with_lua(Base: TComponent); overload;
    procedure resync_with_lua; overload;
    procedure SaveToStream(s: tstream);
    procedure SaveToFile(filename: string);
    procedure save_to_file_lfm(filename: string);
    procedure LoadFromStream(s: TStream);
    procedure LoadFromFile(filename: string);
    procedure load_from_file_lfm(filename: string);
    procedure SaveToXML(Node: TDOMNode; dontdeactivate: boolean = False);
    procedure LoadFromXML(Node: TDOMNode);
    procedure restore_to_design_state;
    procedure save_current_stateas_design;
    function getVisible: boolean;
    procedure setVisible(state: boolean);
    destructor Destroy; override;

    property active: boolean read getActive write setActive;
  published
    property Align;
    property AllowDropFiles;
    property AlphaBlend default False;
    property AlphaBlendValue default 255;
    property Anchors;
    property AutoScroll;
    property AutoSize;
    property BiDiMode;
    property BorderIcons;
    property BorderStyle;
    property BorderWidth;
    property Caption;
    property ChildSizing;
    property ClientHeight;
    property ClientWidth;
    property Color;
    property Constraints;
    property DefaultMonitor;
    property DockSite;
    property DragKind;
    property DragMode;
    property Font;
    property FormStyle;
    property Icon;
    property KeyPreview;
    property Menu;
    property OnActivate;
    property OnChangeBounds;
    property OnClick;
    property OnClose;
    property OnCloseQuery;
    property OnContextPopup;
    property OnCreate;
    property OnDblClick;
    property OnDeactivate;
    property OnDestroy;
    property OnDropFiles;
    property OnHide;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseWheelDown;
    property OnMouseWheelUp;
    property OnPaint;
    property OnResize;
    property OnShow;
    property OnWindowStateChange;
    property ParentBiDiMode;
    property ParentFont;
    property PixelsPerInch;
    property PopupMenu;
    property PopupMode;
    property Position;
    property ShowInTaskBar;
    property Visible read getVisible write setVisible;
    property WindowState;

    property do_not_save_in_table: boolean read f_do_not_save_in_table
      write f_do_not_save_in_table default False;
  end;

type
  tce_memo = class(TMemo)
  published
    property SelStart;
    property SelLength;
    property SelText;
  end;

type
  tce_image = class(TImage);

type
  tce_panel = class(TPanel);

type
  tce_label = class(TLabel);

type
  tce_button = class(TButton);

implementation

uses luahandler, luacaller, formdesignerunit, CheckLst, colorbox, SynCompletion;

resourcestring
  rs_invalid_form_data = 'Invalid formdata';

{$ifdef cpu32}
destructor tce_treeview.destroy;
var i: integer;
begin
  for i:=0 to items.count-1 do
  begin
    if items[i].data<>nil then
      freemem(items[i].data);
  end;

  inherited destroy;
end;
{$endif}

procedure modified_check(AComponent: TComponent);
var
  f: tce_form;
begin
  if AComponent is TControl then
  begin
    f := tce_form(GetParentForm(TControl(AComponent)));
    if (f is tce_form) and (f.active) then
      f.designsurface.Change;

  end;

end;

procedure tce_form.setActive(state: boolean);
var
  oldstate: boolean;
begin
  if form_designer = nil then exit;

  if state then
  begin

    if not active then
      restore_to_design_state;

    OwnerFormDesignerModifiedProc := modified_check;

    if designsurface = nil then
    begin
      designsurface := t_jv_design_surface.Create(nil);

      designsurface.Container := self;
      designsurface.controller_class := t_jv_design_controller;
      ;

      designsurface.messenger_class := t_jv_design_win_control_hook_messenger;
      designsurface.selector_class := t_jv_design_selector;

      designsurface.on_get_add_class := form_designer.designer_get_add_class;
      designsurface.OnSelectionChange := form_designer.designer_selection_change;
      designsurface.OnChange := form_designer.surface_on_change;

      designsurface.Name := 'Surface';

    end;

    designsurface.Active := True;
  end
  else
  begin

    if designsurface <> nil then
    begin
      if designsurface.active then
        save_current_stateas_design;

      designsurface.active := False;
    end;
  end;

end;

function tce_form.getActive: boolean;
begin
  Result := False;
  if designsurface <> nil then
    Result := designsurface.active;
end;

procedure tce_form.on_write_method(Writer: TWriter; Instance: TPersistent;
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

procedure tce_form.write_component_as_binary_to_stream_with_methods(AStream: TStream);
var
  Writer: TWriter;
  DestroyDriver: boolean;
  g: tguid;
  s: string;
  i: integer;
begin
  if Name = '' then
  begin
    CreateGUID(g);

    s := GUIDToString(g);
    for i := 1 to length(s) do
      if s[i] in ['{', '}', '-'] then
        s[i] := '_';

    Name := 'NoName_' + s;
  end;

  DestroyDriver := False;
  Writer := nil;
  try
    Writer := CreateLRSWriter(AStream, DestroyDriver);
    Writer.OnWriteMethodProperty := on_write_method;
    Writer.WriteDescendent(self, nil);
  finally
    if DestroyDriver then
      Writer.Driver.Free;
    Writer.Free;
  end;
end;

procedure tce_form.set_method_property(Reader: TReader; Instance: TPersistent;
  PropInfo: PPropInfo; const TheMethodName: string; var Handled: boolean);
var
  t: t_lua_caller;
  m: TMethod;
begin
  t := t_lua_caller.Create;
  t.luaroutine := TheMethodName;
  t.owner := Instance;

  m := luacaller_get_function_header_and_method_for_type(propinfo.PropType, t, '', nil);
  SetMethodProp(instance, propinfo, m);

  handled := True;
end;

procedure tce_form.restore_to_design_state;
var
  wasactive: boolean;
  reader: TReader;
  DestroyDriver: boolean;

  i: integer;
begin
  wasactive := active;
  active := False;

  if designsurface <> nil then
    FreeAndNil(designsurface);

  if saved_design <> nil then
  begin
    Name := '';
    while ComponentCount > 0 do
      Components[0].Free;

    while ControlCount > 0 do
      Controls[0].Free;

    saved_design.position := 0;

    DestroyDriver := False;
    reader := CreateLRSReader(saved_design, DestroyDriver);

    reader.OnSetMethodProperty := set_method_property;

    reader.ReadRootComponent(self);

    if DestroyDriver then
      reader.Driver.Free;

  end;

  active := wasactive;
  resync_with_lua;
end;

procedure tce_form.save_current_stateas_design;
begin
  if saved_design = nil then
    saved_design := Tmemorystream.Create;

  saved_design.size := 0;
  saving := True;
  try
    write_component_as_binary_to_stream_with_methods(saved_design);
  finally
    saving := False;
  end;

  saved_design.position := 0;

  resync_with_lua;
end;

procedure tce_form.SaveToXML(Node: TDOMNode; dontdeactivate: boolean = False);
var
  doc: TXMLDocument;
  outputastext: pchar;
  g: TGuid;
  wasactive: boolean;

  m: TMemorystream;
  c: Tcompressionstream;

  size: dword;

  a: TDOMAttr;
  formnode: TDOMNode;
begin
  wasactive := active;

  if dontdeactivate then
  begin
    save_current_stateas_design;
  end
  else
  begin
    if active then active := False;
  end;

  if saved_design = nil then
    save_current_stateas_design;

  if saved_design = nil then
    exit;

  outputastext := nil;
  try

    m := tmemorystream.Create;
    c := Tcompressionstream.Create(clmax, m, True);
    size := saved_design.size;
    c.Write(size, sizeof(size));
    c.Write(saved_design.Memory^, size);
    c.Free;

    doc := TXMLDocument(node.OwnerDocument);

    getmem(outputastext, (m.size div 4) * 5 + 5);
    bin_to_base85(PChar(m.Memory), outputastext, m.Size);

    m.Free;

    formnode := Node.AppendChild(doc.CreateElement(Name));
    formnode.TextContent := outputastext;

    a := doc.CreateAttribute('Encoding');
    a.TextContent := 'Ascii85';
    formnode.Attributes.SetNamedItem(a);

    a := doc.CreateAttribute('Class');
    a.TextContent := ClassName;
    formnode.Attributes.SetNamedItem(a);

  finally
    if outputastext <> nil then
      FreeMemAndNil(outputastext);
  end;

end;

procedure tce_form.LoadFromXML(Node: TDOMNode);
var
  s: string;
  b: pchar;
  m: TMemorystream;
  dc: Tdecompressionstream;
  size: integer;
  Read: integer;

  realsize: dword;
  wasActive: boolean;

  useascii85: boolean;
  a: TDOMNode;
begin
  wasActive := active;
  active := False;

  if saved_design = nil then
    saved_design := TMemorystream.Create;

  saved_design.Clear;

  s := node.TextContent;

  useascii85 := False;

  if node.HasAttributes then
  begin
    a := node.Attributes.GetNamedItem('Encoding');
    useascii85 := (a <> nil) and (a.TextContent = 'Ascii85');
  end;

  b := nil;
  try
    if useascii85 then
    begin
      size := (length(s) div 5) * 4 + (length(s) mod 5);
      getmem(b, size);
      size := base85_to_bin(PChar(s), b);
    end
    else
    begin
      size := length(s) div 2;
      getmem(b, size);
      HexToBin(PChar(s), b, size);
    end;

    m := tmemorystream.Create;
    m.WriteBuffer(b^, size);
    m.position := 0;
    dc := Tdecompressionstream.Create(m, True);

    dc.Read(realsize, sizeof(realsize));

    FreeMemAndNil(b);
    getmem(b, realsize);

    Read := dc.Read(b^, realsize);
    saved_design.WriteBuffer(b^, Read);
  finally
    if b <> nil then
      FreeMemAndNil(b);
  end;

  restore_to_design_state;

  active := wasActive;
end;

procedure tce_form.SaveToStream(s: tstream);
var
  xmldoc: TXMLDocument;
  formnode: TDOMNode;
begin
  xmldoc := TXMLDocument.Create;

  formnode := xmldoc.appendchild(xmldoc.createElement('FormData'));

  save_current_stateas_design;
  SaveToXML(formnode, True);

  WriteXML(xmldoc, s);
end;

procedure tce_form.SaveToFile(filename: string);
var
  fs: TFilestream;
begin
  fs := TFileStream.Create(filename, fmCreate);
  try
    SaveToStream(fs);
  finally
    fs.Free;
  end;
end;

procedure tce_form.save_to_file_lfm(filename: string);
var
  ms: Tmemorystream;
begin
  save_current_stateas_design;
  ms := TMemoryStream.Create;
  LRSObjectBinaryToText(saved_design, ms);
  ms.SaveToFile(filename);
  ms.Destroy;
end;

procedure tce_form.LoadFromStream(s: TStream);
var
  formnode: TDOMNode;
  xmldoc: TXMLDocument;
begin
  xmldoc := nil;
  ReadXMLFile(xmldoc, s);

  if xmldoc <> nil then
  begin
    formnode := xmldoc.FindNode('FormData');

    if formnode.ChildNodes.Count > 0 then
    begin
      LoadFromXML(formnode.ChildNodes.item[0]);
      resync_with_lua;
    end
    else
      raise Exception.Create(rs_invalid_form_data);
  end;

  if should_apps_use_dark_mode() then
    if color = clDefault then
    begin
      color := clWindow;
      font.color := clWindowtext;
    end;
end;

procedure tce_form.LoadFromFile(filename: string);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(filename, fmOpenRead);
  try
    LoadFromStream(fs);
  finally
    fs.Free;
  end;
end;

procedure tce_form.load_from_file_lfm(filename: string);
var
  ms: Tmemorystream;
  wasActive: boolean;
begin
  wasActive := active;
  active := False;

  ms := TMemoryStream.Create;
  ms.LoadFromFile(filename);
  saved_design.Size := 0;
  LRSObjectTextToBinary(ms, saved_design);
  ms.Destroy;

  active := wasActive;

  if should_apps_use_dark_mode() then
    if color = clDefault then
    begin
      color := clWindow;
      font.color := clWindowtext;
    end;
end;

procedure tce_form.paint;
begin
  inherited paint;

  if active then
  begin
    if color <> clDefault then
      design_paint_grid(Canvas, ClientRect, ColorToRGB(color),
        InvertColor(ColorToRGB(color)), scalex(8, 96))
    else
      design_paint_grid(Canvas, ClientRect, clBtnFace, clWindowtext, scalex(8, 96));
  end;
end;

procedure tce_form.resync_with_lua(base: TComponent);
var
  i: integer;
begin
  for i := 0 to base.ComponentCount - 1 do
    resync_with_lua(base.Components[i]);

  if base = self then
    lua_register_object(base.Name, base)
  else
    lua_register_object(Name + '_' + base.Name, base);

end;

procedure tce_form.resync_with_lua;
begin
  resync_with_lua(self);
end;

function tce_form.getVisible: boolean;
begin
  if active or saving then
    Result := fVisible
  else
    Result := inherited Visible;

end;

procedure tce_form.setVisible(state: boolean);
begin
  fVisible := state;
  if not active then
  begin
    inherited Visible := state;
  end;
end;

destructor tce_form.Destroy;
var
  i: integer;
begin
  self.Menu := nil;

  if designsurface <> nil then
  begin
    designsurface.active := False;
    FreeAndNil(designsurface);
  end;

  self.BeginFormUpdate;
  i := 0;
  while i < ComponentCount do
    Components[i].Free;

  i := 0;
  while i < ControlCount do
    Controls[i].Free;

  self.EndFormUpdate;

  inherited Destroy;
end;

initialization
  RegisterClass(tce_button);
  RegisterClass(tce_label);
  RegisterClass(tce_panel);
  RegisterClass(tce_image);
  RegisterClass(tce_memo);
  RegisterClass(tce_edit);
  {$ifdef windows}
  RegisterClass(tce_toggle_box);
{$endif}

  RegisterClass(tce_combo_box);
  RegisterClass(tce_list_box);

  RegisterClass(tce_check_box);
  RegisterClass(tce_group_box);
  RegisterClass(tce_radio_group);
  RegisterClass(tce_timer);
  RegisterClass(tce_save_dialog);
  RegisterClass(tce_open_dialog);
  RegisterClass(tce_progress_bar);
  RegisterClass(tce_track_bar);
  RegisterClass(tce_list_view);
  RegisterClass(tce_splitter);
  RegisterClass(TPaintBox);
  RegisterClass(tce_treeview);

  RegisterClass(tce_page_control);
  RegisterClass(TTabSheet);
  RegisterClass(TMainMenu);
  RegisterClass(TPopupMenu);
  RegisterClass(TMenuItem);
  RegisterClass(TCalendar);
  RegisterClass(TFindDialog);
  RegisterClass(TSelectDirectoryDialog);
  RegisterClass(TScrollBox);

  RegisterClass(TRadioButton);

  RegisterClass(tce_form);

  RegisterClass(TButton);
  RegisterClass(TLabel);
  RegisterClass(TPanel);
  RegisterClass(TImage);
  RegisterClass(TMemo);
  RegisterClass(TEdit);
  RegisterClass(TToggleBox);

  RegisterClass(TComboBox);
  RegisterClass(TListBox);

  RegisterClass(TCheckBox);
  RegisterClass(TGroupBox);
  RegisterClass(TRadioGroup);
  RegisterClass(TTimer);
  RegisterClass(TSaveDialog);
  RegisterClass(TOpenDialog);
  RegisterClass(TProgressBar);
  RegisterClass(TTrackbar);
  RegisterClass(TListView);
  RegisterClass(TSplitter);
  RegisterClass(TTreeview);

  RegisterClass(TPageControl);
  RegisterClass(TTrayIcon);
  registerclass(TStatusBar);
  registerclass(TCheckListBox);
  registerclass(TColorDialog);
  registerclass(TColorBox);

  registerclass(TFontDialog);
  registerclass(TBitBtn);
  registerclass(TSpeedButton);
  registerclass(TStaticText);
  registerclass(TShape);
  registerclass(TBevel);
  registerclass(TNotebook);
  registerclass(TLabeledEdit);
  registerclass(TControlBar);
  registerclass(TFlowPanel);
  registerclass(TApplicationProperties);
  registerclass(TColorListBox);
  registerclass(TLazVirtualStringTree);
  registerclass(TSynEdit);
  registerclass(TSynCompletion);
  registerclass(TSynAutoComplete);

  RegisterPropertyEditor(ClassTypeInfo(TListItems), tce_list_view, 'Items',
    tce_list_view_items_property_editor);

  RegisterPropertyEditor(TypeInfo(TStartDragEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TStartDockEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TUnDockEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TDockDropEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TDockOverEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TDragDropEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TDragOverEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TEndDragEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVExpandedEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVAdvancedCustomDrawEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVAdvancedCustomDrawItemEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVChangedEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVChangingEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVCompareEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVCreateNodeClassEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVCustomCreateNodeEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVEditedEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVEditingEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTVEditingEndEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TControlShowHintEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TUTF8KeyPressEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTabChangingEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TTabGetImageEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TGetSiteInfoEvent), nil, '', THiddenPropertyEditor);
  RegisterPropertyEditor(TypeInfo(TGetDockCaptionEvent), nil, '', THiddenPropertyEditor);

end.
