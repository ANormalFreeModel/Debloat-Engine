unit inputboxtopunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, ExtCtrls{$ifdef darwin},macport{$endif}, betterControls;

type

  t_inputbox_top = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Edit1: TEdit;
    Label1: TLabel;
    Panel1: TPanel;
    Timer1: TTimer;
    procedure FormShow(Sender: TObject);
    procedure label1_click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    selecttext: boolean;
    combobox: TComboBox;
  public
  end;

function input_box_top(const ACaption, APrompt, ADefault: string): string; overload;
function input_box_top(const ACaption, APrompt, ADefault: string; Aselecttext: boolean): string;
  overload;
function input_box_top(const ACaption, APrompt, ADefault: string; Aselecttext: boolean;
  var canceled: boolean): string; overload;
function input_box_top(const ACaption, APrompt, ADefault: string; Aselecttext: boolean;
  var canceled: boolean; history: TStrings): string; overload;

implementation

{$ifndef tester}
uses MemoryBrowserFormUnit;
{$else}
uses unit1;
{$endif}

function input_box_top(const ACaption, APrompt, ADefault: string): string;
var
  canceled: boolean;
begin
  Result := input_box_top(ACaption, APrompt, Adefault, False, canceled);
end;

function input_box_top(const ACaption, APrompt, ADefault: string; Aselecttext: boolean): string;
var
  canceled: boolean;
begin
  Result := input_box_top(ACaption, APrompt, Adefault, False, canceled);
end;

function input_box_top(const ACaption, APrompt, ADefault: string; Aselecttext: boolean;
  var canceled: boolean): string; overload;
var
  emptylist: TStringList;
begin
  emptylist := TStringList.Create;
  Result := input_box_top(ACaption, APrompt, Adefault, False, canceled, emptylist);
  emptylist.Free;
end;

function input_box_top(const ACaption, APrompt, ADefault: string; Aselecttext: boolean;
  var canceled: boolean; history: TStrings): string;
var
  inputbox: t_inputbox_top;
begin

  inputbox := t_inputbox_top.Create(memory_browser);
  with inputbox do
  begin

    combobox := nil;
    try
      canceled := True;
      Caption := ACaption;
      label1.Caption := APrompt;
      edit1.Text := ADefault;
      selecttext := Aselecttext;

      if history.Count > 0 then
      begin

        combobox := TComboBox.Create(inputbox);

        combobox.AnchorSideTop := edit1.AnchorSideTop;
        combobox.AnchorSideLeft := edit1.AnchorSideLeft;
        combobox.AnchorSideRight := edit1.AnchorSideRight;
        combobox.Anchors := edit1.Anchors;

        combobox.Visible := True;
        combobox.Width := edit1.Width;
        combobox.style := csDropDown;
        combobox.Parent := inputbox;
        combobox.Items.AddStrings(history);
        combobox.Text := ADefault;
        edit1.Visible := False;

        panel1.AnchorSideTop.Control := combobox;
        combobox.BorderSpacing.Left := 4;
        combobox.BorderSpacing.Right := 4;
      end;

      if showmodal = mrOk then
      begin
        if history.Count > 0 then
          Result := combobox.Text
        else
          Result := edit1.Text;

        if history.IndexOfName(Result) = -1 then
        begin

          history.Insert(0, Result);

          while history.Count > 25 do
            history.Delete(25);
        end;

        canceled := False;
      end
      else
        Result := ADefault;

    finally
      if combobox <> nil then
      begin
        combobox.Free;
        combobox := nil;
      end;
      Free;
    end;
  end;
end;

procedure t_inputbox_top.FormShow(Sender: TObject);
var
  t: string;
  i: integer;
begin
  if combobox <> nil then
    combobox.SetFocus
  else
    edit1.SetFocus;

  if selecttext then
  begin
    edit1.SelStart := 0;
    edit1.SelLength := length(edit1.Text);
    if combobox <> nil then
    begin
      combobox.SelStart := 0;
      combobox.SelLength := length(combobox.Text);
    end;
  end else
  begin
    edit1.SelLength := 0;
    t := edit1.Text;
    edit1.SelStart := length(t);

    if combobox <> nil then
    begin
      combobox.SelLength := 0;
      t := edit1.Text;
      combobox.SelStart := length(t);
      combobox.SelLength := length(combobox.Text) - 1;
    end;
  end;

  Constraints.MinWidth := panel1.Width + 8;

end;

procedure t_inputbox_top.label1_click(Sender: TObject);
begin
  if combobox <> nil then
    combobox.SelectAll;
end;

procedure t_inputbox_top.Timer1Timer(Sender: TObject);
begin
  FormShow(self);
  timer1.Enabled := False;
end;

initialization
  {$i inputboxtopunit.lrs}

end.
