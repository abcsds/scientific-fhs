{
  stdenv,
  lib,
  esbuild,
  deno,
  fetchurl,
  dart-sass,
  rWrapper,
  rPackages,
  extraRPackages ? [],
  makeWrapper,
  runCommand,
  python3,
  extraPythonPackages ? ps: with ps; [],
  sysctl,
  texlive,
  which,
}:
stdenv.mkDerivation (final: {
  pname = "quarto";
  version = "1.10.18";
  src = fetchurl {
    url = "https://github.com/quarto-dev/quarto-cli/releases/download/v${final.version}/quarto-${final.version}-linux-amd64.tar.gz";
    sha256 = "sha256-r60HG1vSLALy0wBpV0MYnTZQ4FN6Uwc+ZUtjDP8rDHM=";
  };

  nativeBuildInputs = [
    makeWrapper
  ];

  postPatch = ''
    # Use Nix-provided deno from PATH instead of bundled binary
    substituteInPlace bin/quarto \
      --replace-fail \
        'export QUARTO_DENO="''${SCRIPT_PATH}/tools/''${DENO_ARCH_DIR}/deno"' \
        'export QUARTO_DENO="deno"'
  '';

  dontStrip = true;

  preFixup = ''
    wrapProgram $out/bin/quarto \
      --prefix PATH : ${lib.makeBinPath [deno]} \
      --prefix QUARTO_ESBUILD : ${esbuild}/bin/esbuild \
      --prefix QUARTO_DART_SASS : ${dart-sass}/bin/dart-sass \
      ${
      lib.optionalString (rWrapper != null)
      "--prefix QUARTO_R : ${
        rWrapper.override {packages = [rPackages.rmarkdown] ++ extraRPackages;}
      }/bin/R"
    } \
      ${
      lib.optionalString (python3 != null)
      "--prefix QUARTO_PYTHON : ${
        python3.withPackages (
          ps:
            with ps;
              [
                jupyter
                ipython
              ]
              ++ (extraPythonPackages ps)
        )
      }/bin/python3"
    }
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share

    rm -rf bin/tools/esbuild
    rm -rf bin/tools/dart-sass

    mv bin/* $out/bin
    mv share/* $out/share

    runHook postInstall
  '';

  passthru.tests = let
    q = final.finalPackage;
  in {
    quarto-check =
      runCommand "quarto-check"
      {
        nativeBuildInputs = [which] ++ lib.optionals stdenv.isDarwin [sysctl];
      }
      ''
        export HOME="$(mktemp -d)"
        ${q}/bin/quarto check
        touch $out
      '';

    quarto-render-html =
      runCommand "quarto-render-html"
      {
        nativeBuildInputs = [which] ++ lib.optionals stdenv.isDarwin [sysctl];
      }
      ''
        export HOME="$(mktemp -d)"
        cp ${./test.qmd} test.qmd
        ${q}/bin/quarto render test.qmd --to html
        test -f test.html || (echo "FAIL: test.html not produced" && exit 1)
        echo "PASS: HTML render succeeded"
        mkdir -p $out
        cp test.html $out/
      '';

    quarto-render-pdf = let
      # texlive.withPackages is the current API; texlive.combine + the
      # texlive.<pkg> attribute set is the legacy path that follows the
      # deprecated combined schemes out of nixpkgs.
      tex = texlive.withPackages (ps: [
        ps.scheme-medium
        ps.framed
      ]);
    in
      runCommand "quarto-render-pdf"
      {
        nativeBuildInputs =
          [
            which
            tex
          ]
          ++ lib.optionals stdenv.isDarwin [sysctl];
      }
      ''
        export HOME="$(mktemp -d)"
        cp ${./test.qmd} test.qmd
        ${q}/bin/quarto render test.qmd --to pdf
        test -f test.pdf || (echo "FAIL: test.pdf not produced" && exit 1)
        echo "PASS: PDF render succeeded"
        mkdir -p $out
        cp test.pdf $out/
      '';
  };

  meta = with lib; {
    description = "Open-source scientific and technical publishing system built on Pandoc";
    longDescription = ''
      Quarto is an open-source scientific and technical publishing system built on Pandoc.
      Quarto documents are authored using markdown, an easy to write plain text format.
    '';
    homepage = "https://quarto.org/";
    changelog = "https://github.com/quarto-dev/quarto-cli/releases/tag/v${version}";
    license = licenses.gpl2Plus;
    maintainers = with maintainers; [
      minijackson
      mrtarantoga
      abcsds
    ];
    platforms = platforms.all;
    sourceProvenance = with sourceTypes; [
      binaryNativeCode
      binaryBytecode
    ];
  };
})
