unit IconStuff;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLIntf, math,
  {$endif}
  {$ifdef windows}
  windows, CommCtrl,
  {$endif}
  Classes, SysUtils, Controls, Dialogs, Graphics, Forms, ExtCtrls, StdCtrls;

resourcestring
  rs_failure_open = 'Failure opening ';
  rs_unhandled_ext = 'Unhandled file extension';
  rs_icon_picker = 'Icon picker';
  rs_no_icon_found = 'No icon found in this file';

type
  TICONDIRENTRY = packed record
    bWidth: byte;
    bHeight: byte;
    bColorCount: byte;
    bReserved: byte;
    wPlanes: word;
    wBitCount: word;
    dwBytesInRes: DWORD;
    dwImageOffset: DWORD;
  end;

type
  TICONDIR = packed record
    idReserved: word;
    idType: word;
    idCount: word;
    icondirentry: array [0..255] of TICONDIRENTRY;
  end;

type
  TGRPICONDIRENTRY = packed record
    bWidth: byte;
    bHeight: byte;
    bColorCount: byte;
    bReserved: byte;
    wPlanes: word;
    wBitCount: word;
    dwBytesInRes: DWORD;
    id: DWORD;
  end;

type
  TGRPICONDIR = packed record
    idReserved: word;
    idType: word;
    idCount: word;
    icondirentry: array [0..255] of TGRPICONDIRENTRY;
  end;

type
  PICONDIR = ^TICONDIR;

type
  PGRPICONDIR = ^TGRPICONDIR;

function pick_icon: TIcon;

implementation

type
  t_icon_picker = class(Tcustomform)
  public
    used_icon: integer;
    procedure choose(Sender: TObject);
  end;

procedure t_icon_picker.choose(Sender: TObject);
begin
  used_icon := (Sender as TImage).tag;
  ModalResult := mrOk;
end;

procedure deal_with_icon_stream(s: tmemorystream; iconlist: TList);
var
  icondir: PICONDIR;

  newiconstream: Tmemorystream;
  newicondir: PICONDIR;

  icon: TIcon;
  i: integer;
begin
  icondir := s.Memory;

  for i := 0 to icondir.idCount - 1 do
  begin

    newiconstream := tmemorystream.Create;
    newiconstream.Size := 12 + sizeof(TICONDIRENTRY);
    newiconstream.Position := 12 + sizeof(TICONDIRENTRY);

    newicondir := newiconstream.memory;
    newicondir.idCount := 1;
    newicondir.idType := icondir.idType;
    newicondir.idReserved := icondir.idReserved;
    newicondir.icondirentry[0] := icondir.icondirentry[i];
    newicondir.icondirentry[0].dwImageOffset := newiconstream.size;

    s.Position := icondir.icondirentry[i].dwImageOffset;
    newiconstream.CopyFrom(s, icondir.icondirentry[i].dwBytesInRes);

    newiconstream.position := 0;

    icon := ticon.Create;
    icon.LoadFromStream(newiconstream);

    newiconstream.Free;

    iconlist.add(icon);

  end;
end;

function enumfunc(hModule: HANDLE; lpszType: pchar; lpszName: pchar; lParam: PtrInt): WINBOOL; stdcall;
var
  allicons: tmemorystream;
  icon: TIcon;
begin
  icon := ticon.Create;

  if ptruint(lpszName) > $10000 then
    Icon.LoadFromResourceName(hModule, lpszName)
  else
    Icon.LoadFromResourceID(hModule, ptruint(lpszName));

  allicons := Tmemorystream.Create;
  icon.SaveToStream(allicons);
  icon.Free;

  deal_with_icon_stream(allicons, TList(lParam));
  allicons.Free;

  Result := True;
end;

function pick_icon: TIcon;
var
  opendialog: Topendialog;
  iconlist: TList;
  filename: string;
  ext: string;
  i: integer;
  modulehandle: THandle;
  m: tmemorystream;

  iconpicker: t_icon_picker;
  maxheight: integer;
  nextpos: integer;

  p: timage;
begin
  Result := nil;
  iconlist := TList.Create;
  opendialog := TOpenDialog.Create(application);

  if opendialog.Execute then
  begin
    filename := OpenDialog.filename;
    ext := lowercase(ExtractFileExt(filename));
    {$ifdef windows}
    if (ext='.exe') or (ext='.dll') then
    begin
      modulehandle:=loadlibraryex(pchar(filename), 0, LOAD_LIBRARY_AS_DATAFILE);
      if modulehandle<>0 then
      begin
        EnumResourceNames(modulehandle, RT_GROUP_ICON, enumfunc, PtrInt(iconlist));
        FreeLibrary(modulehandle);
      end
      else
        raise exception.create(rs_failure_open+filename);
    end
    else
    {$endif}
    if ext = '.ico' then
    begin
      m := tmemorystream.Create;
      m.LoadFromFile(filename);
      deal_with_icon_stream(m, iconlist);
      m.Free;
    end
    else
      raise Exception.Create(rs_unhandled_ext);

    if iconlist.Count >= 1 then
    begin
      maxheight := 10;

      begin
        iconpicker := t_icon_picker.CreateNew(nil);
        iconpicker.AutoScroll := False;

        nextpos := 5;
        for i := 0 to iconlist.Count - 1 do
        begin
          p := TImage.Create(iconpicker);
          p.Picture.Icon := TIcon(iconlist[i]);

          p.Width := p.Picture.Icon.Width;
          p.Height := p.Picture.Icon.Height;

          maxheight := max(p.Height, maxheight);
          p.top := 5;
          p.left := nextpos;

          nextpos := p.left + p.Width + 5;

          p.tag := i;
          p.Parent := iconpicker;
          p.OnDblClick := iconpicker.choose;
        end;

        if iconpicker.clientwidth > nextpos then
          iconpicker.clientwidth := nextpos + 6;

        if nextpos > iconpicker.clientwidth then
          iconpicker.clientwidth := maxheight * 2;

        if nextpos > iconpicker.clientwidth then
          iconpicker.HorzScrollBar.Range := nextpos + 5;

        iconpicker.HorzScrollBar.Tracking := True;
        iconpicker.Caption := rs_icon_picker;
        iconpicker.BorderStyle := bsToolWindow;

        if nextpos > iconpicker.clientwidth then
          iconpicker.clientheight := maxheight + 10 + iconpicker.HorzScrollBar.Size
        else
          iconpicker.clientheight := maxheight + 10;

        iconpicker.Position := poScreenCenter;
        iconpicker.PopupMode := pmAuto;

        if iconlist.Count > 1 then
          iconpicker.showmodal;

        Result := ticon(iconlist[iconpicker.used_icon]);

        for i := 0 to iconlist.Count - 1 do
        begin
          if i <> iconpicker.used_icon then
            ticon(iconlist[i]).Free;
        end;

        iconpicker.Free;
        iconlist.Free;

      end;
    end
    else
      raise Exception.Create(rs_no_icon_found);
  end;
end;

end.
