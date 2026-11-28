unit symbolhandlerstructs;

{$mode delphi}

interface

uses
  Classes, SysUtils, cvconst, commonTypeDefs;

type
  tuds_enum = record
    address: ptrUint;
    allocsize: dword;
    addressstring: pchar;
    do_not_save: boolean;
  end;

type
  symexception = class(Exception);

type
  tdb_struct_info = class(TObject)
    moduleid: integer;
    typeid: integer;
    length: integer;
    callbackid: integer;
  end;

  tdb_element_info = class(TObject)
    offset: dword;
    basetype: integer;
    typeid: integer;
    tag: t_sym_tag_enum;
    vartype: t_variable_type;
  end;

  t_userdefinedsymbol = record
    symbolname: string;
    address: ptrUint;
    addressstring: string;

    allocsize: dword;
    processid: dword;
    do_not_save: boolean;
  end;

  t_userdefined_symbols_list = array of t_userdefinedsymbol;

type
  TModuleInfo = record
    modulename: string;
    modulepath: string;
    is_system_module: boolean;
    baseaddress: ptrUint;
    basesize: dword;
    is64bitmodule: boolean;
    symbols_loaded: boolean;
    has_struct_info: boolean;
    database_module_id: dword;
    elfpart: integer;
    elffileoffset: dword;
    sections: array of record
      Name: string;
      size: dword;
      address: ptruint;
      file_address: ptruint;
      end;
  end;

implementation

end.
