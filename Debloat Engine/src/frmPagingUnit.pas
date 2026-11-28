unit frmPagingUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ComCtrls, ExtCtrls, Menus, newkernelhandler, cefuncproc, commonTypeDefs,
  betterControls, DBK32functions;

type
  t_page_data = record
    level: integer;
    Value: qword;
    va, pa: qword;
    flags: qword;
  end;
  p_page_data = ^t_page_data;

type

  tfrm_paging = class(TForm)
    Button1: TButton;
    cb8byteentries: TCheckBox;
    cb64bit: TCheckBox;
    edt_cr3: TEdit;
    find_dialog1: TFindDialog;
    p_image_list: TImageList;
    Label1: TLabel;
    frm_paging: TPanel;
    MenuItem1: TMenuItem;
    PopupMenu1: TPopupMenu;
    tvPage: TTreeView;
    procedure Button1Click(Sender: TObject);
    procedure cb64bit_change(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure tv_page_dbl_click(Sender: TObject);
    procedure tv_page_expanding(Sender: TObject; Node: TTreeNode;
      var AllowExpansion: boolean);
  private
    base: ptrUint;
    procedure cleanup;
    procedure fill_node_level3(node: TTreenode);
    procedure fill_node_level2(node: TTreenode);
    procedure fill_node_level1(node: TTreenode);
  public
  end;

var
  frm_paging: tfrm_paging;

implementation

uses MemoryBrowserFormUnit, ProcessHandlerUnit, Parsers;

resourcestring
  rs_not_found = 'Not found';
  rs_failure_reading_physical_memory = 'failure reading physical memory';

procedure tfrm_paging.cb64bit_change(Sender: TObject);
begin
  if cb64bit.Checked then
  begin
    cb8byteentries.Checked := True;
    cb8byteentries.Enabled := False;
  end
  else
    cb8byteentries.Enabled := True;
end;

procedure tfrm_paging.find_dialog1_find(Sender: TObject);
var
  n: ttreenode;
  i, s: integer;
  substring: string;
begin
  i := 0;
  if tvpage.items.Count = 0 then exit;

  tvpage.Items.BeginUpdate;
  try
    while i < tvpage.Items.Count do
    begin
      tvpage.items[i].Expand(True);
      Inc(i);

      if tvpage.items[i].Level > 5 then raise Exception.Create('wtf');
    end;
  finally
    tvpage.Items.EndUpdate;
  end;

  n := tvpage.Selected;

  if n = nil then
    n := tvpage.items[0];

  s := n.AbsoluteIndex;
  if frFindNext in find_dialog1.Options then
    Inc(s);

  substring := uppercase(find_dialog1.findtext);

  for i := s to tvpage.Items.Count - 1 do
    if pos(substring, tvpage.items[i].Text) > 0 then
    begin
      tvpage.items[i].selected := True;
      tvpage.items[i].MakeVisible;
      find_dialog1.Options := find_dialog1.Options + [frFindNext];
      exit;
    end;

  ShowMessage(rs_not_found);

end;

procedure tfrm_paging.FormCreate(Sender: TObject);
var
  cr3: QWORD;
  cr4: DWORD;
begin
  {$ifdef windows}
  if DBK32functions.getcr3(processhandle, cr3) then
    edt_cr3.text:=inttohex(cr3,8);

  {$ifdef cpu64}
  cb64bit.checked:=true;
  {$endif}

  cr4:=GetCR4;
  cb8byteentries.checked:=((cr4 shr 5) and 1)=1;

  {$endif}

end;

procedure tfrm_paging.cleanup;
var
  i: integer;
begin
  for i := 0 to tvpage.Items.Count - 1 do
  begin
    freemem(tvpage.items[i].Data);
    tvpage.items[i].Data := nil;
  end;

  tvpage.items.Clear;
end;

procedure tfrm_paging.FormDestroy(Sender: TObject);
begin
  cleanup;
end;

procedure tfrm_paging.MenuItem1Click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_paging.tv_page_dbl_click(Sender: TObject);
var
  pd: p_page_data;
begin
  if (tvpage.Selected <> nil) and (not tvpage.Selected.HasChildren) then
  begin
    pd := tvpage.Selected.Data;
    if pd <> nil then
    begin
      memory_browser.hexview.address := pd.va;
      if not memory_browser.Visible then
        memory_browser.Show;
    end;
  end;
end;

procedure tfrm_paging.fill_node_level1(node: TTreenode);
var
  pd: p_page_data;
  buf: pointer;
  q: puint64_array absolute buf;
  d: PDwordArray absolute buf;
  i: integer;
  a, b: qword;

  tn: ttreenode;
  x: ptrUint;
  virtualbase: qword;
  physicalbase: qword;
begin

  {$ifdef windows}

  if node=nil then
  begin
    virtualbase:=0;
    physicalbase:=base;
  end
  else
  begin
    pd:=node.data;
    virtualbase:=pd^.va;
    physicalbase:=pd^.pa;
  end;

  buf:=getmem(4096);
  try
    if ReadPhysicalMemory(0, pointer(ptrUint(physicalbase)), buf, 4096, x) then
    begin
      if cb8byteentries.checked then
      begin
        for i:=0 to 511 do
        begin
          if odd(q[i]) then
          begin
            a:=virtualbase+qword(i*qword($1000));
            b:=a+qword($fff);

            pd:=getmem(sizeof(t_page_data));
            pd^.va:=a;
            pd^.level:=1;
            pd^.value:=q[i];
            pd^.pa:=q[i] and qword(MAXPHYADDRMASKPB);
            pd^.flags:=q[i] and not (qword(MAXPHYADDRMASKPB));

            if node=nil then
              tn:=tvpage.Items.AddChild(nil,inttostr(i)+':'+inttohex(a,16)+'-'+inttohex(b,16)+'(PA='+inttohex(pd^.pa,16)+'  flags='+inttohex(pd^.flags,16)+')')
            else
              tn:=tvpage.Items.AddChild(node,inttostr(i)+':'+inttohex(a,16)+'-'+inttohex(b,16)+'(PA='+inttohex(pd^.pa,16)+'  flags='+inttohex(pd^.flags,16)+')');

            tn.Data:=pd;
            tn.HasChildren:=false;
          end;
        end;
      end
      else
      begin

        for i:=0 to 1023 do
        begin
          if odd(d[i]) then
          begin
            a:=pd^.va+dword(i*dword($1000));
            b:=a+dword($1fff);

            pd:=getmem(sizeof(t_page_data));
            pd^.va:=a;
            pd^.level:=1;
            pd^.value:=d[i];
            pd^.pa:=d[i] and dword(MAXPHYADDRMASKPB);
            pd^.flags:=d[i] and (not dword(MAXPHYADDRMASKPB));

            if node=nil then
              tn:=tvpage.Items.AddChild(nil,inttostr(i)+':'+inttohex(a,8)+'-'+inttohex(b,8)+'(PA='+inttohex(pd^.pa,16)+'  flags='+inttohex(pd^.flags,16)+')')
            else
              tn:=tvpage.Items.AddChild(node,inttostr(i)+':'+inttohex(a,8)+'-'+inttohex(b,8)+'(PA='+inttohex(pd^.pa,16)+'  flags='+inttohex(pd^.flags,16)+')');

            tn.HasChildren:=false;
            tn.data:=pd;
          end;
        end;
      end;
    end;

  finally
    freememandnil(buf);
  end;
  {$endif}
end;

procedure tfrm_paging.fill_node_level2(node: TTreenode);
var
  pd: p_page_data = nil;
  buf: pointer;
  q: puint64_array absolute buf;
  d: PDwordArray absolute buf;
  i: integer;
  a, b: qword;

  tn: ttreenode;
  x: ptrUint;
  bigpage: boolean;

  virtualbase: qword;
  physicalbase: qword;
begin

  {$ifdef windows}
  if node=nil then
  begin
    virtualbase:=0;
    physicalbase:=base;
  end
  else
  begin
    pd:=node.data;
    virtualbase:=pd^.va;
    physicalbase:=pd^.pa;
  end;

  buf:=getmem(4096);
  try
    if ReadPhysicalMemory(0, pointer(ptrUint(physicalbase)), buf, 4096, x) then
    begin
      if cb8byteentries.checked then
      begin
        for i:=0 to 511 do
        begin
          if odd(q[i]) then
          begin
            a:=virtualbase+qword(i*qword($200000));
            b:=a+qword($1fffff);

            pd:=getmem(sizeof(t_page_data));
            pd^.va:=a;

            bigpage:=((q[i] shr 7) and 1)=1;

            if bigpage then
            begin
              pd^.pa:=q[i] and qword(MAXPHYADDRMASKPBBIG);
              pd^.flags:=q[i] and (not qword(MAXPHYADDRMASKPBBIG));
            end
            else
            begin
              pd^.pa:=q[i] and qword(MAXPHYADDRMASKPB);
              pd^.flags:=q[i] and (not qword(MAXPHYADDRMASKPB));
            end;

            pd^.value:=q[i];
            pd^.level:=2;

            if node=nil then
              tn:=tvpage.Items.Add(nil,inttostr(i)+':'+inttohex(a,16)+'-'+inttohex(b,16)+'(PA='+inttohex(pd^.pa,16)+'  Flags='+inttohex(pd^.flags,16)+')')
            else
              tn:=tvpage.Items.AddChild(node,inttostr(i)+':'+inttohex(a,16)+'-'+inttohex(b,16)+'(PA='+inttohex(pd^.pa,16)+'  Flags='+inttohex(pd^.flags,16)+')');

            tn.data:=pd;

            tn.HasChildren:=not bigpage;
          end;
        end;

      end
      else
      begin

        for i:=0 to 1023 do
        begin
          if odd(d[i]) then
          begin
            a:=virtualbase+dword(i*qword($400000));
            b:=a+dword($3fffff);

            pd:=getmem(sizeof(t_page_data));
            pd^.va:=a;

            bigpage:=((d[i] shr 7) and 1)=1;

            if bigpage then
            begin
              pd^.pa:=d[i] and dword(MAXPHYADDRMASKPBBIG);
              pd^.flags:=d[i] and (not dword(MAXPHYADDRMASKPBBIG));
            end
            else
            begin
              pd^.pa:=d[i] and dword(MAXPHYADDRMASKPB);
              pd^.flags:=d[i] and (not dword(MAXPHYADDRMASKPB));
            end;

            pd^.value:=d[i];
            pd^.level:=2;

            if node=nil then
              tn:=tvpage.Items.Add(nil,inttostr(i)+':'+inttohex(a,8)+'-'+inttohex(b,8)+'(PA='+inttohex(pd^.pa,16)+'  Flags='+inttohex(pd^.flags,16)+')')
            else
              tn:=tvpage.Items.AddChild(node,inttostr(i)+':'+inttohex(a,8)+'-'+inttohex(b,8)+'(PA='+inttohex(pd^.pa,16)+'  Flags='+inttohex(pd^.flags,16)+')');

            tn.data:=pd;

            tn.HasChildren:=not bigpage;
          end;
        end;
      end;
    end;
  finally
    freememandnil(buf);
  end;
  {$endif}
end;

procedure tfrm_paging.fill_node_level3(node: TTreenode);
var
  buf: pointer;
  q: puint64_array absolute buf;
  max: integer;
  i: integer;
  a, b: qword;

  tn: ttreenode;
  x: ptrUint;

  virtualbase: qword;
  physicalbase: qword;
  pd: p_page_data = nil;
begin

  {$ifdef windows}
  if node=nil then
  begin
    virtualbase:=0;
    physicalbase:=base;
  end
  else
  begin
    pd:=node.data;
    virtualbase:=pd^.va;
    physicalbase:=pd^.pa;
  end;

  buf:=getmem(4096);
  try

  if ReadPhysicalMemory(0, pointer(ptrUint(physicalbase)), buf, 4096, x) then
  begin

    if cb64bit.checked then
      max:=511
    else
      max:=3;

    for i:=0 to max do
    begin
      if (odd(q[i])) then
      begin

        a:=virtualbase+qword(i*qword($40000000));
        b:=a+qword($3fffffff);

        getmem(pd,sizeof(t_page_data));
        FillByte(pd^,sizeof(t_page_data),0);
        pd^.va:=a;
        pd^.pa:=q[i] and qword(MAXPHYADDRMASKPB);
        pd^.flags:=q[i] and (not qword(MAXPHYADDRMASKPB));
        pd^.value:=q[i];
        pd^.level:=3;

        if node=nil then
          tn:=tvpage.Items.Add(nil,inttostr(i)+':'+inttohex(a,16)+'-'+inttohex(b,16)+'(PA='+inttohex(pd^.pa,16)+'  Flags='+inttohex(pd^.flags,16)+')')
        else
          tn:=tvpage.Items.AddChild(node,inttostr(i)+':'+inttohex(a,16)+'-'+inttohex(b,16)+'(PA='+inttohex(pd^.pa,16)+'  Flags='+inttohex(pd^.flags,16)+')');

        tn.data:=pd;
        tn.HasChildren:=true;
      end;
    end;

  end;

  finally
    freememandnil(buf);
  end;

  {$endif}

end;

procedure tfrm_paging.tv_page_expanding(Sender: TObject; Node: TTreeNode;
  var AllowExpansion: boolean);
var
  pd: p_page_data;
begin
  if node.Count = 0 then
  begin
    pd := node.Data;
    if pd = nil then exit;

    case pd.level of
      4: fill_node_level3(node);
      3: fill_node_level2(node);
      2: fill_node_level1(node);
    end;
  end;

  allowExpansion := True;
end;

procedure tfrm_paging.Button1Click(Sender: TObject);
var
  x: ptrUint;

  buf: pointer;

  q: puint64_array;
  i: integer;
  a, b: qword;

  tn: ttreenode;

  pd: p_page_data;
  cr4: ptruint;
begin
  {$ifdef windows}
  base:=str_to_q_word_ex('$'+edt_cr3.text);

  cleanup;

  buf:=getmem(4096);
  try
    if cb8byteentries.checked then
      base:=base and ulong_ptr((not ulong_ptr($1f)))
    else
      base:=base and ulong_ptr((not ulong_ptr($ff)));

    if ReadPhysicalMemory(0, pointer(base), buf, 4096, x) then
    begin
      if cb64bit.checked then
      begin
        q:=buf;
        for i:=0 to 511 do
          if (odd(q[i])) then
          begin
            a:=i*qword($8000000000);
            if a>=qword($0000800000000000) then
              a:=a or qword($ffff000000000000);

            b:=a+qword($7fffffffff);

            pd:=getmem(sizeof(t_page_data));
            pd^.level:=4;
            pd^.value:=q[i];
            pd^.va:=a;
            pd^.pa:=q[i] and qword(MAXPHYADDRMASKPB);
            pd^.flags:=q[i] and (not qword(MAXPHYADDRMASKPB));

            tn:=tvpage.Items.AddChild(nil,inttostr(i)+':'+inttohex(a,16)+'-'+inttohex(b,16)+'(PA='+inttohex(pd^.pa,16)+'  Flags='+inttohex(pd^.flags,16)+')');
            tn.Data:=pd;
            tn.HasChildren:=true;

          end;
      end
      else
        fill_node_level3(nil);
    end
    else
      raise exception.create(rs_failure_reading_physical_memory);
  finally
    freememandnil(buf);
  end;
  {$endif}
end;

initialization
  {$I frmPagingUnit.lrs}

end.
