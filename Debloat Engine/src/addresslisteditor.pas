unit AddresslistEditor;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLIntf, LMEssages, messages,
{$endif}

  {$ifdef windows}
  windows,
{$endif}
  Classes, SysUtils, ComCtrls, Controls, StdCtrls, MemoryRecordUnit,
  Graphics, LCLType, betterControls;

type
  t_address_list_editor = class(TCustomEdit)
  private
    f_on_editor_close: TNotifyEvent;
    fOnDoubleClick: TNotifyEvent;
    fmemrec: t_memory_record;
    edited: boolean;

    starttime: dword;
    canselect: boolean;
  protected
    procedure DoClose;
    procedure DblClick; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure KeyDown(var Key: word; Shift: TShiftState); override;
    procedure TextChanged; override;
    procedure DoExit; override;

    procedure SetSelStart(Val: integer); override;
    procedure SetSelLength(Val: integer); override;
  public
    procedure UpdatePosition(left: integer);
    constructor Create(owner: TTreeView; memrec: t_memory_record; left: integer); overload;
    destructor Destroy; override;
  published
    property memrec: t_memory_record read fmemrec;
    property on_editor_close: TNotifyEvent read f_on_editor_close write f_on_editor_close;
    property OnDblClick;
  end;

implementation

uses addresslist;

procedure t_address_list_editor.SetSelStart(Val: integer);
begin
  if canselect then
    inherited;
end;

procedure t_address_list_editor.SetSelLength(Val: integer);
begin
  if canselect then
    inherited;
end;

procedure t_address_list_editor.DblClick;
begin
  edited := False;
  DoClose;
  inherited DblClick;
end;

procedure t_address_list_editor.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
end;

procedure t_address_list_editor.DoClose;
begin
  Visible := False;
  memrec.endEdit;

  if assigned(f_on_editor_close) then
    f_on_editor_close(self);
end;

procedure t_address_list_editor.KeyDown(var Key: word; Shift: TShiftState);
begin
  case key of
    VK_ESCAPE:
    begin
      edited := False;
      DoClose;
    end;

    VK_RETURN:
    begin
      edited := True;
      DoExit;
    end;

    VK_UP:
    begin
      DoExit;

      SendMessage(TTreeView(Owner).Handle, WM_KEYDOWN, VK_UP, 0);

      TAddresslist(TTreeview(owner).Owner).do_value_change;
    end;

    VK_DOWN:
    begin
      DoExit;

      SendMessage(TTreeView(Owner).Handle, WM_KEYDOWN, VK_DOWN, 0);
      TAddresslist(TTreeview(owner).Owner).do_value_change;
    end;

    else
      inherited KeyDown(Key, Shift);
  end;

end;

procedure t_address_list_editor.TextChanged;
begin
  edited := True;
  inherited TextChanged;
end;

procedure t_address_list_editor.DoExit;
begin
  if edited then
  begin
    try
      memrec.Value := Text;
      edited := False;
    except
      beep;
    end;

    DoClose;
  end
  else
    inherited DoExit;
end;

procedure t_address_list_editor.UpdatePosition(left: integer);
var
  dr: Trect;
begin
  dr := memrec.treenode.DisplayRect(True);
  self.Height := dr.Bottom - dr.top;
  self.top := dr.top;

  dr := memrec.treenode.DisplayRect(False);
  self.Width := dr.Right - left;
end;

destructor t_address_list_editor.Destroy;
begin
  memrec.endEdit;
  inherited Destroy;
end;

constructor t_address_list_editor.Create(owner: TTreeView; memrec: t_memory_record; left: integer);
var
  pt: TPoint;
  i: integer;
begin
  fmemrec := memrec;
  memrec.beginEdit;

  inherited Create(owner);

  self.autosize := False;
  self.BorderStyle := bsNone;
  self.Left := left;

  self.color := clHighlight;
  self.Text := memrec.Value;

  self.font := owner.Font;
  self.Font.Color := clred;

  updateposition(left);

  self.parent := owner;
  {$ifdef windows}
  SendMessage(Handle, EM_SETMARGINS, EC_LEFTMARGIN, 0);
{$endif}

  self.SetFocus;

  starttime := GetTickCount;

  if ((GetKeyState(VK_RETURN) shr 15) and 1) = 1 then
  begin
    canselect := True;
    self.SelectAll;
    canselect := False;
  end
  else
  begin
    pt := self.ScreenToClient(mouse.cursorpos);

    pt.x := owner.Canvas.TextFitInfo(Text, pt.x);
    pt.y := 0;

    self.SetCaretPos(pt);
  end;

end;

end.
