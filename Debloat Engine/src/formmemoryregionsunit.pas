unit formmemoryregionsunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CEFuncProc, ComCtrls, Menus, OpenSave, NewKernelHandler,
  LResources, betterControls;

type
  tmoreinfo = record
    address: ptrUint;
    size: qword;
    isreadable: boolean;
  end;

  p_more_info = ^TMoreInfo;

type

  t_form_memory_regions = class(TForm)
    Button1: TButton;
    mr_image_list: TImageList;
    ListView1: TListView;
    PopupMenu1: TPopupMenu;
    Saveselectedregions1: TMenuItem;
    SaveDialog1: TSaveDialog;
    select_all_readable_memory1: TMenuItem;
    Setselectedregionstobewritable1: TMenuItem;
    N1: TMenuItem;
    StatusBar1: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure list_view1_column_click(Sender: TObject; Column: TListColumn);
    procedure list_view1_compare(Sender: TObject; Item1, Item2: TListItem;
      Data: integer; var Compare: integer);
    procedure list_view1_resize(Sender: TObject);
    procedure saveselectedregions1_click(Sender: TObject);
    procedure select_all_readable_memory1_click(Sender: TObject);
    procedure setselectedregionstobewritable1_click(Sender: TObject);
    procedure ListView1DblClick(Sender: TObject);
    procedure PopupMenu1Popup(Sender: TObject);
  private
  public
  end;

var
  form_memory_regions: t_form_memory_regions;

type
  t_get_mapped_file_name = function(hProcess: HANDLE; lpv: LPVOID; lpFilename: LPTSTR;
    nSize: DWORD): DWORD; stdcall;

var
  GetMappedFileName: t_get_mapped_file_name;

implementation

uses formsettingsunit, MemoryBrowserFormUnit, ProcessHandlerUnit;

resourcestring
  rs_read = 'Read';
  rs_read_write = 'Read+Write';
  rs_write_copy = 'Write Copy';
  rs_execute = 'Execute';
  rs_execute_read = 'Execute+Read';
  rs_execute_read_write = 'Execute+Read+Write';
  rs_execute_write_copy = 'Execute+Write Copy';
  rs_no_access = 'No Access';
  rs_guard = 'Guard';
  rs_no_cache = 'No Cache';
  rs_write_combine = 'Write Combine';
  rsCommit = 'Commit';
  rs_free = 'Free';
  rs_reserve = 'Reserve';
  rs_image = 'Image';
  rs_mapped = 'Mapped';
  rs_private = 'Private';
  rs_there_are_already_memoryfiles_with_this_name_do_you_want_to_d =
    'There are already memoryfiles with this name. Do you want to delete them? (choosing no will add the file(s) to empty '
    + 'slots)';
  rs_failed_to_delete = 'Failed to delete %s';
  rs_memory_regions_saving = 'Memory regions - Saving(%s/%s)';
  rs_there_is_no_free_slot = 'There is no free slot';
  rs_done = 'done';
  rs_memory_regions = 'Memory regions';
  rs_do_you_want_to_use_the_copyonwrite_bit = 'Do you want to use the COPY-ON-WRITE bit?';

procedure t_form_memory_regions.FormShow(Sender: TObject);
var
  address: PtrUInt;
  mbi: _MEMORY_BASIC_INFORMATION;
  temp: string;
  mappedfilename: string;
  i: integer;

  kernelmode: boolean = False;

  li: TListitem;
  mi: p_more_info;
begin
  {$ifdef windows}
  if dbk_loaded then
  begin
    kernelmode:=ssCtrl in GetKeyShiftState;
    if not kernelmode then
      statusbar1.Visible:=true;
  end;
  {$endif}
  listview1.BeginUpdate;
  try
    for i := 0 to listview1.items.Count - 1 do
      freemem(listview1.items[i].Data);

    listview1.Clear;

    address := 0;
    mbi.RegionSize := $1000;

    while (get_region_info(processhandle, pointer(address), mbi, sizeof(mbi), mappedfilename) <> 0) and
      ((address + mbi.RegionSize) > address) do
    begin
      getmem(mi, sizeof(tmoreinfo));
      mi^.address := ptrUint(mbi.BaseAddress);
      mi^.size := mbi.RegionSize;
      mi^.isreadable := (mbi.State = mem_commit) and ((mbi.Protect and page_guard) = 0) and
        ((mbi.protect and page_noaccess) = 0);

      li := ListView1.Items.Add;
      li.Data := mi;

      li.Caption := IntToHex(PtrUInt(mbi.BaseAddress), 8);

      temp := '';
      if (PAGE_READONLY and mbi.AllocationProtect) = PAGE_READONLY then temp := rs_read;
      if (PAGE_READWRITE and mbi.AllocationProtect) = PAGE_READWRITE then temp := rs_read_write;
      if (PAGE_WRITECOPY and mbi.AllocationProtect) = PAGE_WRITECOPY then temp := rs_write_copy;
      if (PAGE_EXECUTE and mbi.AllocationProtect) = PAGE_EXECUTE then temp := rs_execute;
      if (PAGE_EXECUTE_READ and mbi.AllocationProtect) = PAGE_EXECUTE_READ then
        temp := rs_execute_read;
      if (PAGE_EXECUTE_READWRITE and mbi.AllocationProtect) = PAGE_EXECUTE_READWRITE then
        temp := rs_execute_read_write;
      if (PAGE_EXECUTE_WRITECOPY and mbi.AllocationProtect) = PAGE_EXECUTE_WRITECOPY then
        temp := rs_execute_write_copy;
      if (PAGE_NOACCESS and mbi.AllocationProtect) = PAGE_NOACCESS then temp := rs_no_access;
      if (PAGE_GUARD and mbi.AllocationProtect) = PAGE_GUARD then temp := temp + '+' + rs_guard;
      if (PAGE_NOCACHE and mbi.AllocationProtect) = PAGE_NOCACHE then temp := temp + '+' + rs_no_cache;
      if (PAGE_WRITECOMBINE and mbi.AllocationProtect) = PAGE_WRITECOMBINE then
        temp := temp + '+' + rs_write_combine;
      li.SubItems.add(temp);

      case mbi.State of
        MEM_COMMIT: temp := rsCommit;
        MEM_FREE: temp := rs_free;
        MEM_RESERVE: temp := rs_reserve;
      end;
      listview1.Items[listview1.Items.Count - 1].SubItems.add(temp);

      temp := '';
      if (PAGE_READONLY and mbi.Protect) = PAGE_READONLY then temp := rs_read;
      if (PAGE_READWRITE and mbi.Protect) = PAGE_READWRITE then temp := rs_read_write;
      if (PAGE_WRITECOPY and mbi.Protect) = PAGE_WRITECOPY then temp := rs_write_copy;
      if (PAGE_EXECUTE and mbi.Protect) = PAGE_EXECUTE then temp := rs_execute;
      if (PAGE_EXECUTE_READ and mbi.Protect) = PAGE_EXECUTE_READ then temp := rs_execute_read;
      if (PAGE_EXECUTE_READWRITE and mbi.Protect) = PAGE_EXECUTE_READWRITE then
        temp := rs_execute_read_write;
      if (PAGE_EXECUTE_WRITECOPY and mbi.Protect) = PAGE_EXECUTE_WRITECOPY then
        temp := rs_execute_write_copy;
      if (PAGE_NOACCESS and mbi.Protect) = PAGE_NOACCESS then temp := rs_no_access;
      if (PAGE_GUARD and mbi.Protect) = PAGE_GUARD then temp := temp + '+' + rs_guard;
      if (PAGE_NOCACHE and mbi.Protect) = PAGE_NOCACHE then temp := temp + '+' + rs_no_cache;

      {$ifdef darwin}
      temp:=temp+' ('+inttostr(mbi.macprotect)+')';
      {$endif}
      li.SubItems.add(temp);

      {$ifdef darwin}
      temp:=inttostr(mbi.MaxProtect);
      li.SubItems.add(temp);
      {$endif}

      if mbi._Type = MEM_IMAGE then li.SubItems.add(rs_image)
      else
      if mbi._Type = MEM_MAPPED then li.SubItems.add(rs_mapped)
      else
      if mbi._Type = MEM_PRIVATE then li.SubItems.add(rs_private)
      else
        li.SubItems.add('-');

      li.SubItems.add(inttohex(mbi.regionsize, 1));

      li.SubItems.Add(mappedfilename);

      Inc(address, mbi.RegionSize);

      if not kernelmode then
      begin
        if processhandler.is64Bit then
        begin
          if (address >= QWORD($8000000000000000)) then exit;

        end
        else
        if (address >= $80000000) then exit;
      end;
    end;
  finally
    listview1.EndUpdate;
  end;
end;

procedure t_form_memory_regions.FormCreate(Sender: TObject);
var
  ci: TListColumn;
begin
  {$ifdef darwin}
  ci:=listview1.Columns.Add;
  ci.Index:=4;
  ci.Caption:='Max Protect';
  ci.Tag:=7;
  {$endif}
end;

procedure t_form_memory_regions.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure t_form_memory_regions.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure t_form_memory_regions.list_view1_column_click(Sender: TObject; Column: TListColumn);
begin

end;

procedure t_form_memory_regions.list_view1_compare(Sender: TObject;
  Item1, Item2: TListItem; Data: integer; var Compare: integer);
var
  c: integer;
  s1, s2: string;
  q: int64;
begin
  c := listview1.SortColumn;

  if c = 0 then
  begin
    if p_more_info(item1.Data)^.address = p_more_info(item2.Data)^.address then
    begin
      compare := 0;
      exit;
    end;

    if p_more_info(item1.Data)^.address > p_more_info(item2.Data)^.address then
      compare := 1
    else
      compare := -1;
  end
  else
  if c =
  {$ifdef darwin}
6
    {$else}
    5
  {$endif}
  then
  begin
    if p_more_info(item1.Data)^.size = p_more_info(item2.Data)^.size then
    begin
      compare := 0;
      exit;
    end;

    if p_more_info(item1.Data)^.size > p_more_info(item2.Data)^.size then
      compare := 1
    else
      compare := -1;
  end
  else
  begin
    s1 := item1.SubItems[c - 1];
    s2 := item2.SubItems[c - 1];
    compare := CompareStr(s1, s2);
  end;

  if listview1.SortDirection = sdDescending then
    compare := -compare;

end;

procedure t_form_memory_regions.list_view1_resize(Sender: TObject);
var
  i, j: integer;
begin
  j := 0;
  for i := 0 to listview1.Columns.Count - 2 do
    j := j + listview1.Column[i].Width;

  listview1.Column[listview1.Columns.Count - 1].Width := listview1.ClientWidth - j;
end;

procedure t_form_memory_regions.saveselectedregions1_click(Sender: TObject);
var
  f: TSearchRec;
  r: word;
  i, nr: integer;
  mi: p_more_info;
begin

  if savedialog1.Execute then
  begin
    try

      zeromemory(@f, sizeof(f));
      if findfirst(savedialog1.filename + '.m*', faAnyFile, f) = 0 then
      begin
        r := messagedlg(rs_there_are_already_memoryfiles_with_this_name_do_you_want_to_d,
          mtConfirmation, [mbYes, mbNo, mbCancel], 0);
        if r = mrCancel then exit;

        if r = mrYes then
        begin
          deletefile(extractfilepath(savedialog1.filename) + f.Name);
          while findnext(f) = 0 do if not deletefile(extractfilepath(savedialog1.filename) + f.Name) then
              raise Exception.Create(Format(rs_failed_to_delete, [f.Name]));
        end;
      end;

      nr := 0;
      for i := 0 to listview1.Items.Count - 1 do
      begin
        Caption := Format(rs_memory_regions_saving, [IntToStr(i), IntToStr(listview1.Items.Count - 1)]);
        repaint;

        if listview1.Items[i].Selected then
        begin

          while (nr < 10000) and (fileexists(savedialog1.FileName + '.m' + format('%.4d', [nr]))) do
            Inc(nr);

          if nr = 10000 then raise Exception.Create(rs_there_is_no_free_slot);

          mi := p_more_info(listview1.Items[i].Data);
          save_cem(savedialog1.FileName + '.m' + format('%.4d', [nr]), mi^.address, mi^.size);
        end;
      end
    finally
      ShowMessage(rs_done);
      Caption := rs_memory_regions;
    end;
  end;

end;

procedure t_form_memory_regions.select_all_readable_memory1_click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to listview1.Items.Count - 1 do
    listview1.Items[i].Selected := False;

  for i := 0 to listview1.Items.Count - 1 do
  begin
    if p_more_info(listview1.Items[i].Data)^.isreadable then
      listview1.Items[i].Selected := True;
  end;
end;

procedure t_form_memory_regions.setselectedregionstobewritable1_click(Sender: TObject);
var
  res: word;
  copyonwrite: boolean;
  i: integer;
begin
  {$ifdef windows}
  res:=MessageDlg(rs_do_you_want_to_use_the_copyonwrite_bit, mtConfirmation, [mbyes, mbno, mbcancel], 0);
  if res=mrcancel then exit;
  if res=mrNo then copyonwrite:=false else copyonwrite:=true;

  for i:=0 to listview1.Items.Count-1 do
    if listview1.Items[i].Selected then
    begin

      MakeWritable(p_more_info(listview1.Items[i].Data)^.address,p_more_info(listview1.Items[i].Data)^.size,copyonwrite);
    end;

  {$endif}
end;

procedure t_form_memory_regions.ListView1DblClick(Sender: TObject);
var
  li: TListItem;
  mi: p_more_info;
begin
  if (listview1.SelCount <> 0) and (listview1.ItemIndex <> -1) then
  begin
    li := listview1.Items[listview1.ItemIndex];
    if li <> nil then
    begin
      mi := p_more_info(li.Data);
      if mi <> nil then
        memory_browser.memoryaddress := mi^.address;
    end;
  end;

end;

procedure t_form_memory_regions.PopupMenu1Popup(Sender: TObject);
begin

  setselectedregionstobewritable1.Enabled :=
  {$ifdef windows}
dbk_loaded
    {$else}
    False
  {$endif}
  ;

end;

procedure load_ps_api;
var
  psapi: THandle;
  m: THandle;
  s: integer;
begin
  {$ifdef windows}
  psapi:=LoadLibrary('psapi.dll');

  GetMappedFileName:=GetProcAddress(psapi,'GetMappedFileNameA');
  {$endif}
end;

initialization
  {$i formmemoryregionsunit.lrs}
  {$ifdef windows}
  load_ps_api;
  {$endif}

end.
