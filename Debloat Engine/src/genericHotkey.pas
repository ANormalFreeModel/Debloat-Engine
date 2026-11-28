unit genericHotkey;

{$mode delphi}

interface

uses
  Classes, SysUtils, cefuncproc, commonTypeDefs, betterControls;

type
  t_generic_hotkey = class
  public
    keys: t_key_combo;
    onNotify: TNotifyEvent;
    procedure set_delay_between_activate(delay: integer);
    function get_delay_between_activate: integer;
    constructor Create(routine: TNotifyEvent; keys: t_key_combo);
    destructor Destroy; override;
  published
    property delay_between_activate: integer read get_delay_between_activate
      write set_delay_between_activate;
  end;

implementation

uses mainunit, hotkeyhandler, LuaCaller;

procedure t_generic_hotkey.set_delay_between_activate(delay: integer);
var
  ghi: p_hotkey_item;
begin
  cs_keys.enter;
  try
    ghi := get_generic_hotkey_key_item(self);
    if ghi <> nil then
      ghi.delay_between_activate := delay;
  finally
    cs_keys.leave;
  end;
end;

function t_generic_hotkey.get_delay_between_activate: integer;
var
  ghi: p_hotkey_item;
begin
  cs_keys.enter;
  try
    ghi := get_generic_hotkey_key_item(self);
    if ghi <> nil then
      Result := ghi.delay_between_activate
    else
      Result := 0;
  finally
    cs_keys.leave;
  end;
end;

constructor t_generic_hotkey.Create(routine: TNotifyEvent; keys: t_key_combo);
begin

  onNotify := routine;
  self.keys := keys;
  register_hot_key2(mainform.handle, -1, keys, nil, self);
end;

destructor t_generic_hotkey.Destroy;
begin

  unregister_generic_hotkey(self);

  cleanup_lua_call(tmethod(onNotify));

  inherited Destroy;
end;

end.
