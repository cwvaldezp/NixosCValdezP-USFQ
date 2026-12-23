{ pkgs, ... }:

let
  firmaec = import ../pkgs/firmaec {
    inherit pkgs;
  };
in
{
  environment.systemPackages = [
    firmaec
  ];
}
