program ceregreset;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$ifndef DEBUG}
{$ifdef cpu64}
    {$error only 32-bit may compile this}
{$endif}
{$endif}

uses
  Classes,
  SysUtils,
  Windows,
  registry;

const
  regname: string =
  {$ifdef altname}
'Runtime Modifier'
    {$else}
    'Cheat Engine'
  {$endif}
  ;

  procedure delete_full_reg_key(reg: Tregistry; keyname: string);
  var
    i: integer;
    r: Tregistry;
    s: TStringList;
  begin
    r := TRegistry.Create;
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKey(reg.CurrentPath + '\' + keyname, False) then
    begin
      s := TStringList.Create;
      try
        r.GetKeyNames(s);
      except
        exit;
      end;
      for i := 0 to s.Count - 1 do
        delete_full_reg_key(r, s[i]);

      s.Free;
      r.Free;
    end;

    reg.DeleteKey(keyname);
  end;

  procedure reset_settings;
  var
    reg: tregistry;
    silent: boolean;
    i, j: integer;
    names: TStringList;
    customtypenames: TStringList;

    deletecustomtypes: boolean;
    needs_to_save_stuff: boolean;
    deleteversioncheck: boolean;
    s: string;

    ki: TRegKeyInfo;
  begin
    silent := False;

    needs_to_save_stuff := False;
    deletecustomtypes := True;
    deleteversioncheck := True;

    for i := 1 to ParamCount do
    begin
      if lowercase(ParamStr(i)) = '-silent' then silent := True;
      if lowercase(ParamStr(i)) = '-dontdeletecustomtypes' then deletecustomtypes := False;
      if lowercase(ParamStr(i)) = '-dontdeleteversioncheck' then deleteversioncheck := False;
    end;

    try
      reg := tregistry.Create;
      reg.RootKey := HKEY_CURRENT_USER;

      if reg.OpenKey('\Software\' + regname, False) then
      begin
        names := TStringList.Create;
        reg.GetKeyNames(names);
        for i := 0 to names.Count - 1 do
        begin
          s := names[i];

          if (s = 'VersionCheck') and (not deleteversioncheck) then continue;

          if (s = 'CustomTypes') then
          begin
            if reg.OpenKey(s, False) then
            begin
              if reg.GetKeyInfo(ki) then
                needs_to_save_stuff := (not deletecustomtypes) and (ki.NumSubKeys > 0);

              if deletecustomtypes then
              begin
                customtypenames := TStringList.Create;
                reg.GetKeyNames(customtypenames);
                for j := 0 to customtypenames.Count - 1 do
                  reg.DeleteKey(customtypenames[j]);

                customtypenames.Free;
              end;

              reg.closekey;
              reg.OpenKey('\Software\' + regname, False);
            end;

            if not needs_to_save_stuff then
              reg.DeleteKey(names[i]);
          end
          else
            delete_full_reg_key(reg, names[i]);
        end;

        reg.GetValueNames(names);
        for i := 0 to names.Count - 1 do
          reg.DeleteValue(names[i]);

        names.Free;
      end;

      if not needs_to_save_stuff then
        reg.DeleteKey('\Software\' + regname);

      if not silent then
        messagebox(0, PChar('Successfully reset the settings of ' + regname), 'Registry Reset', 0);

      reg.Free;
    except
      if not silent then
        messagebox(0, 'Couldn''t reset the settings', 'Registry Reset', 0);
    end;
  end;

  {$R *.res}

begin
  reset_settings;
end.
