unit disassemblerComments;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, AvgLvlTree, Math, cefuncproc, symbolhandler,
  symbolhandlerstructs, dom;

type
  t_disassembler_comments = class
  private
    commentstree: TAvgLvlTree;
    function getCount: integer;

    procedure setComment(address: ptruint; comment: string);
    function getComment(address: ptruint): string;

    procedure setHeader(address: ptruint; header: string);
    function getHeader(address: ptruint): string;
    procedure set_interpretable_address(address: ptruint; s: string);
    function get_interpretable_address(address: ptruint): string;
  public
    procedure Clear;

    procedure save_to_xml_node(node: TDOMNode);
    procedure load_from_xml_node(node: TDOMNode);

    function get_comment_in_region(address: ptruint; size: integer;
      out actualaddress: ptruint): string;
    procedure delete_address(address: ptruint);

    constructor Create;
    destructor Destroy; override;

    property Count: integer read getCount;
    property comments[address: ptruint]: string read getComment write setComment; default;
    property comment_header[address: ptruint]: string read getHeader write setHeader;
    property interpretableAddress[address: ptruint]: string
      read get_interpretable_address write set_interpretable_address;
  end;

var
  dassemblercomments: t_disassembler_comments;

procedure reinitialize_disassembler_comments;

implementation

type
  p_comment_data = ^t_comment_data;

  t_comment_data = record
    address: ptruint;
    interpretableAddress: pchar;
    comment: pchar;
    header: pchar;
    previous: p_comment_data;
    Next: p_comment_data;
  end;

function t_disassembler_comments.getCount: integer;
begin
  Result := commentstree.Count;
end;

procedure t_disassembler_comments.set_interpretable_address(address: ptruint; s: string);
var
  search: t_comment_data;
  c: p_comment_data;
  n: TAvgLvlTreeNode;
  prev, Next: TAvgLvlTreeNode;
begin

  search.address := address;
  n := commentstree.Find(@search);

  if n <> nil then
  begin
    c := n.Data;
    if c.interpretableAddress <> nil then
      StrDispose(c.interpretableAddress);

    c.interpretableAddress := strnew(PChar(s));
  end;
end;

function t_disassembler_comments.get_interpretable_address(address: ptruint): string;
var
  search: t_comment_data;
  n: TAvgLvlTreeNode;
begin
  zeromemory(@search, sizeof(search));
  search.address := address;
  n := commentstree.Find(@search);
  if n <> nil then
    Result := p_comment_data(n.Data).interpretableAddress
  else
    Result := '';
end;

procedure t_disassembler_comments.setComment(address: ptruint; comment: string);
var
  search: t_comment_data;
  c: p_comment_data;
  n: TAvgLvlTreeNode;
  prev, Next: TAvgLvlTreeNode;
  mi: TModuleInfo;
begin

  ZeroMemory(@search, sizeof(search));
  search.address := address;
  n := commentstree.Find(@search);

  if n = nil then
  begin
    if comment = '' then exit;

    c := getmem(sizeof(t_comment_data));
    ZeroMemory(c, sizeof(t_comment_data));

    c.address := address;
    c.comment := strnew(PChar(comment));
    c.header := nil;

    if symhandler.get_module_by_address(address, mi) then
      c.interpretableAddress := strnew(PChar('"' + mi.modulename + '"+' + inttohex(
        address - mi.baseaddress, 1)))
    else
      c.interpretableAddress := strnew(PChar(inttohex(address, 8)));

    n := commentstree.Add(c);

    prev := commentstree.FindPrecessor(n);
    Next := commentstree.FindSuccessor(n);

    if prev = nil then
      c.previous := nil
    else
    begin
      c.previous := prev.Data;
      p_comment_data(prev.Data).Next := c;
    end;

    if Next = nil then
      c.Next := nil
    else
    begin
      c.Next := Next.Data;
      p_comment_data(Next.Data).previous := c;
    end;
  end
  else
  begin

    c := n.Data;

    if (c.header = nil) and (comment = '') then
    begin
      delete_address(address);
      exit;
    end;

    if c.comment <> nil then
      StrDispose(c.comment);

    if comment <> '' then
      c.comment := strnew(PChar(comment))
    else
      c.comment := nil;
  end;
end;

function t_disassembler_comments.getComment(address: ptruint): string;
var
  search: t_comment_data;
  n: TAvgLvlTreeNode;
begin
  zeromemory(@search, sizeof(search));
  search.address := address;
  n := commentstree.Find(@search);
  if (n <> nil) and (n.Data <> nil) and (p_comment_data(n.Data).comment <> nil) then
    Result := p_comment_data(n.Data).comment
  else
    Result := '';
end;

procedure t_disassembler_comments.setHeader(address: ptruint; header: string);
var
  search: t_comment_data;
  c: p_comment_data;
  n: TAvgLvlTreeNode;
  prev, Next: TAvgLvlTreeNode;
  mi: TModuleInfo;
begin

  ZeroMemory(@search, sizeof(search));
  search.address := address;
  n := commentstree.Find(@search);

  if n = nil then
  begin
    if header = '' then exit;

    c := getmem(sizeof(t_comment_data));
    ZeroMemory(c, sizeof(t_comment_data));

    c.address := address;

    c.comment := nil;
    c.header := strnew(PChar(header));

    if symhandler.get_module_by_address(address, mi) then
      c.interpretableAddress := strnew(PChar('"' + mi.modulename + '"+' + inttohex(
        address - mi.baseaddress, 1)))
    else
      c.interpretableAddress := strnew(PChar(inttohex(address, 8)));

    n := commentstree.Add(c);

    prev := commentstree.FindPrecessor(n);
    Next := commentstree.FindSuccessor(n);

    if prev = nil then
      c.previous := nil
    else
    begin
      c.previous := prev.Data;
      p_comment_data(prev.Data).Next := c;
    end;

    if Next = nil then
      c.Next := nil
    else
    begin
      c.Next := Next.Data;
      p_comment_data(Next.Data).previous := c;
    end;
  end
  else
  begin

    c := n.Data;

    if (c.comment = nil) and (header = '') then
    begin
      delete_address(address);
      exit;
    end;

    if c.header <> nil then
      StrDispose(c.header);

    if header <> '' then
      c.header := strnew(PChar(header))
    else
      c.header := nil;
  end;
end;

function t_disassembler_comments.getHeader(address: ptruint): string;
var
  search: t_comment_data;
  n: TAvgLvlTreeNode;
begin
  zeromemory(@search, sizeof(search));
  search.address := address;
  n := commentstree.Find(@search);
  if (n <> nil) and (n.Data <> nil) and (p_comment_data(n.Data).header <> nil) then
    Result := p_comment_data(n.Data).header
  else
    Result := '';
end;

function t_disassembler_comments.get_comment_in_region(address: ptruint;
  size: integer; out actualaddress: ptruint): string;
var
  search: t_comment_data;
  n: TAvgLvlTreeNode;
  c: p_comment_data;
begin
  Result := '';
  actualaddress := 0;

  search.address := address;
  n := commentstree.FindNearest(@search);
  if n <> nil then
  begin
    c := n.Data;
    if c.address >= address + size then
      c := c.previous;

    if (c <> nil) and (c.address < address) then
      c := c.Next;

    if InRangeX(c.address, address, address + size - 1) then
    begin
      actualaddress := c.address;
      if c.comment <> nil then
        Result := c.comment
      else
        Result := '';
    end;
  end;

end;

procedure t_disassembler_comments.delete_address(address: ptruint);
var
  search: t_comment_data;
  n: TAvgLvlTreeNode;
  c: p_comment_data;
begin
  search.address := address;
  n := commentstree.Find(@search);
  if n <> nil then
  begin
    c := p_comment_data(n.Data);
    if c.comment <> nil then
      StrDispose(c.comment);

    if c.header <> nil then
      StrDispose(c.header);

    if c.previous <> nil then
      c.previous.Next := c.Next;

    if c.Next <> nil then
      c.Next.previous := c.previous;

    FreeMemAndNil(n.Data);
    commentstree.Delete(n);
  end;
end;

procedure t_disassembler_comments.load_from_xml_node(node: TDOMNode);
var
  i: integer;
  addressstring: string;
  address: ptruint;
  commentstring: string;
  headerstring: string;
  n, n2: TDomnode;
  e: boolean;
begin
  Clear;

  for i := 0 to node.ChildNodes.Count - 1 do
  begin
    commentstring := '';
    headerstring := '';

    n := node.ChildNodes[i];

    if n.NodeName = 'DisassemblerComment' then
    begin

      n2 := n.FindNode('Address');
      if n2 <> nil then
      begin
        addressstring := n2.TextContent;

        n2 := n.FindNode('Comment');
        if n2 <> nil then
          commentstring := n2.TextContent;

        n2 := n.FindNode('Header');
        if n2 <> nil then
          headerstring := n2.TextContent;

        address := symhandler.get_address_from_name(addressstring, False, e);
        if e then
          address := i + 1;

        if commentstring <> '' then
          comments[address] := commentstring;

        if headerstring <> '' then
          comment_header[address] := headerstring;

        interpretableAddress[address] := addressstring;
      end;
    end;
  end;
end;

procedure t_disassembler_comments.save_to_xml_node(node: TDOMNode);
var
  n: TAvgLvlTreeNode;
  c: p_comment_data;
  doc: TDOMDocument;

  commentnode: TDOMNode;
begin
  doc := node.OwnerDocument;

  n := commentstree.FindLowest;
  if n <> nil then
  begin
    c := n.Data;
    while c <> nil do
    begin
      commentnode := node.AppendChild(doc.CreateElement('DisassemblerComment'));
      commentnode.AppendChild(doc.CreateElement('Address')).TextContent := c.interpretableAddress;
      if c.comment <> nil then
        commentnode.AppendChild(doc.CreateElement('Comment')).TextContent := c.comment;

      if c.header <> nil then
        commentnode.AppendChild(doc.CreateElement('Header')).TextContent := c.header;

      c := c.Next;
    end;
  end;
end;

function Compare(Item1, Item2: Pointer): integer;
begin
  Result := comparevalue(p_comment_data(item1).address, p_comment_data(item2).address);
end;

procedure t_disassembler_comments.Clear;
var
  c, prev: p_comment_data;
  n: TAvgLvlTreeNode;
begin
  if commentstree <> nil then
  begin

    n := commentstree.FindLowest;
    if n <> nil then
    begin
      c := n.Data;
      while c <> nil do
      begin
        if c.comment <> nil then
        begin
          StrDispose(c.comment);
          c.comment := nil;
        end;

        if c.header <> nil then
        begin
          StrDispose(c.header);
          c.header := nil;
        end;

        if c.interpretableAddress <> nil then
        begin
          strdispose(c.interpretableAddress);
          c.interpretableAddress := nil;
        end;

        prev := c;
        c := c.Next;

        FreeMemAndNil(prev);
      end;
    end;

    commentstree.Clear;
  end;
end;

constructor t_disassembler_comments.Create;
begin
  commentstree := TAvgLvlTree.Create(Compare);
end;

destructor t_disassembler_comments.Destroy;
begin
  Clear;
  FreeAndNil(commentstree);

  inherited Destroy;
end;

procedure reinitialize_disassembler_comments;
var
  newcomments, olddassemblercomments: t_disassembler_comments;
  i: integer;
  n: TAvgLvlTreeNode;
  c: p_comment_data;
  e: boolean;

  address: ptruint;
  comment, header: string;
begin
  newcomments := t_disassembler_comments.Create;
  n := dassemblercomments.commentstree.FindLowest;
  if n <> nil then
  begin
    c := n.Data;
    while c <> nil do
    begin
      address := symhandler.get_address_from_name(c.interpretableAddress, False, e);

      if e then
        address := c.address;

      if c.comment <> nil then
        comment := c.comment
      else
        comment := '';

      if c.header <> nil then
        header := c.header
      else
        header := '';

      newcomments.comments[address] := comment;
      newcomments.comment_header[address] := header;

      newcomments.interpretableAddress[address] := c.interpretableAddress;

      c := c.Next;
    end;
  end;

  olddassemblercomments := dassemblercomments;
  dassemblercomments := newcomments;
  olddassemblercomments.Free;

end;

initialization
  dassemblercomments := t_disassembler_comments.Create;

end.
