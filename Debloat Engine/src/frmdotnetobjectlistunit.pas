unit frmDotNetObjectListUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ComCtrls, betterControls;

type

  tfrm_dot_net_object_list = class(TForm)
    ListView1: TListView;
  private
  public
    procedure loadlist;
  end;

var
  frm_dot_net_object_list: tfrm_dot_net_object_list;

implementation

uses symbolhandler, DotNetPipe, maps;

  {$R *.lfm}

type
  t_load_list_thread = class(TThread)
  private
    flushcount: integer;
    e: array [0..9] of t_dot_net_object;

    procedure flush;
  public
    procedure Execute; override;
  end;

var
  load_list_thread: t_load_list_thread;

procedure t_load_list_thread.flush;
var
  i: integer;
  li: tlistitem;
begin
  for i := 0 to flushcount - 1 do
  begin
    li := frm_dot_net_object_list.ListView1.Items.Add;
    li.Caption := inttohex(e[i].startaddress, 8);
    li.subitems.add(e[i].ClassName);
  end;

  flushcount := 0;
end;

procedure t_load_list_thread.Execute;
var
  l: tdotnet_object_list;
  li: TMapIterator;
  i: integer;
begin
  FreeOnTerminate := True;
  try

    l := symhandler.get_dot_net_object_list;

    if l <> nil then
    begin
      li := TMapIterator.Create(l);
      li.First;
      flushcount := 0;
      while not li.eom do
      begin

        li.GetData(e[flushcount]);

        Inc(flushcount);
        if flushcount >= 10 then
          synchronize(flush);

        li.Next;
      end;

      if flushcount > 0 then
        synchronize(flush);

      symhandler.free_dot_net_object_list(l);
    end;
  finally
    load_list_thread := nil;
  end;
end;

procedure tfrm_dot_net_object_list.loadlist;
begin
  if load_list_thread = nil then
  begin
    listview1.Clear;
    t_load_list_thread.Create(False);
  end;
end;

end.
