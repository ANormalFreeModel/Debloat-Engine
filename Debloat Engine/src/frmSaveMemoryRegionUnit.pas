unit frmSaveMemoryRegionUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms, symbolhandler,
  Dialogs, StdCtrls, NewKernelHandler, CEFuncProc, ExtCtrls, LResources, Menus, betterControls;

type

  tfrm_save_memory_region = class(TForm)
    smr_image_list: TImageList;
    mi_clear_list: TMenuItem;
    Panel1: TPanel;
    Panel2: TPanel;
    Label1: TLabel;
    lb_regions: TListBox;
    PopupMenu1: TPopupMenu;
    SaveDialog1: TSaveDialog;
    dont_include: TCheckBox;
    Panel3: TPanel;
    Button1: TButton;
    Button2: TButton;
    Panel4: TPanel;
    Label2: TLabel;
    Label3: TLabel;
    edit_from: TEdit;
    edit_to: TEdit;
    Button3: TButton;
    procedure button2_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure dont_include_click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lb_regions_dbl_click(Sender: TObject);
    procedure mi_clear_list_click(Sender: TObject);
  private
    alreadywarned: boolean;
  public
  end;

var
  frm_save_memory_region: tfrm_save_memory_region;

implementation

uses ProcessHandlerUnit, Parsers, mainunit2;

resourcestring
  rs_please_add_at_least_one_address_region_to_the_list =
    'Please add at least one address region to the list';
  rs_not_all_the_memory_was_readable_in = 'Not all the memory was readable in';
  rs_no_start_address =
    'If you don''t include the header data you''ll have to specify the startaddress yourself when loading the file(That means '
    +
    strDebloatEngine + ' won''t fill in the ' + 'startaddress text field when loaded for you)';
  rs_is_not_a_valid_address = '%s is not a valid address';

type
  Tregion = class
  public
    from_address, to_address: ptrint;
    constructor Create(fa, ta: ptrint);
  end;

constructor TRegion.Create(fa, ta: ptrint);
begin
  from_address := fa;
  to_address := ta;
  inherited Create;
end;

procedure tfrm_save_memory_region.button2_click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_save_memory_region.Button1Click(Sender: TObject);
var
  f: TFilestream;
  from_address, to_address: qword;
  temp: ptrUint;
  size: dword;
  buf: array of pointer;

  i: integer;
  unreadable: array of integer;
  s: string;
begin
  if lb_regions.Items.Count = 0 then
  begin
    if (edit_from.Text <> '') and (edit_to.Text <> '') then
      button3.click
    else
      raise Exception.Create(rs_please_add_at_least_one_address_region_to_the_list);
  end;

  setlength(unreadable, 0);
  setlength(buf, lb_regions.items.Count);

  for i := 0 to lb_regions.items.Count - 1 do
  begin
    from_address := tregion(lb_regions.Items.Objects[i]).from_address;
    to_address := tregion(lb_regions.Items.Objects[i]).to_address;

    size := to_address - from_address + 1;
    getmem(buf[i], size);

    if (not readprocessmemory(processhandle, pointer(ptrUint(from_address)), buf[i], size, temp)) then
    begin
      if (temp <> size) then
      begin
        setlength(unreadable, length(unreadable) + 1);
        unreadable[length(unreadable) - 1] := i;
      end;
    end;
  end;

  if length(unreadable) > 0 then
  begin
    for i := 0 to length(buf) - 1 do
      freememandnil(buf[i]);

    s := rs_not_all_the_memory_was_readable_in;
    for i := 0 to length(unreadable) - 1 do
      s := s + ' ' + lb_regions.items[unreadable[i]];

    raise Exception.Create(s);
  end;

  if savedialog1.Execute then
  begin
    f := TFilestream.Create(savedialog1.FileName, fmCreate);
    try
      if not dont_include.Checked then
      begin
        f.WriteBuffer(PChar('DEBLOATENGINE')^, 11);
        temp := 3;
        f.WriteBuffer(temp, 4);
      end;

      for i := 0 to length(buf) - 1 do
      begin
        if not dont_include.Checked then
        begin
          from_address := tregion(lb_regions.Items.Objects[i]).from_address;
          to_address := tregion(lb_regions.Items.Objects[i]).to_address;
          size := to_address - from_address + 1;

          f.WriteBuffer(from_address, 8);
          f.WriteBuffer(size, 4);
        end;
        f.WriteBuffer(buf[i]^, size);
        freememandnil(buf[i]);
      end;

      modalresult := mrOk;
    finally
      f.Free;
    end;
  end;

end;

procedure tfrm_save_memory_region.dont_include_click(Sender: TObject);
begin
  if not alreadywarned then
    if dont_include.Checked then
    begin
      alreadywarned := True;
      messagedlg(rs_no_start_address, mtInformation, [mbOK], 0);
    end;
end;

procedure tfrm_save_memory_region.Button3Click(Sender: TObject);
var
  from_address, to_address: qword;
begin
  try
    from_address := str_to_q_word_ex('$' + edit_from.Text);
  except
    from_address := symhandler.get_address_from_name(edit_from.Text);
  end;

  try
    to_address := str_to_q_word_ex('$' + edit_to.Text);
  except
    to_address := symhandler.get_address_from_name(edit_to.Text);
  end;

  if from_address > to_address then
  begin
    from_address := from_address xor to_address;
    to_address := to_address xor from_address;
    from_address := from_address xor to_address;
  end;

  lb_regions.Items.AddObject(inttohex(from_address, 8) + '-' + inttohex(to_address, 8),
    tregion.Create(from_address, to_address));

  dont_include.Enabled := lb_regions.Items.Count <= 1;
  if lb_regions.Items.Count > 1 then dont_include.Checked := False;

end;

procedure tfrm_save_memory_region.FormShow(Sender: TObject);
begin
  edit_from.ClientWidth := canvas.textwidth('DDDDDDDDDDDD');
  edit_to.ClientWidth := edit_from.ClientWidth;

end;

procedure tfrm_save_memory_region.lb_regions_dbl_click(Sender: TObject);
var
  i: integer;
begin
  if lb_regions.ItemIndex <> -1 then
  begin
    tregion(lb_regions.Items.Objects[lb_regions.ItemIndex]).Free;
    i := 0;
    while i < lb_regions.Count do
    begin
      if lb_regions.Selected[i] then
        lb_regions.Items.Delete(i)
      else
        Inc(i);
    end;
  end;

  dont_include.Enabled := lb_regions.Items.Count <= 1;
end;

procedure tfrm_save_memory_region.mi_clear_list_click(Sender: TObject);
begin
  while lb_regions.Count > 0 do
  begin
    tregion(lb_regions.Items.Objects[0]).Free;
    lb_regions.Items.Delete(0);
  end;

end;

initialization
  {$i frmSaveMemoryRegionUnit.lrs}

end.
