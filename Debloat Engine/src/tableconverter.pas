unit tableconverter;

{$mode delphi}

interface

uses
  Classes, SysUtils, dom, xmlread, xmlwrite, cefuncproc, commonTypeDefs;

function convert_cheat_table_to_xml(filename: string): TXMLDocument;

implementation

uses opensave, mainunit2;

resourcestring
  rs_too_old_table = 'This table is too old to be used. Get ' + strDebloatEngine +
    ' 5.6 and ' + 'open/resave this table';

function convert_cheat_table_to_xml(filename: string): TXMLDocument;
var
  ctfile: TFileStream;
  i, j: integer;
  x: pchar;
  version: dword;
  records: dword;
  doc: TXMLDocument;
  cheat_table: TDOMNode;
  Entries: TDOMNode;
  cheat_entry: TDOMNode;
  code_records: TDOMNode;
  code_record: TDOMNode;

  Address: TDOMNode;
  offsets: TDOMNode;
  CodeBytes: TDOMNode;

  t: TDOMNode;

  nrofbytes: integer;
  tempaddress: dword;
  tempdword: dword;
  tempoffset: dword;
  tempbyte: byte;

  tempmodulename: string;

  groups: array [1..6] of record
    node: TDOMNode;
    appendnode: TDOMNode;
    used: boolean;
    end;

  pointercount: dword;
  tempbefore: array of byte;
  tempactual: array of byte;
  tempafter: array of byte;
  tempdescription: string;

  s: TFileStream;
  vtype: t_variable_type;
begin
  Result := nil;
  doc := nil;
  x := nil;

  ctfile := Tfilestream.Create(filename, fmOpenRead or fmShareDenyNone);
  try
    doc := TXMLDocument.Create;

    cheat_table := doc.AppendChild(doc.CreateElement('CheatTable'));
    TDOMElement(cheat_table).SetAttribute('DebloatEngineTableVersion', IntToStr(
      current_table_version));

    getmem(x, 12);
    try
      ctfile.ReadBuffer(x^, 11);
      x[11] := #0;

    finally
      freememandnil(x);
    end;

    ctfile.ReadBuffer(version, 4);
    if version < 6 then
      raise Exception.Create(rs_too_old_table);

    ctfile.ReadBuffer(records, 4);

    for i := 1 to 6 do
    begin
      cheat_entry := doc.CreateElement('CheatEntry');
      cheat_entry.AppendChild(doc.CreateElement('GroupHeader')).TextContent := '1';
      cheat_entry.AppendChild(doc.CreateElement('Description')).TextContent := 'Group ' + IntToStr(i);

      groups[i].node := cheat_entry;
      groups[i].appendnode := cheat_entry.AppendChild(doc.CreateElement('CheatEntries'));
      groups[i].used := False;
    end;

    if records > 0 then
    begin
      entries := cheat_table.AppendChild(doc.CreateElement('CheatEntries'));

      for i := 0 to records - 1 do
      begin
        cheat_entry := doc.CreateElement('CheatEntry');

        ctfile.ReadBuffer(j, 4);
        getmem(x, j + 1);
        ctfile.readbuffer(x^, j);
        x[j] := #0;

        t := cheat_entry.AppendChild(doc.CreateElement('Description'));
        t.TextContent := ansitoutf8(x);

        freememandnil(x);

        ctfile.ReadBuffer(tempdword, 4);
        Address := cheat_entry.AppendChild(doc.CreateElement('Address'));
        Address.TextContent := inttohex(tempdword, 8);

        ctfile.ReadBuffer(j, 4);
        getmem(x, j + 1);
        ctfile.readbuffer(x^, j);
        x[j] := #0;
        if x <> '' then Address.TextContent := Utf8ToAnsi(x);
        freememandnil(x);

        ctfile.ReadBuffer(tempbyte, 1);
        vtype := old_var_type_to_new_var_type(tempbyte);
        cheat_entry.AppendChild(doc.CreateElement('VariableType')).TextContent :=
          variable_type_to_string(vtype);

        ctfile.ReadBuffer(tempbyte, 1);
        if tempbyte = 0 then
          cheat_entry.AppendChild(doc.CreateElement('Unicode')).TextContent := '0'
        else
          cheat_entry.AppendChild(doc.CreateElement('Unicode')).TextContent := '1';

        ctfile.ReadBuffer(tempbyte, 1);
        cheat_entry.AppendChild(doc.CreateElement('Length')).TextContent := IntToStr(tempbyte);
        cheat_entry.AppendChild(doc.CreateElement('ByteLength')).TextContent := IntToStr(tempbyte);

        cheat_entry.AppendChild(doc.CreateElement('BitStart')).TextContent := IntToStr(tempbyte);

        ctfile.ReadBuffer(tempdword, 4);
        cheat_entry.AppendChild(doc.CreateElement('BitLength')).TextContent := IntToStr(tempdword);

        ctfile.ReadBuffer(tempbyte, 1);

        if (tempbyte <> 0) and (tempbyte <= 6) then
        begin
          groups[tempbyte].used := True;
          groups[tempbyte].AppendNode.AppendChild(cheat_entry);
        end
        else
          entries.AppendChild(cheat_entry);

        ctfile.ReadBuffer(tempbyte, 1);
        if tempbyte = 0 then
          cheat_entry.AppendChild(doc.CreateElement('ShowAsHexadecimal')).TextContent := '0'
        else
          cheat_entry.AppendChild(doc.CreateElement('ShowAsHexadecimal')).TextContent := '1';

        ctfile.ReadBuffer(tempbyte, 1);

        ctfile.ReadBuffer(pointercount, 4);

        if pointercount > 0 then
        begin
          Offsets := cheat_entry.AppendChild(doc.CreateElement('Offsets'));

          for j := 0 to pointercount - 1 do
          begin
            ctfile.ReadBuffer(tempdword, sizeof(dword));
            if j = pointercount - 1 then
              address.TextContent := inttohex(tempdword, 8);

            ctfile.ReadBuffer(tempdword, sizeof(dword));
            Offsets.AppendChild(doc.CreateElement('Offset')).TextContent := inttohex(tempdword, 1);

            ctfile.ReadBuffer(tempdword, sizeof(dword));
            getmem(x, tempdword + 1);
            ctfile.readbuffer(x^, tempdword);
            x[tempdword] := #0;

            if (j = pointercount - 1) and (x <> '') then
              address.TextContent := x;

            freememandnil(x);

          end;
        end;

        ctfile.ReadBuffer(j, sizeof(j));
        getmem(x, j + 1);
        ctfile.readbuffer(x^, j);
        x[j] := #0;
        cheat_entry.AppendChild(doc.CreateElement('AssemblerScript')).TextContent := x;
        freememandnil(x);
      end;

    end;

    ctfile.ReadBuffer(records, 4);
    if records > 0 then
    begin

      code_records := cheat_table.AppendChild(doc.CreateElement('CheatCodes'));

      for i := 0 to records - 1 do
      begin

        code_record := code_records.AppendChild(doc.CreateElement('CodeEntry'));
        ctfile.ReadBuffer(tempaddress, 4);
        nrofbytes := 0;
        ctfile.ReadBuffer(nrofbytes, 1);
        getmem(x, nrofbytes + 1);
        ctfile.ReadBuffer(pointer(x)^, nrofbytes);
        x[nrofbytes] := #0;
        tempmodulename := x;
        freememandnil(x);

        ctfile.ReadBuffer(tempoffset, 4);

        nrofbytes := 0;
        ctfile.ReadBuffer(nrofbytes, 1);
        setlength(tempbefore, nrofbytes);
        ctfile.ReadBuffer(tempbefore[0], nrofbytes);

        nrofbytes := 0;
        ctfile.ReadBuffer(nrofbytes, 1);
        setlength(tempactual, nrofbytes);
        ctfile.ReadBuffer(tempactual[0], nrofbytes);

        nrofbytes := 0;
        ctfile.ReadBuffer(nrofbytes, 1);
        setlength(tempafter, nrofbytes);
        ctfile.ReadBuffer(tempafter[0], nrofbytes);

        nrofbytes := 0;
        ctfile.ReadBuffer(nrofbytes, 1);
        getmem(x, nrofbytes + 1);
        ctfile.ReadBuffer(pointer(x)^, nrofbytes);
        x[nrofbytes] := #0;
        tempdescription := x;
        freememandnil(x);

        code_record.AppendChild(doc.CreateElement('Description')).TextContent := tempdescription;
        code_record.AppendChild(doc.CreateElement('Address')).TextContent := inttohex(tempaddress, 8);
        code_record.AppendChild(doc.CreateElement('ModuleName')).TextContent := tempmodulename;
        code_record.AppendChild(doc.CreateElement('ModuleNameOffset')).TextContent :=
          inttohex(tempoffset, 1);
        CodeBytes := code_record.AppendChild(doc.CreateElement('Before'));
        for j := 0 to length(tempbefore) - 1 do
          CodeBytes.AppendChild(doc.CreateElement('Byte')).TextContent := inttohex(tempbefore[j], 2);

        CodeBytes := code_record.AppendChild(doc.CreateElement('Actual'));
        for j := 0 to length(tempactual) - 1 do
          CodeBytes.AppendChild(doc.CreateElement('Byte')).TextContent := inttohex(tempactual[j], 2);

        CodeBytes := code_record.AppendChild(doc.CreateElement('After'));
        for j := 0 to length(tempafter) - 1 do
          CodeBytes.AppendChild(doc.CreateElement('Byte')).TextContent := inttohex(tempafter[j], 2);
      end;

    end;

    for i := 1 to 6 do
    begin
      if groups[i].used then
        entries.AppendChild(groups[i].node);
    end;

  finally
    ctfile.Free;
  end;

  Result := doc;
end;

end.
