unit askToRunLuaScript;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, SynEdit, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, LuaSyntax, betterControls;

type

  tfrm_lua_script_question = class(TForm)
    Button1: TButton;
    Button2: TButton;
    GroupBox5: TGroupBox;
    Label16: TLabel;
    Panel1: TPanel;
    rb_always: TRadioButton;
    rb_signed_only: TRadioButton;
    rb_always_ask: TRadioButton;
    rb_never: TRadioButton;
    script: TSynEdit;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    synhighlighter: t_syn_lua_syn;
    function get_lua_script_action: integer;
    procedure set_lua_script_action(a: integer);
  public
    property lua_script_action: integer read get_lua_script_action write set_lua_script_action;
  end;

implementation

{$R *.lfm}

function tfrm_lua_script_question.get_lua_script_action: integer;
begin
  Result := 0;

  if rb_always.Checked then Result := 0
  else
  if rb_signed_only.Checked then Result := 1
  else
  if rb_always_ask.Checked then Result := 2
  else
  if rb_never.Checked then Result := 3;
end;

procedure tfrm_lua_script_question.set_lua_script_action(a: integer);
begin
  case a of
    0: rb_always.Checked := True;
    1: rb_signed_only.Checked := True;
    2: rb_always_ask.Checked := True;
    3: rb_never.Checked := True;
  end;
end;

procedure tfrm_lua_script_question.FormCreate(Sender: TObject);
begin
  synhighlighter := t_syn_lua_syn.Create(self);
  script.Highlighter := synhighlighter;
end;

procedure tfrm_lua_script_question.FormDestroy(Sender: TObject);
begin
  script.Highlighter := nil;
  if synhighlighter <> nil then
    synhighlighter.Free;
end;

end.
