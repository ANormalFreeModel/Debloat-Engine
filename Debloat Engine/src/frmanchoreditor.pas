unit frmAnchorEditor;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, Buttons, Spin, DPIHelper, propedits, betterControls;

type

  t_anchor_editor = class(TForm)
    cb_bottom_anchor_enabled: TCheckBox;
    cb_bottom_side_control: TComboBox;
    cb_left_anchor_enabled: TCheckBox;
    cb_left_side_control: TComboBox;
    cb_right_anchor_enabled: TCheckBox;
    cb_right_side_control: TComboBox;
    cb_top_anchor_enabled: TCheckBox;
    cb_top_side_control: TComboBox;
    gb_right: TGroupBox;
    gb_top: TGroupBox;
    gb_bottom: TGroupBox;
    gb_left: TGroupBox;
    gb_border_space: TGroupBox;
    Label2: TLabel;
    Label3: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    se_top_borderspace: TSpinEdit;
    se_bottom_borderspace: TSpinEdit;
    se_right_borderspace: TSpinEdit;
    se_borderspace: TSpinEdit;
    sb_left_left: TSpeedButton;
    sb_left_center: TSpeedButton;
    sb_left_right: TSpeedButton;
    sb_right_left: TSpeedButton;
    sb_right_center: TSpeedButton;
    sb_right_right: TSpeedButton;
    sb_top_top: TSpeedButton;
    sb_top_center: TSpeedButton;
    sb_top_bottom: TSpeedButton;
    se_left_borderspace: TSpinEdit;
    sb_bottom_top: TSpeedButton;
    sb_bottom_center: TSpeedButton;
    sb_bottom_bottom: TSpeedButton;
    procedure cb_anchor_enabled_change(Sender: TObject);
    procedure cb_control_select(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure sb_anchor_side_click(Sender: TObject);
    procedure se_borderspace_change(Sender: TObject);
  private
    currentSelection: TControl;
    siblings: TStringList;
    updatecount: integer;
    procedure set_anchor_editor_state(state: boolean);
    procedure form_constrained_resize(Sender: TObject;
      var MinWidth, MinHeight, MaxWidth, MaxHeight: TConstraintSize);
  public
    procedure update_control_status;
    procedure setSelection(ASelection: TPersistentSelectionList);
    procedure OnObjectPropertyChanged(Sender: TObject);
  end;

var
  anchor_editor: t_anchor_editor;

implementation

uses Math;

procedure t_anchor_editor.set_anchor_editor_state(state: boolean);

  procedure setControlState(c: TWinControl; state: boolean);
  var
    i: integer;
  begin
    for i := 0 to c.ControlCount - 1 do
    begin
      if c.Controls[i] is TWinControl then
        setControlState(TWinControl(c.Controls[i]), state);

      c.Controls[i].Enabled := state;
    end;

    if c <> self then
      c.Enabled := state;
  end;

begin
  BeginFormUpdate;
  setControlState(self, state);
  EndFormUpdate;
end;

procedure t_anchor_editor.update_control_status;
var
  i: integer;
  p: TWincontrol;
begin
  Inc(updatecount);
  try
    p := currentSelection.Parent;

    if siblings = nil then
      siblings := TStringList.Create;

    siblings.Clear;
    siblings.AddObject('<nil>', nil);
    siblings.addObject(p.Name, p);
    for i := 0 to p.ControlCount - 1 do
    begin
      if (p.Controls[i] <> currentSelection) and (p.Controls[i].Name <> '') then
        siblings.AddObject(p.Controls[i].Name, p.Controls[i]);
    end;

    cb_left_side_control.Items := siblings;
    cb_top_side_control.Items := siblings;
    cb_right_side_control.Items := siblings;
    cb_bottom_side_control.Items := siblings;

    i := min(8, siblings.Count);
    cb_left_side_control.DropDownCount := i;
    cb_top_side_control.DropDownCount := i;
    cb_right_side_control.DropDownCount := i;
    cb_bottom_side_control.DropDownCount := i;

    case currentSelection.AnchorSideLeft.Side of
      asrLeft: sb_left_left.Down := True;
      asrCenter: sb_left_center.Down := True;
      asrRight: sb_left_right.Down := True;
    end;

    case currentSelection.AnchorSideTop.Side of
      asrTop: sb_top_top.Down := True;
      asrCenter: sb_top_center.Down := True;
      asrBottom: sb_top_bottom.Down := True;
    end;

    case currentSelection.AnchorSideRight.Side of
      asrLeft: sb_right_left.Down := True;
      asrCenter: sb_right_center.Down := True;
      asrRight: sb_right_right.Down := True;
    end;

    case currentSelection.AnchorSideBottom.Side of
      asrTop: sb_bottom_top.Down := True;
      asrCenter: sb_bottom_center.Down := True;
      asrBottom: sb_bottom_bottom.Down := True;
    end;

    if currentSelection.AnchorSideLeft.Control <> nil then
      cb_left_side_control.Text := currentSelection.AnchorSideLeft.Control.Name
    else
      cb_left_side_control.Text := '';

    if currentSelection.AnchorSideTop.Control <> nil then
      cb_top_side_control.Text := currentSelection.AnchorSideTop.Control.Name
    else
      cb_top_side_control.Text := '';

    if currentSelection.AnchorSideRight.Control <> nil then
      cb_right_side_control.Text := currentSelection.AnchorSideRight.Control.Name
    else
      cb_right_side_control.Text := '';

    if currentSelection.AnchorSideBottom.Control <> nil then
      cb_bottom_side_control.Text := currentSelection.AnchorSideBottom.Control.Name
    else
      cb_bottom_side_control.Text := '';

    cb_left_anchor_enabled.Checked := akLeft in currentSelection.Anchors;
    cb_top_anchor_enabled.Checked := akTop in currentSelection.Anchors;
    cb_right_anchor_enabled.Checked := akRight in currentSelection.Anchors;
    cb_bottom_anchor_enabled.Checked := akBottom in currentSelection.Anchors;

    se_left_borderspace.Value := currentSelection.BorderSpacing.Left;
    se_top_borderspace.Value := currentSelection.BorderSpacing.Top;
    se_right_borderspace.Value := currentSelection.BorderSpacing.Right;
    se_bottom_borderspace.Value := currentSelection.BorderSpacing.Bottom;
    se_borderspace.Value := currentSelection.BorderSpacing.Around;
  finally
    Dec(updatecount);
  end;

end;

procedure t_anchor_editor.setSelection(ASelection: TPersistentSelectionList);
begin
  currentSelection := nil;

  if ASelection.Count = 1 then
  begin
    if ASelection.Items[0] is tcontrol then
      currentSelection := tcontrol(ASelection.Items[0]);
  end;

  if (currentselection = nil) or (currentselection is TCustomForm) then
  begin
    currentSelection := nil;
    set_anchor_editor_state(False);
  end
  else
  begin
    set_anchor_editor_state(True);

    update_control_status;

  end;
end;

procedure t_anchor_editor.OnObjectPropertyChanged(Sender: TObject);
var
  pe: TPropertyEditor;
  i: integer;
begin
  if updatecount > 0 then exit;

  if Sender is TPropertyEditor then
  begin
    pe := TPropertyEditor(Sender);
    for i := 0 to pe.PropCount - 1 do
      if pe.GetComponent(i) = currentSelection then
      begin
        update_control_status;
        exit;
      end;
  end;
end;

procedure t_anchor_editor.FormCreate(Sender: TObject);
begin
  dpihelper.adjust_speed_button_size(sb_top_top);
  dpihelper.adjust_speed_button_size(sb_top_center);
  dpihelper.adjust_speed_button_size(sb_top_bottom);

  dpihelper.adjust_speed_button_size(sb_left_left);
  dpihelper.adjust_speed_button_size(sb_left_center);
  dpihelper.adjust_speed_button_size(sb_left_right);

  dpihelper.adjust_speed_button_size(sb_bottom_top);
  dpihelper.adjust_speed_button_size(sb_bottom_center);
  dpihelper.adjust_speed_button_size(sb_bottom_bottom);

  dpihelper.adjust_speed_button_size(sb_right_left);
  dpihelper.adjust_speed_button_size(sb_right_center);
  dpihelper.adjust_speed_button_size(sb_right_right);

  set_anchor_editor_state(False);
end;

procedure t_anchor_editor.sb_anchor_side_click(Sender: TObject);
var
  ak: TAnchorKind;
  sideref: TAnchorSideReference;
begin
  if updatecount = 0 then
  begin
    if (currentSelection <> nil) and (Sender is TControl) then
    begin
      case tcontrol(Sender).parent.Tag of
        0: ak := akleft;
        1: ak := aktop;
        2: ak := akRight;
        3: ak := akBottom;
      end;

      case tcontrol(Sender).tag of
        0: sideref := asrTop;
        1: sideref := asrCenter;
        2: sideref := asrBottom;
      end;
      currentSelection.AnchorSide[ak].Side := sideref;
      ;
    end;

    GlobalDesignHook.Modified(currentSelection, 'AnchorSide');
  end;
end;

procedure t_anchor_editor.cb_anchor_enabled_change(Sender: TObject);
begin
  if updatecount = 0 then
  begin
    if (currentSelection <> nil) and (Sender is TControl) then
    begin
      case tcontrol(Sender).tag of
        0: if cb_left_anchor_enabled.Checked then
            currentSelection.Anchors := currentSelection.Anchors + [akLeft]
          else
            currentSelection.Anchors := currentSelection.Anchors - [akLeft];
        1: if cb_top_anchor_enabled.Checked then
            currentSelection.Anchors := currentSelection.Anchors + [akTop]
          else
            currentSelection.Anchors := currentSelection.Anchors - [akTop];
        2: if cb_right_anchor_enabled.Checked then
            currentSelection.Anchors := currentSelection.Anchors + [akRight]
          else
            currentSelection.Anchors := currentSelection.Anchors - [akRight];
        3: if cb_bottom_anchor_enabled.Checked then
            currentSelection.Anchors := currentSelection.Anchors + [akBottom]
          else
            currentSelection.Anchors := currentSelection.Anchors - [akBottom];
      end;
    end;
    GlobalDesignHook.Modified(currentSelection, 'Anchors');
  end;
end;

procedure t_anchor_editor.se_borderspace_change(Sender: TObject);
begin
  if updatecount = 0 then
  begin
    if (currentSelection <> nil) and (Sender is TControl) then
    begin
      case tcontrol(Sender).tag of
        0: currentSelection.BorderSpacing.Left := tspinedit(Sender).Value;
        1: currentSelection.BorderSpacing.Top := tspinedit(Sender).Value;
        2: currentSelection.BorderSpacing.Right := tspinedit(Sender).Value;
        3: currentSelection.BorderSpacing.Bottom := tspinedit(Sender).Value;
        4: currentSelection.BorderSpacing.Around := tspinedit(Sender).Value;
      end;
    end;
    GlobalDesignHook.Modified(currentSelection, 'BorderSpacing');
  end;
end;

procedure t_anchor_editor.cb_control_select(Sender: TObject);
var
  c: TComboBox;
  control: tcontrol;
  ak: TAnchorKind;
begin
  if updatecount = 0 then
  begin
    if (currentSelection <> nil) and (Sender is TComboBox) then
    begin
      c := TComboBox(Sender);
      if c.ItemIndex <> -1 then
      begin
        control := tcontrol(c.Items.Objects[c.ItemIndex]);

        case c.Tag of
          0: ak := akleft;
          1: ak := aktop;
          2: ak := akRight;
          3: ak := akBottom;
        end;

        currentSelection.AnchorSide[ak].Control := control;

        if control = nil then
        begin
          c.OnSelect := nil;
          c.Text := '';
          c.OnSelect := @cb_control_select;
        end;
      end;
    end;
    GlobalDesignHook.Modified(currentSelection, 'AnchorSide');

  end;
end;

procedure t_anchor_editor.form_constrained_resize(Sender: TObject;
  var MinWidth, MinHeight, MaxWidth, MaxHeight: TConstraintSize);
var
  w: integer;
begin
  w := (clientwidth - gb_border_space.Width - 16) div 2;

  gb_left.Width := w;
  gb_right.Width := w;
  gb_top.Width := w;
  gb_bottom.Width := w;
end;

procedure t_anchor_editor.FormShow(Sender: TObject);
var
  a, b, c, d: TConstraintSize;
  i: integer;
begin
  autosize := False;

  i := canvas.TextWidth('XXXXXX');
  se_left_borderspace.Width := i;
  se_top_borderspace.Width := i;
  se_right_borderspace.Width := i;
  se_bottom_borderspace.Width := i;
  se_borderspace.Width := i;

  gb_left.autosize := False;
  gb_right.autosize := False;
  gb_top.autosize := False;
  gb_bottom.autosize := False;
  cb_left_side_control.Anchors := cb_top_side_control.Anchors + [akRight];
  cb_top_side_control.Anchors := cb_top_side_control.Anchors + [akRight];
  cb_right_side_control.Anchors := cb_top_side_control.Anchors + [akRight];
  cb_bottom_side_control.Anchors := cb_top_side_control.Anchors + [akRight];

  if gb_left.Width < gb_border_space.Width then
    gb_left.Width := gb_border_space.Width;

  if gb_top.Width < gb_border_space.Width then
    gb_top.Width := gb_border_space.Width;

  if gb_right.Width < gb_border_space.Width then
    gb_right.Width := gb_border_space.Width;

  if gb_bottom.Width < gb_border_space.Width then
    gb_bottom.Width := gb_border_space.Width;

  form_constrained_resize(nil, a, b, c, d);
  Constraints.MinWidth := gb_right.left + gb_right.Width + 8;
  Constraints.MinHeight := Height + 2;

  OnConstrainedResize := @form_constrained_resize;

end;

initialization
  {$I frmAnchorEditor.lrs}

end.
