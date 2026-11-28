unit JvDesignClip;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF UNITVERSIONING}
  JclUnitVersioning,
{$ENDIF UNITVERSIONING}
  LCLProc, LCLType, LResources, LCLIntf, LMessages, Classes;

type
  t_jv_design_component_clipboard = class(TObject)
  protected
    Stream: TMemoryStream;
    f_parent_component: TComponent;
    procedure Close;
    procedure Open;
    procedure ReadError(Reader: TReader; const Msg: string; var Handled: boolean);
  public
    constructor Create(parent_component: TComponent);

    function GetComponent: TComponent;
    procedure close_read;
    procedure CloseWrite;
    procedure OpenRead;
    procedure open_write;
    procedure SetComponent(InComponent: TComponent);
  end;

function design_load_component_from_binary_stream(InStream: TStream;
  InComponent: TComponent; in_on_error: TReaderError): TComponent;
procedure design_save_component_to_binary_stream(InStream: TStream; InComponent: TComponent);
procedure design_copy_stream_from_clipboard(in_fmt: cardinal; InS: TStream);
procedure design_copy_stream_to_clipboard(in_fmt: cardinal; InS: TStream);

{$IFDEF UNITVERSIONING}
const
  unit_versioning: TUnitVersionInfo = (
    RCSfile: '$URL: https://jvcl.svn.sourceforge.net/svnroot/jvcl/tags/JVCL3_39/run/JvDesignClip.pas $';
    Revision: '$Revision: 12515 $';
    Date: '$Date: 2009-09-23 09:51:16 +0200 (mer., 23 sept. 2009) $';
    LogPath: 'JVCL\run'
  );
{$ENDIF UNITVERSIONING}

implementation

uses
  SysUtils, Clipbrd,
  JvDesignUtils;

var
  CF_COMPONENTSTREAM: UINT;

procedure design_save_component_to_binary_stream(InStream: TStream; InComponent: TComponent);
var
  MS: TMemoryStream;
  SZ: int64;
begin
  MS := TMemoryStream.Create;
  try
    MS.WriteComponent(InComponent);
    MS.Position := 0;
    SZ := MS.Size;
    InStream.Write(SZ, SizeOf(SZ));
    InStream.CopyFrom(MS, SZ);
  finally
    MS.Free;
  end;
end;

function design_load_component_from_binary_stream(InStream: TStream;
  InComponent: TComponent; in_on_error: TReaderError): TComponent;
var
  MS: TMemoryStream;
  SZ: int64;
begin
  InStream.Read(SZ, SizeOf(SZ));
  MS := TMemoryStream.Create;
  try
    MS.CopyFrom(InStream, SZ);
    MS.Position := 0;
    with TReader.Create(MS, 4096) do
    try
      Parent := InComponent;
      OnError := in_on_error;
      Result := ReadRootComponent(nil);
    finally
      Free;
    end;
  finally
    MS.Free;
  end;
end;

procedure design_copy_stream_to_clipboard(in_fmt: cardinal; InS: TStream);
var
  HMem: THandle;
  PMem: Pointer;
begin
  Clipboard.Open;
  Clipboard.AddFormat(in_fmt, InS);
  Clipboard.Close;
end;

procedure design_copy_stream_from_clipboard(in_fmt: cardinal; InS: TStream);
var
  HMem: THandle;
  PMem: Pointer;
begin
  Clipboard.GetFormat(in_fmt, InS);
end;

procedure t_jv_design_component_clipboard.Close;
begin
  Stream.Free;
  Clipboard.Close;
end;

procedure t_jv_design_component_clipboard.close_read;
begin
  Close;
end;

procedure t_jv_design_component_clipboard.CloseWrite;
begin
  design_copy_stream_to_clipboard(CF_COMPONENTSTREAM, Stream);
  Close;
end;

constructor t_jv_design_component_clipboard.Create(parent_component: TComponent);
begin
  inherited Create;

  f_parent_component := parent_component;
end;

function t_jv_design_component_clipboard.GetComponent: TComponent;
begin
  if Stream.Position < Stream.Size then
    Result := design_load_component_from_binary_stream(Stream, f_parent_component,
      TReaderError(@ReadError))
  else
    Result := nil;
end;

procedure t_jv_design_component_clipboard.Open;
begin
  Clipboard.Open;
  Stream := TMemoryStream.Create;
end;

procedure t_jv_design_component_clipboard.OpenRead;
begin
  Open;
  design_copy_stream_from_clipboard(CF_COMPONENTSTREAM, Stream);
  stream.Position := 0;
end;

procedure t_jv_design_component_clipboard.open_write;
begin
  Open;
end;

procedure t_jv_design_component_clipboard.ReadError(Reader: TReader;
  const Msg: string; var Handled: boolean);
begin
  Handled := True;
end;

procedure t_jv_design_component_clipboard.SetComponent(InComponent: TComponent);
begin
  design_save_component_to_binary_stream(Stream, InComponent);
end;

initialization
  CF_COMPONENTSTREAM := RegisterClipboardFormat('Delphi Components');
  {$IFDEF UNITVERSIONING}
  RegisterUnitVersion(HInstance, unit_versioning);
{$ENDIF UNITVERSIONING}

finalization
  {$IFDEF UNITVERSIONING}
  UnregisterUnitVersion(HInstance);
{$ENDIF UNITVERSIONING}

end.
