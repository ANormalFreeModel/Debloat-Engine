unit newListView;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, ComCtrls, Controls, Messages, lmessages, Graphics,
  CommCtrl;

type
  t_new_list_view = class(ComCtrls.TListView)
  private
    f_default_background_color: COLORREF;
    fDefaultTextColor: COLORREF;
    procedure setViewStyle(style: TViewStyle);
    function get_view_style: TViewStyle;
    procedure pp(var msg: TMessage); message WM_NOTIFY;
  protected
    procedure ChildHandlesCreated; override;
    function CustomDraw(const ARect: TRect; AStage: TCustomDrawStage): boolean; override;
    function CustomDrawItem(AItem: TListItem; AState: TCustomDrawState;
      AStage: TCustomDrawStage): boolean; override;
    function CustomDrawSubItem(AItem: TListItem; ASubItem: integer;
      AState: TCustomDrawState; AStage: TCustomDrawStage): boolean; override;

    procedure SetParent(NewParent: TWinControl); override;
  public
  published
    property ViewStyle: TViewStyle read get_view_style write setViewStyle;
  end;

implementation

uses betterControls;

procedure t_new_list_view.SetParent(NewParent: TWinControl);
var
  h: tHandle;
begin
  inherited SetParent(newparent);

  if (parent <> nil) and (viewstyle = vsReport) and (not (csReadingState in ControlState)) then
  begin
    h := ListView_GetHeader(handle);
    if (h <> 0) and (h <> INVALID_HANDLE_VALUE) then
    begin
      allow_dark_mode_for_window(h, 1);
      SetWindowTheme(h, 'ItemsView', nil);
    end;
  end;

end;

procedure t_new_list_view.setViewStyle(style: TViewStyle);
var
  h: THandle;
  olds: TViewstyle;

  cs: Tcontrolstate;
begin
  olds := viewstyle;
  inherited ViewStyle := style;

  if should_apps_use_dark_mode() then
  begin
    cs := ControlState;

    if (parent <> nil) and (olds <> style) and (style = vsReport) and (not (csReadingState in cs)) then
    begin
      h := ListView_GetHeader(handle);
      if (h <> 0) and (h <> INVALID_HANDLE_VALUE) then
      begin
        allow_dark_mode_for_window(h, 1);
        SetWindowTheme(h, 'ItemsView', nil);
      end;
    end;
  end;
end;

function t_new_list_view.get_view_style: TViewStyle;
begin
  Result := inherited ViewStyle;
end;

function t_new_list_view.CustomDraw(const ARect: TRect; AStage: TCustomDrawStage): boolean;
begin
  if should_apps_use_dark_mode then Canvas.Brush.style := bsClear;
  Result := inherited customdraw(ARect, AStage);
end;

function t_new_list_view.CustomDrawItem(AItem: TListItem; AState: TCustomDrawState;
  AStage: TCustomDrawStage): boolean;
begin
  if should_apps_use_dark_mode then Canvas.Brush.style := bsClear;
  Result := inherited CustomDrawItem(AItem, AState, AStage);
end;

function t_new_list_view.CustomDrawSubItem(AItem: TListItem; ASubItem: integer;
  AState: TCustomDrawState; AStage: TCustomDrawStage): boolean;
begin
  if should_apps_use_dark_mode then Canvas.Brush.style := bsClear;
  Result := inherited CustomDrawSubItem(AItem, ASubItem, AState, AStage);
end;

procedure t_new_list_view.ChildHandlesCreated;
var
  theme: THandle;
  h: thandle;
begin
  inherited ChildHandlesCreated;

  if should_apps_use_dark_mode then
  begin
    if parent <> nil then
    begin
      allow_dark_mode_for_window(handle, 1);
      SetWindowTheme(handle, 'Explorer', nil);

      theme := OpenThemeData(0, 'ItemsView');

      if theme <> 0 then
      begin
        GetThemeColor(theme, 0, 0, TMT_TEXTCOLOR, fDefaultTextColor);
        GetThemeColor(theme, 0, 0, TMT_FILLCOLOR, f_default_background_color);
        CloseThemeData(theme);
      end
      else
        fDefaultTextColor := font.color;

      Font.color := fDefaultTextColor;
      Color := f_default_background_color;

      h := ListView_GetHeader(handle);
      if (h <> 0) and (h <> INVALID_HANDLE_VALUE) then
      begin
        allow_dark_mode_for_window(h, 1);
        SetWindowTheme(h, 'ItemsView', nil);
      end;

    end;

  end;
end;

procedure t_new_list_view.pp(var msg: TMessage);
var
  p1: LPNMHDR;
  p2: LPNMCUSTOMDRAW;
  columnid: integer;
  c: tcolor;
begin

  p1 := LPNMHDR(msg.lparam);
  if p1^.code = UINT(NM_CUSTOMDRAW) then
  begin
    p2 := LPNMCUSTOMDRAW(msg.lParam);

    case p2^.dwDrawStage of
      CDDS_PREPAINT: msg.Result := CDRF_NOTIFYITEMDRAW;
      CDDS_ITEMPREPAINT:
      begin
        msg.Result := CDRF_DODEFAULT;
        columnid := p2^.dwItemSpec;

        if (columnid >= 0) and (columnid < columncount) and (column[columnid].tag <> 0) then
          c := column[columnid].tag
        else
          c := clWindowtext;

        SetTextColor(p2^.hdc, c);
      end;
    end;
  end;

end;

end.
