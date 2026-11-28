program tutorial;

{$MODE Delphi}

uses
  Forms,
  Interfaces,
  Unit1 in 'Unit1.pas',
  Unit2 in 'Unit2.pas',
  Unit3 in 'Unit3.pas',
  Unit4 in 'Unit4.pas',
  Unit5 in 'Unit5.pas',
  Unit6 in 'Unit6.pas',
  Unit7 in 'Unit7.pas',
  Unit8 in 'Unit8.pas',
  Unit9 in 'Unit9.pas',
  Unit10 in 'Unit10.pas',
  cetranslator,
  frmHelpUnit,
  betterControls;

  {$R *.res}

begin
  Application.Title := '';
  Application.Initialize;

  do_translation;
  Application.CreateForm(TForm1, Form1);
  Application.CreateForm(tfrm_help, frmHelp);
  Application.TaskBarBehavior := tbSingleButton;
  Application.Run;
end.
