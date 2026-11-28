unit ScrollBoxEx;

{$mode delphi}

interface

uses
  Classes, SysUtils, lmessages, Forms, Messages, betterControls;

type
  TScrollBox = class({$ifdef windows}betterControls.{$else}Forms.{$endif}TScrollbox)
  private
    procedure WMVScroll(var Msg: TMessage); message WM_VSCROLL;
  public
    on_v_scroll: TNotifyEvent;
  end;

implementation

procedure TScrollBox.WMVScroll(var Msg: TMessage);
begin
  if assigned(on_v_scroll) then on_v_scroll(self);

  inherited;
end;

end.
