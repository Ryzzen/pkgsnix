# Can build using 'nix build .#example';
{ pkgs, ... }:
{
  # example = pkgs.callPackage ./example { };
  # libtriton = pkgs.callPackage ./triton { };
  bata24-gef = pkgs.callPackage ./bata24-gef { };
  touch-click = pkgs.callPackage ./touch-click { };
  # ghidra-extensions = pkgs.callPackage ./ghidra-extensions { ghidra = pkgs.ghidra-bin; };
  gr-satellites = pkgs.callPackage ./gnuradio-blocks/gr-satellites {
    gnuradio = pkgs.gnuradio.unwrapped;
    python = pkgs.gnuradio.python;
  };
  gr-aistx = pkgs.callPackage ./gnuradio-blocks/gr-aistx { };
  rusthound = pkgs.callPackage ./rusthound { };
  ida-free = pkgs.callPackage ./ida-free { };
  ida-pro-jailed = pkgs.callPackage ./ida-pro { };
  # binwalk = with pkgs.python3Packages; callPackage ./binwalk {};
  xpack-riscv-gcc = pkgs.callPackage ./xpack-riscv-gcc { };
  wchisp = pkgs.callPackage ./wchisp { };
  wlink = pkgs.callPackage ./wlink { };
  nrf-connect = pkgs.callPackage ./nrf-connect { };
  greport = pkgs.callPackage ./greport { };
  mirage-bt = pkgs.callPackage ./mirage-bt { };
  binaryninja-free = pkgs.qt6Packages.callPackage ./binaryninja-free { };
  binaryninja-pro = pkgs.qt6Packages.callPackage ./binaryninja-pro { };
  objection = with pkgs.python3Packages; callPackage ./objection { };
  allyourbase = pkgs.callPackage ./allyourbase { };
  ghidrassist = pkgs.callPackage ./ghidra_ghidrassist {
    buildGhidraExtension = pkgs.ghidra.buildGhidraExtension;
  };
  stm32cubeprogrammer = pkgs.callPackage ./stm32cubeprogrammer { };
  kicad-mcp = pkgs.callPackage ./kicad-mcp { };

  # `kipy`: client for KiCad 9+'s IPC API, so a script can edit the OPEN
  # editor live instead of writing project files behind its back. See the
  # package header for why it is built on unstable.
  kicad-python = pkgs.callPackage ./kicad-python { };
  microscope-control = pkgs.callPackage ./microscope-control { };

  # Scripted-CAD python env: build123d (B-rep on OCCT) + ezdxf/trimesh for
  # design verification. Exposes a single `cadpython` binary. Consumed by the
  # dev profile in nix-config; see its header for the wheel-pinning rationale.
  cad-python = pkgs.callPackage ./cad-python { };

  # OctoPrint plugins nixpkgs does not package (it already has abl-expert and
  # bedlevelvisualizer). callPackage'd from octoprint's OWN python set so they
  # get `buildPlugin` and the same interpreter OctoPrint runs on — plugins built
  # against pkgs.python3Packages will not load. Consumed by the octoprint module
  # in nix-config; see its docs/octoprint.md.
  octoprint-bltouch = pkgs.octoprint.python.pkgs.callPackage ./octoprint-plugins/bltouch { };
  octoprint-preheat = pkgs.octoprint.python.pkgs.callPackage ./octoprint-plugins/preheat { };
  octoprint-prusaslicerthumbnails = pkgs.octoprint.python.pkgs.callPackage ./octoprint-plugins/prusaslicerthumbnails { };
}
