{
  outputs =
    {
      self,
      nixpkgs,
      ...
    }:
    let
      pkgs = import nixpkgs { system = "x86_64-linux"; };
      quarto = pkgs.callPackage ./quarto.nix {
        rWrapper = null;
      };
    in
    {
      nixosModules.default = import ./module.nix;
      packages.x86_64-linux.scientific-fhs = pkgs.callPackage ./fhs.nix {
        enableNVIDIA = false;
        enableGraphical = true;
        juliaVersion = "1.12.1";
      };
      checks.x86_64-linux = {
        inherit (quarto.passthru.tests) quarto-check quarto-render-html quarto-render-pdf;
      };
    };
}
