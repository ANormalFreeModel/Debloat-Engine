unit tablist;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, Graphics, Math;

type
  t_tab_change_event = procedure(Sender: TObject; oldselection: integer) of object;
  t_tab_create_destroy_event = procedure(Sender: TObject; tabIndex: integer) of object;

  t_tablist = class;

  t_control_with_arrows = class(TCustomControl)
  private
    tablist: t_tablist;
  protected
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
  public
    left_arrow_active: boolean;
    right_arrow_active: boolean;
    arrowWidth: integer;
    procedure Paint; override;
  end;

  t_tablist = class(TCustomControl)
  private
    fTabs: TStringList;
    fmintabWidth: integer;
    fselected_tab: integer;
    f_on_tab_change: t_tab_change_event;
    f_on_tab_create: t_tab_create_destroy_event;
    f_on_tab_destroy: t_tab_create_destroy_event;

    offset: integer;
    control_with_arrows: t_control_with_arrows;

    function getTabWidth(i: integer): integer;
    function get_tab_x_pos(i: integer): integer;

    procedure set_selected_tab(i: integer);
    function get_tab_data(i: integer): pointer;
    procedure set_tab_data(i: integer; p: pointer);
    function getCount: integer;
    function get_tab_text(i: integer): string;
    procedure setTabText(i: integer; s: string);

    procedure set_current_tab_data(Data: pointer);
    function get_current_tab_data: pointer;

  protected
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
  public
    function AddTab(t: string): integer;
    function get_tab_index_at(x, y: integer): integer;
    procedure RemoveTab(i: integer);
    procedure move_tab_left(i: integer);
    procedure move_tab_right(i: integer);
    procedure go_left();
    procedure go_right();
    procedure Paint; override;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    property TabData[Index: integer]: pointer read get_tab_data write set_tab_data;
    property current_tab_data: pointer read get_current_tab_data write set_current_tab_data;
  published
    property MinTabWidth: integer read fMinTabWidth write fMinTabWidth;
    property selected_tab: integer read fselected_tab write set_selected_tab;
    property TabText[Index: integer]: string read get_tab_text write setTabText;
    property Count: integer read getCount;
    property on_tab_change: t_tab_change_event read f_on_tab_change write f_on_tab_change;
    property on_tab_create: t_tab_create_destroy_event read f_on_tab_create write f_on_tab_create;
    property on_tab_destroy: t_tab_create_destroy_event
      read f_on_tab_destroy write f_on_tab_destroy;
  end;

implementation

uses betterControls;

function t_tablist.get_tab_text(i: integer): string;
begin
  Result := fTabs[i];
end;

procedure t_tablist.setTabText(i: integer; s: string);
begin
  fTabs[i] := s;
  invalidate;
  repaint;
end;

function t_tablist.getCount: integer;
begin
  Result := fTabs.Count;
end;

function t_tablist.get_tab_data(i: integer): pointer;
begin
  Result := nil;
  if (i < 0) or (i >= fTabs.Count) then
  begin
    exit;
  end;

  Result := ftabs.Objects[i];
end;

procedure t_tablist.set_tab_data(i: integer; p: pointer);
begin
  if (i < 0) or (i >= fTabs.Count) then
  begin
    exit;
  end;

  ftabs.Objects[i] := p;
end;

procedure t_tablist.set_current_tab_data(Data: pointer);
begin
  set_tab_data(fselected_tab, Data);
end;

function t_tablist.get_current_tab_data: pointer;
begin
  Result := get_tab_data(fselected_tab);
end;

procedure t_tablist.set_selected_tab(i: integer);
var
  old: integer;
begin
  if fselected_tab >= Count then raise Exception.Create('Tablist: Invalid tab selected');

  old := fselected_tab;
  fselected_tab := i;

  invalidate;
  repaint;

  if (old <> fselected_tab) and (assigned(f_on_tab_change)) then
    f_on_tab_change(self, old);
end;

function t_tablist.get_tab_x_pos(i: integer): integer;
var
  j: integer;
begin
  Result := 0;
  for j := 0 to i - 1 do
    Inc(Result, getTabWidth(j));
end;

function t_tablist.get_tab_index_at(x, y: integer): integer;
var
  i: integer;
  startx, stopx: integer;
begin
  Result := -1;

  startx := 0;

  for i := offset to fTabs.Count - 1 do
  begin
    stopx := startx + getTabWidth(i);

    if InRange(x, startx, stopx) then exit(i);

    startx := stopx;
  end;
end;

procedure t_tablist.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  i: integer;
begin
  if not Enabled then exit;

  i := get_tab_index_at(x, y);
  if i <> -1 then
    selected_tab := i;

  inherited MouseDown(button, shift, x, y);
end;

procedure t_tablist.move_tab_left(i: integer);
var
  currenttab: pointer;
begin
  if i > 0 then
  begin
    if fselected_tab = i then
      fselected_tab := i - 1
    else
    if fselected_tab = i - 1 then
      fselected_tab := i;

    fTabs.Move(i, i - 1);

    invalidate;
    repaint;
  end;

end;

procedure t_tablist.move_tab_right(i: integer);
begin
  if i < ftabs.Count - 1 then
  begin
    if fselected_tab = i then
      fselected_tab := i + 1
    else
    if fselected_tab = i + 1 then
      fselected_tab := i;

    fTabs.Move(i, i + 1);

    invalidate;
    repaint;
  end;

end;

procedure t_tablist.RemoveTab(i: integer);
var
  j: integer;
begin
  if assigned(f_on_tab_destroy) then
    f_on_tab_destroy(self, i);

  ftabs.Delete(i);

  if fselected_tab = i then
    fselected_tab := -1
  else
  begin
    if fselected_tab > i then
      fselected_tab := fselected_tab - 1;
  end;

  invalidate;
  repaint;
end;

function t_tablist.AddTab(t: string): integer;
begin
  fTabs.Add(t.QuotedString(' '));
  Result := ftabs.Count - 1;

  if assigned(f_on_tab_create) then
    f_on_tab_create(self, Result);

  invalidate;
  repaint;
end;

function t_tablist.GetTabWidth(i: integer): integer;
begin
  Result := max(fmintabWidth, canvas.GetTextWidth(fTabs[i]) + 8);
end;

procedure t_tablist.Paint;
var
  i, j: integer;
  gradientColor: Tcolor;
  oldstyle: TBrushStyle;

  tabwidth: integer;

  lastx: integer;

  selectedx: integer;

  gradientStart: TColor;
begin
  inherited Paint;

  selectedx := 0;
  lastx := 0;

  if should_apps_use_dark_mode then
    gradientStart := $222222
  else
    gradientStart := $ffffff;

  canvas.brush.color := color;
  canvas.pen.color := color;
  canvas.brush.style := bsSolid;
  canvas.FillRect(ClientRect);

  for j := offset to fTabs.Count - 1 do
  begin
    i := j - offset;
    tabwidth := GetTabWidth(j);

    if j = fselected_tab then
    begin
      selectedx := lastx;
      gradientColor := color;
    end
    else
    begin
      if should_apps_use_dark_mode then
        gradientColor := $444444
      else
        gradientColor := $d0d0d0;
    end;

    if should_apps_use_dark_mode then
      Canvas.Pen.Color := $505050
    else
      Canvas.Pen.Color := $a0a0a0;
    canvas.Rectangle(lastx, 0, lastx + tabWidth, Height);
    Canvas.GradientFill(rect(lastx + 1, 1, lastx + tabwidth - 1, Height - 1), gradientStart, gradientColor,
      gdVertical);

    oldstyle := canvas.Brush.Style;

    canvas.Brush.Style := bsClear;
    Canvas.TextRect(rect(lastx, 0, lastx + tabWidth, Height), lastx +
      ((tabwidth div 2) - (canvas.TextWidth(ftabs[j]) div 2)), (Height div 2) -
      (canvas.TextHeight(ftabs[j]) div 2), fTabs[j]);
    canvas.Brush.Style := OldStyle;

    Inc(lastx, tabwidth);
  end;

  if should_apps_use_dark_mode then
    canvas.Pen.Color := $303030
  else
    canvas.Pen.Color := $808080;
  canvas.Line(0, Height - 1, Width, Height - 1);

  canvas.Pen.Color := color;
  if fselected_tab >= offset then
    Canvas.Line(selectedx, Height - 1, selectedx + getTabWidth(fselected_tab), Height - 1);

  if (offset > 0) or (lastx > Width) then
  begin

    if control_with_arrows.Parent <> self.Parent then
    begin
      control_with_arrows.Parent := self.Parent;
      control_with_arrows.arrowWidth := (Height div 6) * 5;
      control_with_arrows.Width := control_with_arrows.arrowWidth * 2 + 2;
      control_with_arrows.Height := Height;

      if self.Top < Height then
      begin
        control_with_arrows.AnchorSideBottom.Side := asrBottom;
        control_with_arrows.BorderSpacing.Right := 0;
      end;

      control_with_arrows.Invalidate;
    end;

    control_with_arrows.Visible := True;

    if lastx > Width then
      control_with_arrows.right_arrow_active := True
    else
      control_with_arrows.right_arrow_active := False;

    if (offset > 0) then
      control_with_arrows.left_arrow_active := True
    else
      control_with_arrows.left_arrow_active := False;

    control_with_arrows.Repaint;

  end
  else
    control_with_arrows.Visible := False;
end;

procedure t_tablist.go_left();
var
  i: integer;
begin

  i := ftabs.Count - 1;

  if get_tab_x_pos(i - offset) + getTabWidth(i) > Width then
    Inc(offset);

  Repaint;
end;

procedure t_tablist.go_right();
begin
  if offset > 0 then
    Dec(offset);

  Repaint;
end;

constructor t_tablist.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  fselected_tab := 0;
  fTabs := TStringList.Create;
  fMinTabWidth := 80;

  control_with_arrows := t_control_with_arrows.Create(self);
  control_with_arrows.Visible := False;
  control_with_arrows.tablist := self;
  control_with_arrows.Anchors := [akBottom, akRight];
  control_with_arrows.AnchorSideBottom.Control := Self;
  control_with_arrows.AnchorSideBottom.Side := asrTop;
  control_with_arrows.AnchorSideRight.Control := Self;
  control_with_arrows.AnchorSideRight.Side := asrRight;
  control_with_arrows.BorderSpacing.Right := 10;

end;

destructor t_tablist.Destroy;
begin
  if fTabs <> nil then
    ftabs.Free;

  inherited Destroy;
end;

procedure t_control_with_arrows.Paint;
begin
  inherited Paint;

  if right_arrow_active then
  begin
    canvas.Pen.Color := clred;
    canvas.Brush.color := clblue;
  end
  else
  begin
    Canvas.pen.color := clInactiveBorder;
    Canvas.brush.color := clInactiveCaption;
  end;
  canvas.Polygon([point(Width - arrowWidth, 2), point(Width - arrowWidth, Height - 2),
    point(Width - 1, (Height div 2))]);

  if left_arrow_active then
  begin
    canvas.Pen.Color := clred;
    canvas.Brush.color := clblue;
  end
  else
  begin
    Canvas.pen.color := clInactiveBorder;
    Canvas.brush.color := clInactiveCaption;
  end;
  canvas.Polygon([point(Width - (arrowWidth + 2), 2), point(Width - (arrowWidth + 2), Height - 2),
    point(Width - (arrowWidth * 2 + 2), (Height div 2))]);

  canvas.Pen.Color := $808080;
  canvas.Line(0, Height - 1, 0, 1);
  canvas.LineTo(Width - 1, 1);
  canvas.LineTo(Width - 1, Height - 1);
end;

procedure t_control_with_arrows.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin

  if x > Width - arrowWidth - 1 then
    tablist.go_left()
  else
    tablist.go_right();
end;

end.
