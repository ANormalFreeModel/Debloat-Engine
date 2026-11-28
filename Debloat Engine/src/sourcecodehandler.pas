unit sourcecodehandler;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tcclib, AvgLvlTree;

type
  t_source_code_info_collection = class
  private
    Collection: TAvgLvlTree;
    function range_lookup(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
  public
    function get_source_code_info(address: ptruint): t_source_code_info;
    procedure add_source_code_info(source_code_info: t_source_code_info);
    procedure remove_source_code_info(source_code_info: t_source_code_info);

    constructor Create;
  end;

var
  source_code_info_collection: t_source_code_info_collection;

implementation

uses cefuncproc;

type
  t_collection_entry = record
    startaddress: ptruint;
    stop_address: ptruint;
    source_code_info: t_source_code_info;
  end;
  p_collection_entry = ^t_collection_entry;

function t_source_code_info_collection.range_lookup(Tree: TAvgLvlTree;
  Data1, Data2: pointer): integer;
var
  e1, e2: p_collection_entry;
begin
  e1 := data1;
  e2 := data2;

  if in_range_q(e1^.startaddress, e2^.startaddress, e2^.stop_address + 1) or
    in_range_q(e2^.startaddress, e1^.startaddress, e1^.stop_address + 1) then
    exit(0);

  if e1^.startaddress < e2^.startaddress then exit(-1)
  else
    exit(1);
end;

procedure t_source_code_info_collection.add_source_code_info(source_code_info: t_source_code_info);
var
  e: p_collection_entry;
begin
  getmem(e, sizeof(t_collection_entry));
  source_code_info.getRange(e^.startaddress, e^.stop_address);
  e^.source_code_info := source_code_info;

  collection.Add(e);
end;

procedure t_source_code_info_collection.remove_source_code_info(source_code_info:
  t_source_code_info);
var
  searchkey: t_collection_entry;
  n: TAvgLvlTreeNode;
begin
  source_code_info.getRange(searchkey.startaddress, searchkey.stop_address);
  n := collection.Find(@searchkey);
  while n <> nil do
  begin
    if (n.Data <> nil) then
      FreeMemAndNil(n.Data);

    collection.Delete(n);
    n := collection.Find(@searchkey);
  end;
end;

function t_source_code_info_collection.get_source_code_info(address: ptruint): t_source_code_info;
var
  searchkey: t_collection_entry;
  n: TAvgLvlTreeNode;
begin
  searchkey.startaddress := address;
  searchkey.stop_address := address;

  n := collection.Find(@searchkey);
  if n <> nil then
    Result := p_collection_entry(n.Data)^.source_code_info
  else
    Result := nil;
end;

constructor t_source_code_info_collection.Create;
begin
  Collection := TAvgLvlTree.CreateObjectCompare(@range_lookup);
end;

end.
