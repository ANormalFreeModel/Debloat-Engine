unit Unit4;

{$MODE Delphi}

interface

uses
  {$ifdef windows}windows,{$endif} LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, betterControls;

type

  t_form4 = class(TForm)
    Label1: TLabel;
    Label2: TLabel;
    Button1: TButton;
    Label3: TLabel;
    Label4: TLabel;
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure label4_click(Sender: TObject);
  private
  public
  end;

var
  Form4: t_form4;

implementation

uses cetranslator;

procedure t_form4.Button1Click(Sender: TObject);
begin
  application.Terminate;
end;

procedure t_form4.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  application.Terminate;
end;

procedure t_form4.FormCreate(Sender: TObject);
begin
  font.size := 12;

  label1.Caption := altnamer(label1.Caption);
  label3.Caption := altnamer(label3.Caption);
  label4.Caption := altnamer(label4.Caption);

end;

procedure t_form4.FormShow(Sender: TObject);
begin
  label4.Font.Color := clBlue;
  label4.Font.size := 12;
  label4.Font.Style := [fsUnderline];
end;

procedure t_form4.label4_click(Sender: TObject);
begin
  {$ifdef windows}
  ShellExecute(0, PChar('open'), PChar('http://forum.debloatengine.org/'),PChar(''), PChar(''), SW_MAXIMIZE);
  {$else}
  OpenURL('http://forum.debloatengine.org/');
  {$endif}
end;

initialization
  {$i Unit4.lrs}
  {$i Unit4.lrs}

end.
