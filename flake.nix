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
      # Quarto from the upstream release, with its own bundled pandoc. nixpkgs'
      # quarto asserts pandoc < 3.8 and is unbuildable on current unstable,
      # which also takes down rstudio-server and rPackages.quarto (both
      # depend on pkgs.quarto). Apply this overlay to replace it.
      overlays.default = final: _prev: {
        quarto = final.callPackage ./quarto.nix { rWrapper = null; };
      };
      packages.x86_64-linux.quarto = quarto;
      packages.x86_64-linux.scientific-fhs = pkgs.callPackage ./fhs.nix {
        enableNVIDIA = false;
        enableGraphical = true;
        juliaVersion = "1.12.7";
      };
      checks.x86_64-linux = {
        inherit (quarto.passthru.tests) quarto-check quarto-render-html quarto-render-pdf;
      };
    };
}
