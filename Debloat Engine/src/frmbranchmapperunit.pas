unit frmBranchMapperUnit;

{$mode delphi}
{$warn 4056 off}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  CheckLst, maps, ExtCtrls, syncobjs, betterControls;

type

  tfrm_branch_mapper = class(TForm)
    Button1: TButton;
    Button2: TButton;
    clb_threads: TCheckListBox;
    Label1: TLabel;
    Label2: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    SaveDialog1: TSaveDialog;
    Timer1: TTimer;
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
  public
    map: tmap;
    mapmrew: TMultiReadExclusiveWriteSynchronizer;
  end;

var
  frm_branch_mapper: tfrm_branch_mapper;

implementation

{$R *.lfm}

uses CEFuncProc, CEDebugger, debugeventhandler, DebugHelper, symbolhandler, symbolhandlerstructs;

resourcestring
  rs_start_mapping = 'Start Mapping';
  rs_stop = 'Stop';
  rs_found_nr = 'Found %d';
  rs_save_results_to_file = 'Save results to file';

procedure tfrm_branch_mapper.Button1Click(Sender: TObject);
var
  tidlist: TList;
  i: integer;
  tid: dword;
begin
  if button1.tag = 0 then
  begin
    tidlist := TList.Create;
    i := 0;
    for i := 0 to clb_threads.Count - 1 do
    begin
      if clb_threads.Checked[i] then
      begin
        tid := dword(clb_threads.Items.Objects[i]);
        tidlist.add(pointer(tid));
      end;
    end;

    if tidlist.Count = 0 then
      debuggerthread.start_branch_mapper
    else
      debuggerthread.start_branch_mapper(tidlist);

    tidlist.Free;

    button1.Caption := rs_stop;
    button1.tag := 1;
  end
  else
  begin
    debuggerthread.stop_branch_mapper;
    button1.Caption := rs_start_mapping;
    button1.tag := 0;
  end;
end;

procedure tfrm_branch_mapper.button2_click(Sender: TObject);
var
  f: tfilestream;
  mi: TMapIterator = nil;
  address: ptruint;
  ml: TStringList = nil;
  modinfo: TModuleInfo;
  i: integer;
  ind: word;
begin
  if savedialog1.Execute then
  begin

    f := tfilestream.Create(savedialog1.filename, fmCreate);

    try
      button2.Caption := 'Saving. Please wait';
      button2.Repaint;

      ml := TStringList.Create;

      symhandler.get_module_list(ml);
      f.WriteWord(ml.Count);
      for i := 0 to ml.Count - 1 do
        f.WriteAnsiString(ml[i]);

      mapmrew.beginread;
      try
        mi := TMapIterator.Create(map);
        while not mi.eom do
        begin
          mi.GetID(address);

          if symhandler.get_module_by_address(address, modinfo) then
          begin
            ind := ml.IndexOf(modinfo.modulename);
            address := address - modinfo.baseaddress;
          end
          else
            ind := $ffff;

          f.WriteWord(ind);
          f.WriteQWord(address);

          mi.Next;
        end;

      finally
        mapmrew.endread;

        if mi <> nil then
          FreeAndNil(mi);

        if ml <> nil then
          FreeAndNil(ml);
      end;

    finally
      f.Free;

      button2.Caption := rs_save_results_to_file;
      button2.Repaint;
    end;
  end;
end;

procedure tfrm_branch_mapper.FormCreate(Sender: TObject);
begin
  map := tmap.Create(ituPtrSize, 1);
  mapmrew := TMultiReadExclusiveWriteSynchronizer.Create;

  load_form_position(self);
end;

procedure tfrm_branch_mapper.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_branch_mapper.FormShow(Sender: TObject);
var
  list: TList;
  i: integer;
  c: integer;
  ct: t_debug_thread_handler;
begin
  if startdebuggerifneeded then
  begin
    clb_threads.Clear;

    list := debuggerthread.lock_threadlist;
    c := list.Count;
    for i := 0 to c - 1 do
    begin
      ct := t_debug_thread_handler(list[i]);
      clb_threads.AddItem(inttohex(ct.ThreadID, 1), TObject(ct.ThreadID));
      clb_threads.Checked[i] := True;
    end;

    debuggerthread.unlock_threadlist;

  end
  else
    Close;

end;

procedure tfrm_branch_mapper.Timer1Timer(Sender: TObject);
var
  c: integer;
begin
  mapmrew.beginread;
  c := map.Count;
  mapmrew.endread;

  label2.Caption := format(rs_found_nr, [c]);
  if c > 0 then
    button2.Enabled := True;
end;

end.
