unit PageMap;

{$mode delphi}

interface

uses
  {$ifdef windows}
  windows, Classes, SysUtils;
  {$endif}
  {$ifdef darwin}
  macport, Classes, SysUtils;
  {$endif}

type
  TPageInfo = record
    data: PByteArray;
  end;
  PPageInfo = ^TPageInfo;

  p_page_entry_table = ^t_page_entry_table;
  p_page_entry_array = ^t_page_entry_array;
  t_page_entry_table = record
    case integer of
      1: (pageinfo: PPageInfo);
      2: (page_entry_array: p_page_entry_array);
  end;
  t_page_entry_array = array [0..15] of t_page_entry_table;

  t_page_map = class
  private
    level0list: t_page_entry_array;
    maxlevel: integer;
    procedure DeletePath(list: p_page_entry_array; level: integer);
  public
    function Add(pageindex: integer; pagedata: pointer): PPageInfo;
    function Remove(pageindex: integer): boolean;
    function GetPageInfo(pageindex: integer): PPageInfo;
    constructor create;
    destructor destroy; override;
  end;

implementation

function t_page_map.GetPageInfo(pageindex: integer): PPageInfo;
var
  level: integer;
  maxlevel: integer;
  currentarray: p_page_entry_array;
  entrynr: integer;
begin
  result := nil;
  maxlevel := self.maxlevel;
  currentarray := @level0list;

  level := 0;

  while level<maxlevel do
  begin

    entrynr := pageindex shr ((maxlevel-level)*4) and $f;
    if currentarray[entrynr].page_entry_array = nil then exit;

    currentarray := currentarray[entrynr].page_entry_array;
    inc(level);
  end;

  entrynr := pageindex shr ((maxlevel-level)*4) and $f;
  result := currentarray[entrynr].pageinfo;
end;

function t_page_map.Remove(pageindex: integer): boolean;
var
  level: integer;
  maxlevel: integer;
  currentarray: p_page_entry_array;
  entrynr: integer;
begin
  result := false;
  maxlevel := self.maxlevel;
  currentarray := @level0list;

  level := 0;

  while level<maxlevel do
  begin
    entrynr := pageindex shr ((maxlevel-level)*4) and $f;
    if currentarray[entrynr].page_entry_array = nil then exit;

    currentarray := currentarray[entrynr].page_entry_array;
    inc(level);
  end;

  entrynr := pageindex shr ((maxlevel-level)*4) and $f;
  if currentarray^[entrynr].pageinfo <> nil then
  begin
    if currentarray^[entrynr].pageinfo.data <> nil then
      FreeMemAndNil(currentarray^[entrynr].pageinfo.data);

    freememandnil(currentarray^[entrynr].pageinfo);
    result := true;
  end;
end;

function t_page_map.Add(pageindex: integer; pagedata: pointer): PPageInfo;
var
  level: integer;
  maxlevel: integer;
  temp, currentarray: p_page_entry_array;
  entrynr: integer;

  pi: PPageinfo;
begin

  maxlevel := self.maxlevel;
  currentarray := @level0list;

  level := 0;

  while level<maxlevel do
  begin

    entrynr := pageindex shr ((maxlevel-level)*4) and $f;
    if currentarray[entrynr].page_entry_array = nil then
    begin
      getmem(temp, sizeof(t_page_entry_array));
      ZeroMemory(temp, sizeof(t_page_entry_array));
      currentarray[entrynr].page_entry_array := temp;
    end;

    currentarray := currentarray[entrynr].page_entry_array;
    inc(level);
  end;

  entrynr := pageindex shr ((maxlevel-level)*4) and $f;
  pi := currentarray[entrynr].pageinfo;
  if pi = nil then
  begin
    getmem(pi, sizeof(TPageInfo));
    pi.data := pagedata;
    currentarray[entrynr].pageinfo := pi;
  end;

  result := pi;
end;

constructor t_page_map.create;
begin
  maxlevel := 15-3;
end;

procedure t_page_map.DeletePath(list: p_page_entry_array; level: integer);
var i: integer;
begin
  if level = maxlevel then
  begin
    for i := 0 to $F do
    begin
      if list[i].pageinfo <> nil then
      begin
        if list^[i].pageinfo.data <> nil then
          freemem(list^[i].pageinfo.data);

        FreeMemAndNil(list^[i].pageinfo);
      end;

    end;
  end
  else
  begin
    for i := 0 to $F do
    begin
      if list^[i].page_entry_array <> nil then
      begin
        deletepath(list^[i].page_entry_array, level+1);
        FreeMemAndNil(list^[i].page_entry_array);

      end;
    end;
  end;
end;

destructor t_page_map.Destroy;
begin
  DeletePath(@level0list, 0);
  inherited destroy;
end;

end.
