unit frmFoundlistPreferencesUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ColorBox, ComCtrls, ExtCtrls, Math, betterControls;

type

  tfrm_foundlist_preferences = class(TForm)
    btnOK: TButton;
    btnCancel: TButton;
    btn_font: TButton;
    cb_compare_to: TColorBox;
    cb_static: TColorBox;
    cb_dynamic: TColorBox;
    cb_background: TColorBox;
    cb_normal: TColorBox;
    cb_changed: TColorBox;
    cb_show_static_as_static: TCheckBox;
    cb_use_this_font_size: TCheckBox;
    font_dialog1: TFontDialog;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    ListView1: TListView;
    Panel1: TPanel;
    Panel2: TPanel;
    pnl_changed: TPanel;
    pnl_dynamic: TPanel;
    pnl_example: TPanel;
    pnl_normal: TPanel;
    pnl_static: TPanel;
    procedure btn_font_click(Sender: TObject);
    procedure DisplayChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure list_view1_custom_draw_item(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: boolean);
    procedure list_view1_custom_draw_sub_item(Sender: TCustomListView;
      Item: TListItem; SubItem: integer; State: TCustomDrawState; var DefaultDraw: boolean);
  private
    procedure updatescreen;

    function get_normal_value_color: TColor;
    procedure set_normal_value_color(c: TColor);
    function get_changed_value_color: TColor;
    procedure set_changed_value_color(c: TColor);
    function get_static_color: TColor;
    procedure set_static_color(c: TColor);
    function get_dynamic_color: TColor;
    procedure set_dynamic_color(c: TColor);
    function getBackgroundColor: TColor;
    procedure setBackgroundColor(c: TColor);
    function get_compare_to_header_color: TColor;
    procedure set_compare_to_header_color(c: TColor);
    function getFont: TFont;
    procedure setFont(f: TFont);
    function get_show_static_as_static: boolean;
    procedure set_show_static_as_static(state: boolean);
    function get_use_this_font_size: boolean;
    procedure set_use_this_font_size(state: boolean);
  public
    property normal_value_color: TColor read get_normal_value_color write set_normal_value_color;
    property changed_value_color: TColor read get_changed_value_color
      write set_changed_value_color;
    property StaticColor: TColor read get_static_color write set_static_color;
    property dynamic_color: TColor read get_dynamic_color write set_dynamic_color;
    property BackgroundColor: TColor read getBackgroundColor write setBackgroundColor;
    property Font: TFont read getFont write setFont;
    property show_static_as_static: boolean read get_show_static_as_static
      write set_show_static_as_static;
    property use_this_font_size: boolean read get_use_this_font_size write set_use_this_font_size;
    property compare_to_header_color: TColor read get_compare_to_header_color
      write set_compare_to_header_color;
  end;

implementation

procedure tfrm_foundlist_preferences.updatescreen;
begin
  autosize := False;
  BeginUpdateBounds;
  listview1.Width := listview1.Column[0].Width + listview1.Column[1].Width;
  EndUpdateBounds;
  autosize := True;
end;

function tfrm_foundlist_preferences.get_normal_value_color: TColor;
begin
  Result := cb_normal.selected;
end;

procedure tfrm_foundlist_preferences.set_normal_value_color(c: TColor);
begin
  cb_normal.selected := c;
end;

function tfrm_foundlist_preferences.get_changed_value_color: TColor;
begin
  Result := cb_changed.selected;
end;

procedure tfrm_foundlist_preferences.set_changed_value_color(c: TColor);
begin
  cb_changed.selected := c;
end;

function tfrm_foundlist_preferences.get_static_color: TColor;
begin
  Result := cb_static.selected;
end;

procedure tfrm_foundlist_preferences.set_static_color(c: TColor);
begin
  cb_static.selected := c;
end;

function tfrm_foundlist_preferences.get_dynamic_color: TColor;
begin
  Result := cb_dynamic.selected;
end;

procedure tfrm_foundlist_preferences.set_dynamic_color(c: TColor);
begin
  cb_dynamic.selected := c;

end;

function tfrm_foundlist_preferences.getBackgroundColor: TColor;
begin
  Result := cb_background.selected;
end;

procedure tfrm_foundlist_preferences.setBackgroundColor(c: TColor);
begin
  cb_background.selected := c;
  listview1.Color := c;
end;

function tfrm_foundlist_preferences.get_compare_to_header_color: TColor;
begin
  Result := cb_compare_to.Selected;
end;

procedure tfrm_foundlist_preferences.set_compare_to_header_color(c: TColor);
begin
  cb_compare_to.Selected := c;
end;

function tfrm_foundlist_preferences.getFont: TFont;
begin
  Result := font_dialog1.Font;
end;

procedure tfrm_foundlist_preferences.setFont(f: TFont);
begin
  font_dialog1.font.Assign(f);
  listview1.font.Assign(f);
end;

function tfrm_foundlist_preferences.get_show_static_as_static: boolean;
begin
  Result := cb_show_static_as_static.Checked;
end;

procedure tfrm_foundlist_preferences.set_show_static_as_static(state: boolean);
begin
  cb_show_static_as_static.Checked := state;
end;

function tfrm_foundlist_preferences.get_use_this_font_size: boolean;
begin
  Result := cb_use_this_font_size.Checked;
end;

procedure tfrm_foundlist_preferences.set_use_this_font_size(state: boolean);
begin
  cb_use_this_font_size.Checked := state;
end;

procedure tfrm_foundlist_preferences.FormShow(Sender: TObject);
var
  nw: integer;
begin

  cb_normal.ItemHeight := max(cb_normal.canvas.TextHeight('QqJjWwSs') + 3,
    canvas.TextHeight('QqJjWwSs') + 3);
  nw := max(cb_normal.canvas.TextWidth('       XXXXXXXXXXXXXXXXXX'),
    canvas.TextWidth('       XXXXXXXXXXXXXXXXXX'));
  if nw < label4.Width then
    nw := label4.Width;

  cb_normal.Width := nw;

  cb_changed.ItemHeight := cb_normal.ItemHeight;
  cb_changed.Width := cb_normal.Width;

  cb_static.ItemHeight := cb_normal.ItemHeight;
  cb_static.Width := cb_normal.Width;

  cb_dynamic.ItemHeight := cb_normal.ItemHeight;
  cb_dynamic.Width := cb_normal.Width;

  cb_background.ItemHeight := cb_normal.ItemHeight;
  cb_compare_to.ItemHeight := cb_normal.ItemHeight;

  updateScreen;
end;

procedure tfrm_foundlist_preferences.DisplayChange(Sender: TObject);
begin
  listview1.Color := cb_background.selected;
  listview1.Repaint;
end;

procedure tfrm_foundlist_preferences.FormCreate(Sender: TObject);
begin

end;

procedure tfrm_foundlist_preferences.btn_font_click(Sender: TObject);
begin
  if font_dialog1.Execute then
  begin
    listview1.font.Assign(font_dialog1.Font);
    DisplayChange(Sender);

    listview1.Columns[0].AutoSize := False;
    listview1.Columns[0].AutoSize := True;
    listview1.Columns[1].AutoSize := False;
    listview1.Columns[1].AutoSize := True;
    updatescreen;
  end;
end;

procedure tfrm_foundlist_preferences.list_view1_custom_draw_item(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
begin
  if item.index = 0 then
    listview1.Canvas.Font.Color := StaticColor
  else
    listview1.Canvas.Font.Color := dynamic_color;
end;

procedure tfrm_foundlist_preferences.list_view1_custom_draw_sub_item(Sender: TCustomListView;
  Item: TListItem; SubItem: integer; State: TCustomDrawState; var DefaultDraw: boolean);
begin
  if item.index = 1 then
  begin
    Sender.Canvas.Font.color := changed_value_color;
    Sender.canvas.font.Style := Sender.canvas.font.Style + [fsBold];
    Sender.canvas.Refresh;
  end
  else
  begin
    Sender.Canvas.Font.color := normal_value_color;
  end;
end;

initialization
  {$I frmFoundlistPreferencesunit.lrs}

end.
