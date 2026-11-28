unit luafile;

{$mode delphi}

interface

uses
  Classes, SysUtils, DOM, zstream, Math, custombase85, fgl, xmlutils;

type
  e_do_not_free_manually = class(Exception);

  t_protected_memory_stream = class(TMemoryStream)
  private
    canbedestroyed: boolean;
  public
    destructor Destroy; override;
  end;

  t_luafile = class
  private
    fname: string;
    filedata: t_protected_memory_stream;
    fdonotsave: boolean;
  public

    constructor Create(Name: string; stream: TStream);
    constructor createFromXML(node: TDOMNode);
    procedure saveToXML(node: TDOMNode);
    destructor Destroy; override;

  published
    property Name: string read fname write fname;
    property stream: t_protected_memory_stream read filedata;
    property do_not_save: boolean read fdonotsave write fdonotsave;
  end;

  t_lua_file_list = TFPGList<t_luafile>;

implementation

destructor t_protected_memory_stream.Destroy;
begin
  if canbedestroyed then
    inherited Destroy
  else
    raise e_do_not_free_manually.Create(
      'You may not destroy this stream manually. Destroy the LuaFile instead');
end;

constructor t_luafile.createFromXML(node: TDOMNode);
var
  s: string;
  b: pchar;
  m: TMemorystream;
  dc: Tdecompressionstream;
  maxsize, size: integer;
  Read: integer;

  useascii85: boolean;
  a: TDOMNode;
begin
  Name := node.NodeName;
  filedata := t_protected_memory_stream.Create;

  s := node.TextContent;

  useascii85 := False;

  if node.HasAttributes then
  begin
    a := node.Attributes.GetNamedItem('Encoding');
    useascii85 := (a <> nil) and (a.TextContent = 'Ascii85');

    a := node.Attributes.GetNamedItem('Name');
    if a <> nil then
      Name := a.TextContent;
  end;

  if useascii85 then
  begin
    size := (length(s) div 5) * 4 + (length(s) mod 5);
    maxsize := max(65536, size);
    getmem(b, maxsize);
    size := base85_to_bin(PChar(s), b);
  end
  else
  begin
    size := length(s) div 2;
    maxsize := max(65536, size);

    getmem(b, maxsize);
    HexToBin(PChar(s), b, size);
  end;

  try
    m := TMemoryStream.Create;
    m.WriteBuffer(b^, size);
    m.position := 0;
    dc := Tdecompressionstream.Create(m, True);

    if useascii85 then
    begin
      size := dc.ReadDWord;
      FreeMemAndNil(b);
      getmem(b, size);
      Read := dc.Read(b^, size);
      filedata.WriteBuffer(b^, Read);
    end
    else
    begin

      repeat
        Read := dc.Read(b^, maxsize);
        filedata.WriteBuffer(b^, Read);
      until Read = 0;
    end;

  finally
    FreeMemAndNil(b);
    FreeAndNil(m);
  end;
end;

procedure t_luafile.saveToXML(node: TDOMNode);
var
  outputastext: pchar;
  doc: TDOMDocument;

  m: TMemorystream;
  c: Tcompressionstream;

  n: TDOMNode;
  a: TDOMAttr;
  s: string;
  xmlname: boolean;
  i: integer;
  namecount: integer;
begin
  if do_not_save then exit;

  outputastext := nil;

  m := tmemorystream.Create;
  c := Tcompressionstream.Create(clmax, m, True);

  c.WriteDWord(filedata.size);
  c.Write(filedata.Memory^, filedata.size);
  c.Free;

  getmem(outputastext, (m.size div 4) * 5 + 5);
  bin_to_base85(PChar(m.memory), outputastext, m.size);

  doc := node.OwnerDocument;

  n := Node.AppendChild(doc.CreateElement('File' + node.ChildNodes.Count.ToString));

  n.TextContent := outputastext;

  a := doc.createAttribute('Name');
  a.TextContent := Name;
  n.Attributes.SetNamedItem(a);

  a := doc.CreateAttribute('Encoding');
  a.TextContent := 'Ascii85';
  n.Attributes.SetNamedItem(a);

  FreeMemAndNil(outputastext);
  FreeAndNil(m);
end;

constructor t_luafile.Create(Name: string; stream: tstream);
begin
  self.Name := Name;

  filedata := t_protected_memory_stream.Create;
  stream.position := 0;
  filedata.LoadFromStream(stream);
  filedata.position := 0;
end;

destructor t_luafile.Destroy;
begin
  if filedata <> nil then
  begin
    filedata.canbedestroyed := True;
    filedata.Free;
  end;

  inherited Destroy;
end;

end.
