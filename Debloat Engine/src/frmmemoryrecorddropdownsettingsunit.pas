unit FrmMemoryRecordDropdownSettingsUnit;

{$mode delphi}

interface

uses
  LCLType, Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, MemoryRecordUnit, CEFuncProc, SynEdit, Menus, betterControls, addresslist,
  synedittypes;

resourcestring
  rs_dd_dropdown_otions_for = 'Dropdown options for ';

type

  t_frm_memory_record_dropdown_settings = class(TForm)
    btnCancel: TButton;
    btnOk: TButton;
    cb_disallow_user_input: TCheckBox;
    cb_only_show_description: TCheckBox;
    cb_display_as_dropdown_item: TCheckBox;
    do_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Cut1: TMenuItem;
    Copy1: TMenuItem;
    Label3: TLabel;
    lblFormat: TLabel;
    Paste1: TMenuItem;
    Undo1: TMenuItem;
    Panel0: TPanel;
    Panel1: TPanel;
    Panel2: TPanel;
    PopupMenu1: TPopupMenu;
    procedure btnOkClick(Sender: TObject);
    procedure cb_disallow_user_input_change(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure syn_edit_dropdown_items_change(Sender: TObject);
    procedure syn_edit_dropdown_items_key_down(Sender: TObject; var Key: word;
      Shift: TShiftState);
    procedure undo1_click(Sender: TObject);
    procedure cut1_click(Sender: TObject);
    procedure copy1_click(Sender: TObject);
    procedure paste1_click(Sender: TObject);
  private
    addressList: TAddresslist;
    memrec: t_memory_record;
    syn_edit_dropdown_items: TSynEdit;
    linked_to_memrec: boolean;
    linked_memrec: string;

  public
    constructor Create(memrec: t_memory_record; addresslist: TAddresslist); overload;
  end;

implementation

{$R *.lfm}

uses MainUnit, SynPluginMultiCaret;

procedure t_frm_memory_record_dropdown_settings.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := cafree;
end;

procedure t_frm_memory_record_dropdown_settings.FormCreate(Sender: TObject);
begin
  if load_form_position(self) then
    autosize := False;
end;

procedure t_frm_memory_record_dropdown_settings.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure t_frm_memory_record_dropdown_settings.FormShow(Sender: TObject);
var
  wanted: integer;
begin
  if autosize then
  begin
    autosize := False;

    wanted := canvas.TextHeight('AjCgyi') * 8;
    if syn_edit_dropdown_items.Height < wanted then
      Height := Height + wanted - syn_edit_dropdown_items.Height;
  end;
  syn_edit_dropdown_items.SetFocus;
end;

procedure t_frm_memory_record_dropdown_settings.syn_edit_dropdown_items_change(Sender: TObject);
var
  s: string;
  options: boolean;
  mr: t_memory_record;
begin
  if (syn_edit_dropdown_items.Lines.Count = 1) then
  begin
    s := trim(syn_edit_dropdown_items.Lines[0]);
    if length(s) > 2 then
    begin
      if (s[1] = '(') and (s[length(s)] = ')') then
      begin
        s := copy(s, 2, length(s) - 2);
        mr := MainForm.addresslist.get_record_with_description(s);
        if mr <> nil then
        begin
          cb_disallow_user_input.Enabled := False;
          cb_only_show_description.Enabled := False;
          cb_display_as_dropdown_item.Enabled := False;

          cb_disallow_user_input.Checked := mr.drop_down_read_only;
          cb_only_show_description.Checked := mr.drop_down_description_only;
          cb_display_as_dropdown_item.Checked := mr.display_as_drop_down_list_item;

          linked_to_memrec := True;
          linked_memrec := s;
          exit;
        end;
      end;
    end;
  end;

  linked_to_memrec := False;
  if not cb_disallow_user_input.Enabled then cb_disallow_user_input.Enabled := True;
  if not cb_only_show_description.Enabled then cb_only_show_description.Enabled := True;
  if not cb_display_as_dropdown_item.Enabled then cb_display_as_dropdown_item.Enabled := True;
end;

procedure t_frm_memory_record_dropdown_settings.syn_edit_dropdown_items_key_down(Sender: TObject;
  var Key: word; Shift: TShiftState);
begin
  if key = vk_escape then
    modalresult := mrCancel;
end;

procedure t_frm_memory_record_dropdown_settings.btnOkClick(Sender: TObject);
var
  i: integer;
  m: t_memory_record;
begin
  if linked_to_memrec then
  begin
    memrec.drop_down_linked := True;
    memrec.drop_down_linked_memrec := linked_memrec;
  end
  else
  begin
    memrec.drop_down_linked := False;

    memrec.drop_down_list.Clear;
    for i := 0 to syn_edit_dropdown_items.Lines.Count - 1 do
      if pos(':', syn_edit_dropdown_items.Lines[i]) > 0 then
        memrec.drop_down_list.add(syn_edit_dropdown_items.Lines[i]);

    memrec.drop_down_read_only := cb_disallow_user_input.Checked;
    memrec.drop_down_description_only := cb_only_show_description.Checked;
    memrec.display_as_drop_down_list_item := cb_display_as_dropdown_item.Checked;
  end;

  if addresslist <> nil then
  begin
    for i := 0 to addresslist.Count - 1 do
    begin
      m := addresslist[i];
      if (m.isSelected) and (m <> memrec) then
      begin
        m.drop_down_linked := True;

        if linked_to_memrec then
          m.drop_down_linked_memrec := linked_memrec
        else
          m.drop_down_linked_memrec := memrec.Description;

        m.drop_down_read_only := memrec.drop_down_read_only;
        m.drop_down_description_only := memrec.drop_down_description_only;
        m.display_as_drop_down_list_item := memrec.display_as_drop_down_list_item;

      end;
    end;
  end;

  modalresult := mrOk;
end;

procedure t_frm_memory_record_dropdown_settings.cb_disallow_user_input_change(Sender: TObject);
begin
  label3.Visible := cb_disallow_user_input.Checked and cb_only_show_description.Checked and
    cb_display_as_dropdown_item.Checked;

end;

constructor t_frm_memory_record_dropdown_settings.Create(memrec: t_memory_record;
  addresslist: TAddresslist);
var
  multicaret: TSynPluginMultiCaret;
  fs: integer;
begin
  inherited Create(Application);

  fs := font.size;
  self.memrec := memrec;
  self.addressList := addresslist;
  ;

  syn_edit_dropdown_items := TSynEdit.Create(Self);
  with syn_edit_dropdown_items do begin
    Name := 'synEditDropdownItems';
    Text := '';
    Parent := Panel0;
    Align := alClient;
    WantTabs := False;
    Options := [eoKeepCaretX, eoTrimTrailingSpaces];
    OnKeyDown := syn_edit_dropdown_items_key_down;
    OnChange := syn_edit_dropdown_items_change;
    PopupMenu := PopupMenu1;
    Gutter.LineNumberPart.Visible := True;
    Gutter.ChangesPart.Visible := True;
    Gutter.CodeFoldPart.Visible := False;
    Gutter.MarksPart.Visible := False;
    Gutter.SeparatorPart.Visible := False;

    Color := colorset.TextBackground;
    Font.color := colorset.FontColor;
    Gutter.Color := clBtnFace;
    Gutter.LineNumberPart.MarkupInfo.Background := clBtnFace;
    Gutter.SeparatorPart.MarkupInfo.Background := clBtnFace;

    font.size := 13;
  end;

  multicaret := TSynPluginMultiCaret.Create(syn_edit_dropdown_items);
  multicaret.EnableWithColumnSelection := True;
  multicaret.DefaultMode := mcmMoveAllCarets;
  multicaret.DefaultColumnSelectMode := mcmCancelOnCaretMove;

  if memrec.drop_down_list <> nil then
    syn_edit_dropdown_items.Lines.AddStrings(memrec.drop_down_list);

  cb_disallow_user_input.Checked := memrec.drop_down_read_only;
  cb_only_show_description.Checked := memrec.drop_down_description_only;
  cb_display_as_dropdown_item.Checked := memrec.display_as_drop_down_list_item;

  Caption := rs_dd_dropdown_otions_for + memrec.description;

  if memrec.drop_down_linked then
  begin
    syn_edit_dropdown_items.Text := '(' + memrec.drop_down_linked_memrec + ')';
    syn_edit_dropdown_items_change(syn_edit_dropdown_items);
  end;

end;

procedure t_frm_memory_record_dropdown_settings.undo1_click(Sender: TObject);
begin
  syn_edit_dropdown_items.Undo;
end;

procedure t_frm_memory_record_dropdown_settings.cut1_click(Sender: TObject);
begin
  syn_edit_dropdown_items.CutToClipboard;
end;

procedure t_frm_memory_record_dropdown_settings.copy1_click(Sender: TObject);
begin
  syn_edit_dropdown_items.CopyToClipboard;
end;

procedure t_frm_memory_record_dropdown_settings.paste1_click(Sender: TObject);
begin
  syn_edit_dropdown_items.PasteFromClipboard;
end;

end.
