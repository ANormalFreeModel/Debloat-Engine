unit cetranslator;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LResources, GetText, Controls, typinfo, FileUtil, LCLProc,
  Translations, Forms, IniFiles, LazUTF8, LazFileUtils;

type
  TDefaultTranslator = class(TAbstractTranslator)
  private
    FMOFile: TMOFile;
  public
    constructor Create(MOFileName: string);
    destructor Destroy; override;
    procedure TranslateStringProperty(Sender: TObject; const Instance: TPersistent;
      PropInfo: PPropInfo; var Content: string); override;
  end;

  TPOTranslator = class(TAbstractTranslator)
  private
    FPOFile: TPOFile;
  public
    constructor Create(POFileName: string);
    destructor Destroy; override;
    procedure TranslateStringProperty(Sender: TObject; const Instance: TPersistent;
      PropInfo: PPropInfo; var Content: string); override;
  end;

procedure do_translation;

function altnamer(s: string): string;

implementation

uses
  Menus;

type
  TPersistentAccess = class(TPersistent);

function altnamer(s: string): string;
begin
  {$ifdef altname}
  s:=StringReplace(s, 'Debloat Engine','Runtime Modifier',[rfReplaceAll, rfIgnoreCase]);
  s:=StringReplace(s, 'cheating in','modding',[rfReplaceAll]);
  s:=StringReplace(s, 'cheating','modding',[rfReplaceAll]);
  s:=StringReplace(s, 'debloatengine','runtimemodifier',[rfReplaceAll]);
  s:=StringReplace(s, 'runtimemodifier.org','debloatengine.org',[rfReplaceAll]);
  s:=StringReplace(s, 'cheat','modification',[rfReplaceAll]);
  s:=StringReplace(s, 'Tutorial-','rtm-Tutorial-',[rfReplaceAll, rfIgnoreCase]);
  s:=StringReplace(s, ' CE',' RT-MOD',[rfReplaceAll]);

  {$endif}
  exit(s);
end;

function FindLocaleFileName(LCExt: string): string;
var
  Lang, T: string;
  i: integer;
  lini: TIniFile;

  function get_locale_file_name(const LangID, LCExt: string): string;
  var
    lang_short_id: string;
  begin
    if LangID <> '' then
    begin

      Result := Application.Location + 'languages' + DirectorySeparator + LangID +
        DirectorySeparator + 'tutorial' + LCEXT;
      if FileExistsUTF8(Result) then exit;

      Result := Application.Location + 'languages' + DirectorySeparator + LangID +
        DirectorySeparator + 'tutorial-x86_64' + LCEXT;
      if FileExistsUTF8(Result) then exit;

      Result := Application.Location + 'languages' + DirectorySeparator + LangID +
        DirectorySeparator + 'tutorial-i386' + LCEXT;
      if FileExistsUTF8(Result) then exit;

    end;

    Result := '';
  end;

begin
  Result := '';
  Lang := '';

  for i := 1 to Paramcount - 1 do
    if (ParamStrUTF8(i) = '--LANG') or (ParamStrUTF8(i) = '-l') or
      (ParamStrUTF8(i) = '--lang') then
      Lang := ParamStrUTF8(i + 1);

  if Lang = '' then
    Lang := GetEnvironmentVariableUTF8('LANG');

  if (lang = '') and (FileExists(Application.Location + 'languages' +
    DirectorySeparator + 'language.ini')) then
  begin
    try
      lini := TIniFile.Create(Application.Location + 'languages' + DirectorySeparator + 'language.ini');
      try
        lang := lini.ReadString('Language', 'PreferedLanguage', '');
      finally
        lini.Free;
      end;
    except
    end;
  end;

  if Lang = '' then
    LazGetLanguageIDs(Lang, T);

  Result := get_locale_file_name(Lang, LCExt);
  if Result <> '' then
    exit;

  Result := ChangeFileExt(ParamStrUTF8(0), LCExt);
  if FileExistsUTF8(Result) then
    exit;

  Result := '';
end;

function GetIdentifierPath(Sender: TObject; const Instance: TPersistent;
  PropInfo: PPropInfo): string;
var
  Tmp: TPersistent;
  Component: TComponent;
  Reader: TReader;
begin
  Result := '';
  if (PropInfo = nil) or (SysUtils.CompareText(PropInfo^.PropType^.Name,
    'TTRANSLATESTRING') <> 0) then
    exit;

  Tmp := Instance;
  while Assigned(Tmp) and not (Tmp is TComponent) do
    Tmp := TPersistentAccess(Tmp).GetOwner;
  if not Assigned(Tmp) then
    exit;
  Component := Tmp as TComponent;
  if (csDesigning in Component.ComponentState) then
    exit;

  if not (Sender is TReader) then
    exit;
  Reader := TReader(Sender);
  if Reader.Driver is TLRSObjectReader then
    Result := TLRSObjectReader(Reader.Driver).GetStackPath
  else
    Result := Instance.ClassName + '.' + PropInfo^.Name;
  Result := UpperCase(Result);
end;

var
  lcfn: string;

constructor TDefaultTranslator.Create(MOFileName: string);
begin
  inherited Create;
  FMOFile := TMOFile.Create(UTF8ToSys(MOFileName));
end;

destructor TDefaultTranslator.Destroy;
begin
  FMOFile.Free;

  inherited Destroy;
end;

procedure TDefaultTranslator.TranslateStringProperty(Sender: TObject;
  const Instance: TPersistent; PropInfo: PPropInfo; var Content: string);
var
  s: string;
begin
  if Assigned(FMOFile) then
  begin
    s := GetIdentifierPath(Sender, Instance, PropInfo);
    if s <> '' then
    begin
      s := FMoFile.Translate(s + #4 + Content);

      if s = '' then
        s := FMOFile.Translate(Content);

      if s <> '' then
        Content := s;
    end;
  end;
end;

constructor TPOTranslator.Create(POFileName: string);
begin
  inherited Create;
  FPOFile := TPOFile.Create(UTF8ToSys(POFileName));
end;

destructor TPOTranslator.Destroy;
begin
  FPOFile.Free;

  inherited Destroy;
end;

procedure TPOTranslator.TranslateStringProperty(Sender: TObject;
  const Instance: TPersistent; PropInfo: PPropInfo; var Content: string);
var
  s: string;
begin
  if Assigned(FPOFile) then
  begin
    s := GetIdentifierPath(Sender, Instance, PropInfo);
    if s <> '' then
    begin
      s := FPOFile.Translate(s, Content);

      if s <> '' then
        Content := s;
    end;
  end;
end;

var
  LocalTranslator: TAbstractTranslator;

procedure do_translation;
var
  Dot1: integer;
  lcl_path: string;
begin

  LocalTranslator := nil;

  try
    lcfn := FindLocaleFileName('.po');
    if lcfn <> '' then
    begin
      Translations.TranslateResourceStrings(lcfn);
      lcl_path := ExtractFileName(lcfn);
      Dot1 := pos('.', lcl_path);
      if Dot1 > 1 then
      begin
        Delete(lcl_path, 1, Dot1 - 1);
        lcl_path := ExtractFilePath(lcfn) + 'lclstrconsts' + lcl_path;
        Translations.TranslateUnitResourceStrings('LCLStrConsts', lcl_path);
      end;
      LocalTranslator := TPOTranslator.Create(lcfn);
    end;
  except
    lcfn := '';
  end;

  if lcfn = '' then
  begin

    try
      lcfn := FindLocaleFileName('.mo');
      if lcfn <> '' then
      begin
        GetText.TranslateResourceStrings(UTF8ToSys(lcfn));
        lcl_path := ExtractFileName(lcfn);
        Dot1 := pos('.', lcl_path);
        if Dot1 > 1 then
        begin
          Delete(lcl_path, 1, Dot1 - 1);
          lcl_path := ExtractFilePath(lcfn) + 'lclstrconsts' + lcl_path;
          if FileExistsUTF8(lcl_path) then
            GetText.TranslateResourceStrings(UTF8ToSys(lcl_path));
        end;
        LocalTranslator := TDefaultTranslator.Create(lcfn);
      end;
    except
      lcfn := '';
    end;
  end;

  if LocalTranslator <> nil then
    LRSTranslator := LocalTranslator;
end;

finalization
  LocalTranslator.Free;

end.
