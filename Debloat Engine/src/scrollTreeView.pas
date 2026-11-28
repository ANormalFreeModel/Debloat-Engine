unit scrollTreeView;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, StdCtrls, ExtCtrls, ComCtrls, lmessages, betterControls;

type

  th_scroll_event = procedure(Sender: TObject; scrolledleft, maxscrolledleft: integer) of object;

  TTreeView = class({$ifdef windows}betterControls.{$else}comctrls.{$endif}TTreeView)
  private
    f_on_h_scroll: th_scroll_event;
    f_on_v_scroll: TNotifyEvent;
  public
    procedure WMHScroll(var Msg: TLMScroll); message LM_HSCROLL;
    procedure WMVScroll(var Msg: TLMScroll); message LM_VSCROLL;
    procedure force_scrollbar_change;

  published
    property ScrolledLeft;
    property on_h_scroll: th_scroll_event read f_on_h_scroll write f_on_h_scroll;
    property on_v_scroll: TNotifyEvent read f_on_v_scroll write f_on_v_scroll;
    property Align;
    property Anchors;
    property AutoExpand;
    property BorderSpacing;

    property BackgroundColor;
    property BorderStyle;
    property BorderWidth;
    property Color;
    property Constraints;
    property DefaultItemHeight;
    property DragKind;
    property DragCursor;
    property DragMode;
    property Enabled;
    property ExpandSignType;
    property Font;
    property HideSelection;
    property HotTrack;
    property Images;
    property Indent;

    property ParentColor default False;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ReadOnly;
    property RightClickSelect;
    property RowSelect;
    property ScrollBars;
    property SelectionColor;
    property ShowButtons;
    property ShowHint;
    property ShowLines;
    property ShowRoot;
    property SortType;
    property StateImages;
    property TabOrder;
    property TabStop default True;
    property Tag;
    property ToolTips;
    property Visible;
    property OnAddition;
    property OnAdvancedCustomDraw;
    property OnAdvancedCustomDrawItem;
    property OnChange;
    property OnChanging;
    property OnClick;
    property OnCollapsed;
    property OnCollapsing;
    property OnCompare;
    property OnContextPopup;
    property OnCreateNodeClass;
    property OnCustomCreateItem;
    property OnCustomDraw;
    property OnCustomDrawItem;
    property OnDblClick;
    property OnDeletion;
    property OnDragDrop;
    property OnDragOver;
    property OnEdited;
    property OnEditing;

    property OnEndDrag;
    property OnEnter;
    property OnExit;
    property OnExpanded;
    property OnExpanding;
    property OnGetImageIndex;
    property OnGetSelectedIndex;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnSelectionChanged;
    property OnShowHint;

    property OnStartDrag;
    property OnUTF8KeyPress;
    property Options;
    property Items;
    property TreeLineColor;
    property TreeLinePenStyle;
    property ExpandSignColor;
    property MultiSelect;
    property MultiSelectStyle;
  end;

implementation

procedure TTreeview.force_scrollbar_change;
begin
  GetMaxScrollLeft;
end;

procedure TTreeview.WMVScroll(var Msg: TLMScroll);
begin
  inherited WMVScroll(msg);

  if assigned(f_on_v_scroll) then
    f_on_v_scroll(self);
end;

procedure TTreeview.WMHScroll(var Msg: TLMScroll);
begin
  inherited WMHScroll(msg);

  if assigned(f_on_h_scroll) then
    f_on_h_scroll(self, self.ScrolledLeft, self.GetMaxScrollLeft);
end;

end.
