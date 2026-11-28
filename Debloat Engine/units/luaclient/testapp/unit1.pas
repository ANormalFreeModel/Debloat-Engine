unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  luaclientfunctions;

type

  TForm1 = class(TForm)
    Button1: TButton;
    Memo1: TMemo;
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
  public
  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

procedure TForm1.Button1Click(Sender: TObject);
begin
  CELUA_ExecuteFunction(PChar(memo1.Lines.Text), 0);
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  if CELUA_Initialize('debloatenginebla') then
    Caption := 'Connected';
end;

end.
