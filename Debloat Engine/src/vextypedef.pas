unit vextypedef;

{$mode delphi}

interface

uses
  Classes, SysUtils;

type
  tvex3_byte = bitpacked record
    mmmmm: 0..31;
    B: 0..1;
    X: 0..1;
    R: 0..1;
    pp: 0..3;
    L: 0..1;
    vvvv: 0..15;
    W: 0..1;
  end;
  pvex3_byte = ^tvex3_byte;

  tvex2_byte = bitpacked record
    pp: 0..3;
    L: 0..1;
    vvvv: 0..15;
    R: 0..1;
  end;
  p_vex2_byte = ^tvex2_byte;

implementation

end.
