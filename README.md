# A FHS for Scientific Computing (and specifically Julia)

This provides a [home-manager](https://github.com/nix-community/home-manager) module that creates an FHS (Filesystem Hierarchy Standard) environment for scientific computing. It bundles Julia, Quarto, Python, LaTeX, and common native libraries so that tools expecting a traditional Linux layout work out of the box under NixOS.

## Usage

Add the flake input and import the module in your home-manager config:

```nix
# flake.nix
inputs.scientific-fhs.url = "github:abcsds/scientific-fhs";

# home-manager config
imports = [ inputs.scientific-fhs.nixosModules.default ];

programs.scientific-fhs = {
  enable = true;
  juliaVersions = [
    {
      version = "1.12.1";
      default = true;
    }
  ];
  enableNVIDIA = false;
  enableGraphical = true;
};
```

## Module Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `enable` | bool | `false` | Enable the scientific FHS environment |
| `juliaVersions` | list of `{ version, default }` | `[{ version = "1.9.3"; default = true; }]` | Julia versions to install; the `default` entry also gets `quarto` and optional `python` wrappers |
| `enableNVIDIA` | bool | `false` | Include CUDA toolkit and drivers |
| `enableGraphical` | bool | `false` | Include X11/Wayland, GTK, Vulkan, and other GUI libraries |
| `enablePython` | bool | `false` | Include Python 3 with jupyter, numpy, scipy, pandas, matplotlib, scikit-learn |

## Standalone Build

You can build the FHS environment directly without the home-manager module:

```sh
nix build .#packages.x86_64-linux.scientific-fhs
```

## Quarto

The environment includes a custom [Quarto](https://quarto.org/) package (currently v1.8.27) that uses Nix-provided Deno, esbuild, and dart-sass instead of the bundled binaries. Quarto is available inside the FHS as the `quarto` command.

## Tests

The flake exposes three checks that verify the Quarto build:

- **quarto-check** -- runs `quarto check` to validate the installation
- **quarto-render-html** -- renders a test notebook (`test.qmd`) to HTML
- **quarto-render-pdf** -- renders the same notebook to PDF via LuaLaTeX

Run all checks:

```sh
nix flake check
```

Or run a single check:

```sh
nix build .#checks.x86_64-linux.quarto-render-html
nix build .#checks.x86_64-linux.quarto-render-pdf
```
