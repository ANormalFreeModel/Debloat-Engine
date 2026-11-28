unit AccessCheck;

{$MODE Delphi}

interface

uses LCLIntf, SysUtils, Classes, Forms, CEFuncProc, NewKernelHandler;

procedure file_access_test;

implementation

uses Globals;

resourcestring
  rs_no_file_creation_rights_or_no_file_overwrite_rights =
    'No file creation rights or no file overwrite rights';
  rs_no_file_modification_rights = 'No file modification rights';
  rs_no_file_deletion_rights = 'No file deletion rights';
  rs_no_delete_rights = 'No delete rights';
  rs_but_you_do_have_modify_rights = 'But you do have modify rights';

procedure file_access_test;
var
  f: tfilestream;
begin
  try
    f := TFilestream.Create(debloat_engine_dir + 'accesscheck.tmp', fmCreate);
    try
      f.WriteBuffer(rs_no_delete_rights + #13#10, 18);
    finally
      f.Free;
    end;
  except
    raise Exception.Create(rs_no_file_creation_rights_or_no_file_overwrite_rights);
  end;

  try
    f := TFilestream.Create(debloat_engine_dir + 'accesscheck.tmp', fmOpenReadWrite);
    try
      f.Seek(0, soFromEnd);
      f.WriteBuffer(rs_but_you_do_have_modify_rights + #13#10, 31);
    finally
      f.Free;
    end;
  except
    raise Exception.Create(rs_no_file_modification_rights);
  end;

  if not deletefile(debloat_engine_dir + 'accesscheck.tmp') then
    raise Exception.Create(rs_no_file_deletion_rights);

end;

end.
