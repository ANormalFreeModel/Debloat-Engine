unit frmDissectwindowUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls, StdCtrls, CEFuncProc, ExtCtrls, LResources, Menus, betterControls;

type
  tce_timerhookdata = record
    processed: boolean;
    returnhandle: thandle;
    window: thandle;
    timerid: dword;
    timerproc: dword;
    targetprocess: dword;
  end;

type

  tfrmdissect_window = class(TForm)
    TreeView1: TTreeView;
    Button1: TButton;
    Panel1: TPanel;
    Button2: TButton;
    Button3: TButton;
    Button5: TButton;
    Button4: TButton;
    Button6: TButton;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button6Click(Sender: TObject);
  private
    timerhook: thandle;
    cehookdll: thandle;

  public
    ce_timer_hook: pointer;
    CETIMERHOOKDATA: ^tce_timerhookdata;
  end;

var
  frmdissect_window: tfrmdissect_window;

implementation

uses frmCapturedTimersUnit, ProcessHandlerUnit, Parsers, LazUTF8;

resourcestring
  rs_invis = 'Invis';
  rs_removed = 'Removed';
  rs_dissect_windows = 'Dissect Windows';
  rs_give_the_new_text_for_this_window = 'Give the new text for this window';

procedure tfrmdissect_window.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
  frmdissect_window := nil;
end;

procedure tfrmdissect_window.FormCreate(Sender: TObject);
var
  title: pwidechar;
  ClassName: pwidechar;
  winhandle, h: thandle;
  winprocess: dword;
  i, err: integer;
begin

  {$ifdef windows}
  winhandle:=getwindow(getforegroundwindow,GW_HWNDFIRST);

  getmem(title,202);
  getmem(classname,202);

  while winhandle<>0 do
  begin
    GetWindowThreadProcessId(winhandle,addr(winprocess));
    title[0]:=#0;
    classname[0]:=#0;
    getwindowtextW(winhandle,title,100);
    GetClassNameW(winhandle,classname,100);
    classname[100]:=#0;
    title[100]:=#0;

    if winprocess=processid then
      if iswindowvisible(winhandle) then
        treeview1.Items.Add(nil,IntToHex(winhandle,8)+'-'+title+' - ('+classname+')')
      else
        treeview1.Items.Add(nil, IntToHex(winhandle, 8)+'-'+title+' - ('+classname+') ('+rs_invis+')');

    winhandle:=getwindow(winhandle,GW_HWNDNEXT);
  end;

  i:=0;
  while i<treeview1.Items.Count-1 do
  begin
    err:=pos('-',treeview1.items[i].Text);

    try
      h:=str_to_q_word_ex('$'+copy(treeview1.items[i].Text, 1, err-1));

      winhandle:=getwindow(h,GW_CHILD);

      while winhandle<>0 do
      begin
        GetWindowThreadProcessId(winhandle,addr(winprocess));
        title[0]:=#0;
        classname[0]:=#0;
        getwindowtextW(winhandle,title,100);
        GetClassNameW(winhandle,classname,100);
        classname[100]:=#0;
        title[100]:=#0;

        if iswindowvisible(winhandle) then
          treeview1.Items.Addchild(treeview1.items[i],IntToHex(winhandle,8)+'-'+title+' - ('+classname+')')
        else
          treeview1.Items.Add(nil, IntToHex(winhandle, 8)+'-'+title+' - ('+classname+') ('+rs_invis+')');

        winhandle:=getwindow(winhandle,GW_HWNDNEXT);
      end;

    except
      continue;
    end;
    inc(i);
  end;

  freememandnil(title);
  freememandnil(classname);
  {$endif}
end;

procedure tfrmdissect_window.button2_click(Sender: TObject);
var
  h: Thandle;
  err: integer;
  title, ClassName: pchar;
begin
  {$ifdef windows}

  getmem(title,101);
  getmem(classname,101);

  if treeview1.Selected<>nil then
  begin
    err:=pos('-',treeview1.selected.Text);

    try
      h:=str_to_q_word_ex('$'+copy(treeview1.selected.Text, 1, err-1));

      title[0]:=#0;
      classname[0]:=#0;
      getwindowtext(h,title,100);
      GetClassName(h,classname,100);
      classname[100]:=#0;
      title[100]:=#0;

      if iswindowvisible(h) then
        showwindow(h,sw_hide)
      else
        showwindow(h,sw_show);

      if iswindowvisible(h) then
        treeview1.selected.text:=IntToHex(h,8)+'-'+wincptoutf8(title)+' - ('+wincptoutf8(classname)+')'
      else
        treeview1.selected.text:=IntToHex(h, 8)+'-'+wincptoutf8(title)+' - ('+wincptoutf8(classname)+') ('+rs_invis+')';

    except
    end;
  end;

  freememandnil(classname);
  freememandnil(title);
  {$endif}
end;

procedure tfrmdissect_window.Button1Click(Sender: TObject);
var
  w_exstyle, w_style, w_wndproc, w_hinstance, w_hwnd_parent, w_id, w_USERDATA: dword;
  h: Thandle;
  err: integer;
begin

end;

procedure tfrmdissect_window.Button4Click(Sender: TObject);
begin
  raise Exception.Create(rs_removed);

end;

procedure tfrmdissect_window.Button3Click(Sender: TObject);
var
  h: thandle;
  err, i: integer;
begin
  {$ifdef windows}
  if treeview1.Selected<>nil then
  begin
    err:=pos('-',treeview1.selected.Text);
    try
      h:=str_to_q_word_ex('$'+copy(treeview1.selected.Text, 1, err-1));
      closewindow(h);
    except

    end;
  end;
  {$endif}
end;

procedure tfrmdissect_window.Button6Click(Sender: TObject);

{$ifdef windows}
var
    oldname:pwidechar;
    h:hwnd;
    err: integer;
    name:widestring;
    n: string;
    title,classname: pwidechar;
{$endif}
begin
  {$ifdef windows}
  if treeview1.Selected=nil then exit;

  err:=pos('-',treeview1.selected.Text);
  try
    h:=str_to_q_word_ex('$'+copy(treeview1.selected.Text, 1, err-1));

    getmem(oldname,512);
    try
      GetWindowTextW(h,oldname,254);
      oldname[254]:=#0;
      name:=oldname;

      if inputquery(rs_dissect_windows, rs_give_the_new_text_for_this_window, n) then
      begin
        name:=n;

        SetWindowTextW(h,pwidechar(name));

        getmem(title,202);
        getmem(classname,202);
        try
          title[0]:=#0;
          classname[0]:=#0;
          getwindowtextw(h,title,100);
          GetClassNameW(h,classname,100);
          classname[100]:=#0;
          title[100]:=#0;

          if iswindowvisible(h) then
            treeview1.selected.text:=IntToHex(h,8)+'-'+title+' - ('+classname+')'
          else
            treeview1.selected.text:=IntToHex(h, 8)+'-'+title+' - ('+classname+') ('+rs_invis+')';
        finally
          freememandnil(title);
          freememandnil(classname);
        end;
      end;

    finally
      freememandnil(oldname);
    end;
  except

  end;
  {$endif}
end;

initialization
  {$i frmDissectwindowUnit.lrs}

end.
