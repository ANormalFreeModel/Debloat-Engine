unit frmSortPointerlistUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin} macport, {$endif}
  {$IFDEF windows} windows, {$ENDIF} Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, PointerscanresultReader, maps, ComCtrls, Math, betterControls;

type

  t_pointer_list_sort_thread = class(tthread)
  private
    procedure sortdone;
    procedure sorterror;
  public
    initialtime: dword;
    position, maxposition: qword;
    pointerscanresults: t_pointerscanresult_reader;
    callback: TNotifyEvent;
    callback_on_error: TNotifyEvent;
    column: integer;
    error: string;
    tempname: string;

    tempfilelist: TStrings;
    destructor Destroy; override;
    procedure Execute; override;
  end;

  tfrm_sort_pointerlist = class(TForm)
    Button1: TButton;
    Label1: TLabel;
    lbl_time_left: TLabel;
    ProgressBar1: TProgressBar;
    Timer1: TTimer;
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    sorter: t_pointer_list_sort_thread;
    procedure done(Sender: TObject);
    procedure error(Sender: TObject);
  public
    function dowork(column: integer; ptrfile: string; var tempname: string;
      tempfilelist: TStrings): boolean;
  end;

implementation

{$R *.lfm}

uses pointerscannerfrm;

resourcestring
  rstime_left = 'Estimated time left';

procedure t_pointer_list_sort_thread.sortdone;
begin
  if assigned(callback) then
    callback(self);
end;

procedure t_pointer_list_sort_thread.sorterror;
begin
  if assigned(callback_on_error) then
    callback_on_error(self);
end;

destructor t_pointer_list_sort_thread.Destroy;
begin
  if pointerscanresults <> nil then
    FreeAndNil(pointerscanresults);
end;

procedure t_pointer_list_sort_thread.Execute;
var
  i: qword;
  j: integer;
  p: p_pointerscan_result;

  v: qword;
  files: TMap;

  keytype: TMapIdType;

  f: Tfilestream;
  entrysize: integer;

  mi: TMapIterator;

  temp: dword;
  tempstring: string;
  mb: qword;
begin
  try
    entrysize := pointerscanresults.entrySize;
    if column = 0 then
      keytype := ituPtrSize
    else
      keytype := its4;

    files := tmap.Create(keytype, sizeof(TFilestream));
    tempname := Pointerscanresults.filename + '.sorted';

    position := 0;
    maxposition := Pointerscanresults.Count;
    initialtime := gettickcount;

    try
      i := 0;

      while i < Pointerscanresults.Count do
      begin
        if terminated then exit;

        position := i;

        p := pointerscanresults.getPointer(i);

        if column = 0 then
        begin
          if p.modulenr >= 0 then
          begin
            mb := pointerscanresults.get_module_base(p.modulenr);
            if mb > 0 then
              v := mb + p.moduleoffset
            else
              v := qword(qword(p.modulenr + 1) shl 32) or dword(p.moduleoffset);
          end
          else
            v := p.moduleoffset;

        end
        else
        begin
          if column > p.offset_count then
            v := p.offset_count - column
          else
            v := p.offsets[p.offset_count - column];
        end;

        if not files.GetData(v, f) then
        begin
          f := tfilestream.Create(tempname + '.' + inttohex(v, 1), fmcreate);
          files.Add(v, f);
        end;

        p := pointerscanresults.LastRawPointer;
        f.Write(p^, entrysize);
        Inc(i);
      end;

    finally
      mi := TMapIterator.Create(files);

      i := 0;
      if files.Count > 0 then
      begin
        mi.First;

        while not mi.EOM do
        begin
          f := nil;
          mi.GetData(f);
          if f <> nil then
          begin
            tempfilelist.Add(f.filename);
            Inc(i);
            f.Free;
          end;

          mi.Next;

        end;
      end;

      mi.Free;
      files.Free;
    end;

    if pointerscanresults <> nil then
      FreeAndNil(pointerscanresults);

    synchronize(sortdone);

  except
    on e: Exception do
    begin
      error := e.Message;
      synchronize(sorterror);
    end;
  end;
end;

procedure tfrm_sort_pointerlist.Button1Click(Sender: TObject);
begin
  modalresult := mrCancel;
end;

procedure tfrm_sort_pointerlist.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin

end;

procedure tfrm_sort_pointerlist.FormDestroy(Sender: TObject);
begin
  if sorter <> nil then
  begin
    sorter.Terminate;
    sorter.WaitFor;
    FreeAndNil(sorter);
  end;
end;

procedure tfrm_sort_pointerlist.Timer1Timer(Sender: TObject);
var
  difftime: dword;
  timeperpos: double;
  totaltime: qword;
  timeleft: string;
  seconds, minutes, hours: qword;
begin
  if sorter <> nil then
  begin
    difftime := gettickcount - sorter.initialtime;

    if sorter.position > 10 then
    begin
      timeperpos := difftime / sorter.position;
      totaltime := ceil(timeperpos * (sorter.maxposition - sorter.position));

      progressbar1.position := ceil(sorter.position / sorter.maxposition * 100);

      seconds := (totaltime div 1000);
      minutes := (seconds div 60);
      hours := (minutes div 60);

      seconds := seconds mod 60;
      minutes := minutes mod 60;

      timeleft := format('%.2d:%.2d:%.2d', [hours, minutes, seconds]);

      lbl_time_left.Caption := format('%s : %s', [rstime_left, timeleft]);
    end;

  end;
end;

procedure tfrm_sort_pointerlist.done(Sender: TObject);
begin
  modalresult := mrOk;
end;

procedure tfrm_sort_pointerlist.error(Sender: TObject);
begin
  messagedlg(t_pointer_list_sort_thread(Sender).error, mtError, [mbOK], 0);
  modalresult := mrCancel;
end;

function tfrm_sort_pointerlist.dowork(column: integer; ptrfile: string;
  var tempname: string; tempfilelist: TStrings): boolean;
begin
  sorter := t_pointer_list_sort_thread.Create(True);
  sorter.callback := done;
  sorter.callback_on_error := error;
  sorter.column := column;
  sorter.pointerscanresults := t_pointerscanresult_reader.Create(ptrfile);
  sorter.tempfilelist := tempfilelist;

  sorter.Start;
  Result := showmodal = mrOk;

  tempname := sorter.tempname;
end;

end.
