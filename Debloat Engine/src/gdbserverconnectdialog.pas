
unit gdbserverconnectdialog;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, StdCtrls,
  bettercontrols;

type

  tfrm_gdb_server_connect_dialog = class(TForm)
    Button1: TButton;
    Edit1: TEdit;
    Edit2: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    procedure Button1Click(Sender: TObject);
  private
    function getHostname: string;
    procedure setHostname(h: string);
    function getPort: word;
    procedure setPort(w: word);
  public
    property hostname: string read getHostname write setHostname;
    property port: word read getPort write setPort;
  end;

var
  frm_gdb_serer_connect_dialog: tfrm_gdb_server_connect_dialog;

function get_gdb_host_and_port(var host: string; port: word): boolean;

implementation

uses ceregistry;

function get_gdb_host_and_port(var host: string; port: word): boolean;
var
  f: tfrm_gdb_server_connect_dialog;
begin
  f := tfrm_gdb_server_connect_dialog.Create(Application);

  f.hostname := cereg.readString('LastGDBServerHost', 'localhost');
  f.port := cereg.readInteger('LastGDBServerPort', 33453);

  Result := f.showmodal = mrOk;
  if Result then
  begin
    host := f.hostname;
    port := f.port;

    cereg.writeString('LastGDBServerHost', f.hostname);
    cereg.writeInteger('LastGDBServerPort', f.port);

  end;
  f.Free;
end;

function tfrm_gdb_server_connect_dialog.getHostname: string;
begin
  Result := edit1.Text;
end;

procedure tfrm_gdb_server_connect_dialog.setHostname(h: string);
begin
  edit1.Text := h;
end;

function tfrm_gdb_server_connect_dialog.getPort: word;
begin
  Result := StrToInt(edit2.Text);
end;

procedure tfrm_gdb_server_connect_dialog.setPort(w: word);
begin
  edit2.Text := IntToStr(w);
end;

procedure tfrm_gdb_server_connect_dialog.Button1Click(Sender: TObject);
begin
  StrToInt(edit2.Text);

  modalresult := mrOk;
end;

initialization
  {$I gdbserverconnectdialog.lrs}

end.
