unit ExtraTrainerComponents;

interface

{$mode DELPHI}

uses Controls, StdCtrls, Classes, Graphics, ExtCtrls, SysUtils, betterControls;

type
  t_label2 = class(TLabel)
  public
    command: string;
  end;

type
  t_image2 = class(Timage)
  public
    extension: string;
    imagedata: tmemorystream;
    command: string;
  end;

type
  t_button2 = class(TButton)
  public
    command: string;
  end;

type
  tcheat = class(twincontrol)

  private
    hotkeylabel: tlabel;
    descriptionlabel: tlabel;
    edit: TEdit;
    checkbox: TCheckBox;
    ftextcolor: tcolor;
    factivated: boolean;

    fshowhotkey: boolean;
    factivationcolor: tcolor;
    feditleft: integer;
    feditwidth: integer;
    feditvalue: string;
    fcheckboxstate: boolean;

    deactivatetimer: TTimer;
    f_cheat_nr: integer;
    procedure resetwidth;
    procedure setactivated(x: boolean);
    procedure SetHotkey(newhotkey: string);
    procedure SetDescription(new_description: string);
    function GetHotkey: string;
    function GetDescription: string;
    function get_edit_value: string;
    procedure set_edit_value(Value: string);
    procedure change_edit(present: boolean);
    function get_hotkeyleft: integer;
    procedure set_hotkeyleft(x: integer);
    function getdescriptionleft: integer;
    procedure Setdescriptionleft(x: integer);
    procedure set_edit_left(x: integer);
    procedure set_edit_width(x: integer);
    procedure setTextColor(c: tcolor);
    procedure SetCheckbox(x: boolean);
    procedure set_show_hotkey(x: boolean);

    procedure resizeControl(Sender: TObject);

    procedure md(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: integer);

    function getCheckboxVisible: boolean;
    function edit_present: boolean;
  public

    beep_on_activate: boolean;

    constructor Create(AOwner: TComponent); override;

    procedure set_deactivate_timer(interval: integer);
    procedure timerdeactivate(Sender: TObject);

    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
  published
    property cheat_nr: integer read f_cheat_nr write f_cheat_nr;
    property Color;
    property Textcolor: tcolor read ftextcolor write SetTextcolor;
    property edit_left: integer read feditleft write set_edit_left default 200;
    property Editwidth: integer read feditwidth write set_edit_width;
    property Editvalue: string read get_edit_value write set_edit_value;
    property Hotkey: string read GetHotkey write SetHotkey;
    property Description: string read GetDescription write SetDescription;
    property Hotkeyleft: integer read get_hotkeyleft write set_hotkeyleft;
    property Descriptionleft: integer read getdescriptionleft write setdescriptionleft;
    property Activated: boolean read factivated write SetActivated;
    property Activationcolor: TColor read factivationcolor write factivationcolor;

    property show_hotkey: boolean read fshowhotkey write set_show_hotkey;
    property HasEditBox: boolean read edit_present write change_edit;
    property has_checkbox: boolean read getCheckboxVisible write SetCheckbox;
    property Font;

  end;

type
  t_cheat_list = class(twincontrol)
  private
    cheats: array of tcheat;
    cheatcount: integer;
    fautosize: boolean;
    fhotkeyleft: integer;
    fdescriptionleft: integer;
    feditleft: integer;
    feditwidth: integer;
    ftextcolor: tcolor;
    fhascheckbox: boolean;
    fshowhotkeys: boolean;
    f_beep_on_activate: boolean;
    function GetItem(i: integer): tcheat;
    {$warn 3057 off}
    procedure SetAutosize(x: boolean);
    procedure set_hotkeyleft(i: integer);
    procedure setDescriptionleft(i: integer);
    procedure set_edit_left(i: integer);
    procedure set_edit_width(i: integer);
    procedure setTextColor(c: tcolor);
    procedure setCheckbox(x: boolean);
    procedure set_show_hotkeys(x: boolean);
    procedure set_beep_on_activate(x: boolean);
  public
    activationcolor: tcolor;
    property beep_on_activate: boolean read f_beep_on_activate write set_beep_on_activate;
    property has_checkbox: boolean read fhascheckbox write setcheckbox;
    property show_hotkeys: boolean read fshowhotkeys write set_show_hotkeys;
    property TextColor: tcolor read ftextcolor write settextcolor;
    property hotkeyleft: integer read fhotkeyleft write set_hotkeyleft;
    property descriptionleft: integer read fdescriptionleft write setdescriptionleft;
    property edit_left: integer read feditleft write set_edit_left;
    property editwidth: integer read feditwidth write set_edit_width;

    property AutoSize: boolean read fautosize write SetAutosize;

    property Count: integer read cheatcount;
    procedure addcheat(newhotkey, new_description, defeditvalue: string; has_edit: boolean);
    procedure Clear;
    procedure deletelast;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property onmousedown;
    property OnMouseMove;
    property OnMouseUp;

    property Color;
    property Items[Index: integer]: TCheat read GetItem;
  end;

implementation

resourcestring
  rs_undefined_hotkey = 'undefined hotkey';
  rs_undefined_description = 'undefined description';

procedure TCheat.md(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  if assigned(self.OnMouseDown) then
    self.OnMouseDown(self, button, shift, x, y);
end;

procedure TCheat.set_show_hotkey(x: boolean);
begin
  fshowhotkey := x;
  hotkeylabel.Visible := x;
end;

procedure tcheat.resizeControl(Sender: TObject);
begin
  if checkbox <> nil then
    checkbox.top := (clientheight div 2) - (checkbox.Height div 2);

end;

procedure tcheat.SetCheckbox(x: boolean);
begin
  if x then
  begin
    checkbox := TCheckBox.Create(self);
    checkbox.Caption := '';
    checkbox.Left := 0;
    checkbox.top := (clientheight div 2) - (checkbox.Height div 2);
    checkbox.Width := 16;
    checkbox.Parent := self;
    checkbox.Visible := True;

    checkbox.OnMouseDown := md;
    checkbox.Enabled := False;

    hotkeyleft := checkbox.Width + 3;
  end
  else
  begin
    if checkbox <> nil then
      FreeAndNil(checkbox);

    hotkeyleft := 0;
  end;
end;

function tcheat.getCheckboxVisible: boolean;
begin
  Result := checkbox <> nil;
end;

function tcheat.edit_present: boolean;
begin
  Result := edit <> nil;
end;

procedure tcheat.setactivated(x: boolean);
begin
  factivated := x;
  if x then
  begin
    descriptionlabel.Font.Color := activationcolor;
    hotkeylabel.Font.Color := activationcolor;
  end
  else
  begin
    descriptionlabel.Font.Color := ftextcolor;
    hotkeylabel.Font.Color := ftextcolor;
  end;

  if checkbox <> nil then
    checkbox.Checked := x;
end;

procedure tcheat.resetwidth;
var
  a, b: integer;
begin
  a := descriptionlabel.left + descriptionlabel.Width;
  b := hotkeylabel.Left + hotkeylabel.Width;

  if b > a then a := b;

  if edit_present then
  begin
    b := edit.Left + edit.Width;
    if b > a then a := b;
  end;

end;

function tcheat.get_hotkeyleft: integer;
begin
  Result := hotkeylabel.Left;
end;

procedure tcheat.set_hotkeyleft(x: integer);
begin
  hotkeylabel.left := x;
  resetwidth;
end;

procedure tcheat.setTextColor(c: tcolor);
begin
  ftextcolor := c;

  if not activated then
  begin
    descriptionlabel.Font.Color := c;
    hotkeylabel.Font.Color := c;
  end;
end;

procedure tcheat.set_edit_width(x: integer);
begin
  fEditWidth := x;

  if edit <> nil then
    edit.Width := x;

  resetwidth;
end;

procedure tcheat.set_edit_left(x: integer);
begin
  feditleft := x;
  if edit <> nil then
    edit.left := x;

  resetwidth;
end;

function tcheat.getdescriptionleft: integer;
begin
  Result := descriptionlabel.left;
end;

procedure tcheat.Setdescriptionleft(x: integer);
begin
  descriptionlabel.Left := x;

  resetwidth;
end;

function tcheat.get_edit_value: string;
begin
  Result := feditvalue;

  if edit <> nil then
    Result := edit.Text;
end;

procedure tcheat.set_edit_value(Value: string);
begin
  feditvalue := Value;
  if edit <> nil then
    edit.Text := Value;
end;

procedure tcheat.change_edit(present: boolean);
begin
  if present then
  begin
    if edit = nil then
    begin
      edit := TEdit.Create(self);
      edit.Text := feditvalue;
    end;

    edit.autosize := False;

    edit.Left := Self.edit_left;
    edit.Width := self.Editwidth;
    edit.Parent := self;
    edit.Visible := True;
    edit.BorderStyle := bsNone;

    edit.top := hotkeylabel.top;
    edit.Height := hotkeylabel.Height;
  end
  else
  begin
    if edit <> nil then
      FreeAndNil(edit);
  end;

  resetwidth;
end;

procedure tcheat.Sethotkey(newhotkey: string);
begin
  hotkeylabel.Caption := newhotkey;
  resetwidth;
end;

procedure tcheat.SetDescription(new_description: string);
begin
  descriptionlabel.Caption := new_description;
  resetwidth;
end;

function tcheat.GetHotkey: string;
begin
  Result := hotkeylabel.Caption;
end;

function tcheat.GetDescription: string;
begin
  Result := descriptionlabel.Caption;
end;

procedure TCheat.set_deactivate_timer(interval: integer);
begin
  if deactivatetimer <> nil then
  begin
    deactivatetimer.Interval := interval;
    deactivatetimer.Enabled := True;

  end;
end;

procedure TCheat.timerdeactivate(Sender: TObject);
begin
  activated := False;
  if deactivatetimer <> nil then
    deactivatetimer.Enabled := False;
end;

constructor tcheat.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  clientheight := 28;
  feditleft := 200;
  feditwidth := 100;

  deactivatetimer := TTimer.Create(self);
  deactivatetimer.Enabled := False;
  deactivatetimer.OnTimer := timerdeactivate;

  activationcolor := clred;

  hotkeylabel := tlabel.Create(self);
  hotkeylabel.Caption := rs_undefined_hotkey;
  hotkeylabel.Left := 0;

  hotkeylabel.Top := 1 + (clientheight div 2) - (hotkeylabel.Height div 2);
  hotkeylabel.Parent := self;

  descriptionlabel := tlabel.Create(self);
  descriptionlabel.Caption := rs_undefined_description;
  descriptionlabel.left := 100;
  descriptionlabel.Top := 1 + (clientheight div 2) - (descriptionlabel.Height div 2);
  descriptionlabel.Parent := self;

  ftextcolor := hotkeylabel.Font.Color;
  clientWidth := descriptionlabel.left + descriptionlabel.Width;

  fshowhotkey := True;

  descriptionlabel.OnMouseDown := md;
  hotkeylabel.OnMouseDown := md;

  OnResize := resizeControl;

  beep_on_activate := True;
end;

procedure t_cheat_list.setTextColor(c: tcolor);
var
  i: integer;
begin
  ftextcolor := c;

  for i := 0 to cheatcount - 1 do
    cheats[i].textcolor := c;
end;

procedure t_cheat_list.set_beep_on_activate(x: boolean);
var
  i: integer;
begin
  f_beep_on_activate := x;
  for i := 0 to cheatcount - 1 do
    cheats[i].beep_on_activate := x;
end;

procedure t_cheat_list.set_show_hotkeys(x: boolean);
var
  i: integer;
begin
  fshowhotkeys := x;
  for i := 0 to cheatcount - 1 do
    cheats[i].show_hotkey := x;
end;

procedure t_cheat_list.setcheckbox(x: boolean);
var
  i: integer;
begin
  fhascheckbox := x;
  for i := 0 to cheatcount - 1 do
    cheats[i].has_checkbox := x;
end;

procedure t_cheat_list.set_hotkeyleft(i: integer);
var
  j: integer;
begin
  fhotkeyleft := i;

  for j := 0 to cheatcount - 1 do
    cheats[j].hotkeyleft := i;
end;

procedure t_cheat_list.setDescriptionleft(i: integer);
var
  j: integer;
begin
  fdescriptionleft := i;

  for j := 0 to cheatcount - 1 do
    cheats[j].descriptionleft := i;
end;

procedure t_cheat_list.set_edit_left(i: integer);
var
  j: integer;
begin
  feditleft := i;

  for j := 0 to cheatcount - 1 do
    cheats[j].edit_left := i;
end;

procedure t_cheat_list.set_edit_width(i: integer);
var
  j: integer;
begin
  feditwidth := i;

  for j := 0 to cheatcount - 1 do
    cheats[j].editwidth := i;
end;

procedure t_cheat_list.SetAutosize(x: boolean);
begin
  fautosize := x;
  if x and (cheatcount > 0) then
    Height := 6 + cheats[Count - 1].top + cheats[Count - 1].Height;
end;

procedure t_cheat_list.addcheat(newhotkey, new_description, defeditvalue: string; has_edit: boolean);
begin
  setlength(cheats, length(cheats) + 1);
  cheats[length(cheats) - 1] := tcheat.Create(self);

  with cheats[length(cheats) - 1] do
  begin
    if assigned(self.onmousedown) then
    begin
      onmousedown := self.onmousedown;
      descriptionlabel.OnMouseDown := self.onmousedown;
      hotkeylabel.OnMouseDown := self.onmousedown;
      edit.OnMouseDown := self.onmousedown;
    end;

    cheat_nr := length(cheats) - 1;
    left := 10;
    top := 5 + cheat_nr * Height;
    hotkey := newhotkey;
    description := new_description;
    Haseditbox := has_edit;
    editvalue := defeditvalue;
    textcolor := self.ftextcolor;
    descriptionleft := self.fdescriptionleft;
    edit_left := self.feditleft;
    editwidth := self.feditwidth;
    activationcolor := self.activationcolor;
    has_checkbox := self.has_checkbox;
    beep_on_activate := f_beep_on_activate;
    parent := self;
  end;

  Inc(cheatcount);

  if autosize then
    Height := 6 + cheats[Count - 1].top + cheats[Count - 1].Height;

end;

constructor t_cheat_list.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  activationcolor := clred;
  Width := 100;
  Height := 50;
  ftextcolor := clwindowtext;
  fdescriptionleft := 100;
  edit_left := 210;
  editwidth := 50;

  fshowhotkeys := True;

  setlength(cheats, 0);

  f_beep_on_activate := True;

end;

destructor t_cheat_list.Destroy;
var
  i: integer;
begin
  for i := 0 to cheatcount - 1 do cheats[i].Free;
  inherited Destroy;
end;

function t_cheat_list.GetItem(i: integer): tcheat;
begin
  Result := nil;
  if i <= length(cheats) - 1 then
    Result := cheats[i];
end;

procedure t_cheat_list.deletelast;
begin

  Dec(cheatcount);
  cheats[cheatcount].Free;
  setlength(cheats, cheatcount);

  if autosize then
  begin
    if Count > 0 then
      Height := 6 + cheats[Count - 1].top + cheats[Count - 1].Height
    else
      Height := 1;
  end;
end;

procedure t_cheat_list.Clear;
var
  i: integer;
begin
  for i := 0 to cheatcount - 1 do cheats[i].Free;

  cheatcount := 0;
  setlength(cheats, 0);
end;

initialization
  registerclass(TCheat);
  registerclass(t_cheat_list);

end.
