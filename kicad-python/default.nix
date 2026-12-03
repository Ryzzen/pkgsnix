# Official KiCad IPC API bindings (`kipy`). Upstream: gitlab.com/kicad/code/kicad-python
#
# KiCad 9+ runs an IPC server (Preferences -> Plugins -> Enable IPC API; the
# setting is `api.enable_server` in kicad_common.json). This is the client: it
# attaches to the RUNNING editor and reads/edits the open document live, so a
# script no longer has to write .kicad_pcb / .kicad_sch behind KiCad's back and
# ask the user to reload. Both editors answer — pcbnew via API_HANDLER_PCB and
# eeschema via API_HANDLER_SCH — with item create/update/delete grouped into
# commits, so scripted edits land in the user's own undo stack.
#
# This is NOT the same thing as `pcbnew` SWIG bindings: those run inside pcbnew
# and only pcbnew. The ones here are a separate process talking over a socket.
#
# Built on `unstable.python3Packages` because 25.05 cannot satisfy the pins:
# it has zstandard 0.23 (needs >=0.25) and protobuf5 5.29.4 (needs >=5.29.6).
# Keeping the whole closure on one interpreter avoids mixing two python sets,
# same reasoning as kicad-mcp next door.
{ pkgs, ... }:
let
  py = pkgs.unstable.python3Packages;

  # nixpkgs ships a pre-0.9 snapshot (0.8.1-unstable-2025-05-14), but
  # kicad-python pins pynng >=0.9.0,<0.10.0. Keep nixpkgs' build recipe --
  # it already knows how to drive pynng's cmake/ninja nng build -- and move
  # only the source.
  pynng_0_9 = py.pynng.overridePythonAttrs (old: rec {
    version = "0.9.0";
    src = py.fetchPypi {
      pname = "pynng";
      inherit version;
      hash = "sha256-/Ng5q/gqKTT6jCf/V7V0tBgQRY41iVusYoiBTe+o+04=";
    };
    # pynng's sdist hard-pins `setuptools==75.3.2` in [build-system]; nixpkgs
    # ships 83. The pin is upstream reproducibility hygiene, not a real API
    # constraint, and the build otherwise completes -- nng and mbedtls are
    # vendored in the sdist, so there is no network fetch to worry about.
    postPatch = (old.postPatch or "") + ''
      substituteInPlace pyproject.toml \
        --replace-quiet 'setuptools==75.3.2' 'setuptools'
    '';

    # pynng vendors mbedtls and builds it with -Werror. That copy predates
    # GCC 15/16's -Wunterminated-string-initialization, so every TLS 1.3 key
    # label constant is a hard error on this toolchain.
    #
    # It has to go through NIX_CFLAGS_COMPILE, NOT setup.py's CMAKE_C_FLAGS:
    # cmake puts CMAKE_C_FLAGS FIRST and mbedtls appends its own -Werror
    # after, so a -Wno-error there is overridden. The cc-wrapper appends
    # NIX_CFLAGS_COMPILE last, which is the only slot that wins. Blanket
    # rather than per-diagnostic: this is third-party code we do not
    # maintain, and chasing each new GCC warning through it is not a job.
    #
    # SETUPTOOLS_SCM_PRETEND_VERSION has to be restated: pynng versions itself
    # from git, nixpkgs pins it through this variable, and inheriting old.env
    # wholesale carries the 0.8.1 value in while `version` above says 0.9.0 --
    # which the metadata check then rejects.
    env = (old.env or { }) // {
      SETUPTOOLS_SCM_PRETEND_VERSION = version;
      NIX_CFLAGS_COMPILE =
        toString [ (old.env.NIX_CFLAGS_COMPILE or "") "-Wno-error" ];
    };

    # The sdist's tests want a live socket; the import check below is enough
    # to prove the cffi extension and its bundled nng actually loaded.
    doCheck = false;
    pythonImportsCheck = [ "pynng" ];
  });
in
py.buildPythonPackage rec {
  pname = "kicad-python";
  version = "0.9.3";

  # From the WHEEL, not the sdist. Building from source would mean running
  # upstream's protobuf codegen (mypy-protobuf 3.6.*, protoletariat 3.3.*) to
  # regenerate the _pb2 stubs, and neither is in nixpkgs. The wheel is
  # py3-none-any -- pure python, no binary, no interpreter pin -- so there is
  # nothing architecture-specific being smuggled in, only the generated stubs.
  format = "wheel";

  src = py.fetchPypi {
    pname = "kicad_python";
    inherit version format;
    dist = "py3";
    python = "py3";
    abi = "none";
    platform = "any";
    hash = "sha256-nY2SKYZqhpdZX6HxE9K21OeeAonur7+pUChhJNqxsVI=";
  };

  dependencies = [
    py.jsonschema
    py.protobuf5
    pynng_0_9
    py.zstandard
  ];

  # Upstream pins protobuf <6; nixpkgs' default `protobuf` is 6.x, so the
  # runtime-deps check compares against the wrong package unless protobuf5 is
  # the one in scope. It is (above) -- this only silences the pin on the
  # *name*, which differs between PyPI (protobuf) and nixpkgs (protobuf5).
  pythonRelaxDeps = [ "protobuf" ];

  # UPSTREAM BUG, present in every release 0.8.0 -> 0.9.3: `kipy/schematic.py`,
  # `schematic_types.py` and `schematic_jobs.py` import PageSettings /
  # CustomProperty / JobResult from `kipy.common_types`, and those names exist
  # nowhere in the wheel -- not in common_types, not in the protos. So
  # `import kipy.schematic` raises ImportError. Verified by unpacking 0.8.0,
  # 0.9.0, 0.9.1, 0.9.2 and 0.9.3. Not patched here: inventing the missing
  # classes would be guessing at their shape.
  #
  # It costs less than it sounds. Those modules are a convenience wrapper; the
  # schematic protocol itself has no commands of its own (schematic_commands
  # .proto is empty but for its DESCRIPTOR). Schematic editing runs through the
  # GENERIC document commands in kipy.editor / common.commands.editor_commands
  # -- CreateItems, DeleteItems, GetItems, BeginCommit, EndCommit -- carrying
  # kipy.proto.schematic.schematic_types payloads, and eeschema implements
  # exactly those (API_HANDLER_SCH, handleCreateItems, handleBeginCommit).
  # kipy.board, kipy.editor and the KiCad client class all import fine.

  # Every test needs a running KiCad with the API server up, which a sandbox
  # has not got.
  doCheck = false;
  pythonImportsCheck = [ "kipy" ];

  meta = with pkgs.lib; {
    description = "Python bindings for the KiCad IPC API (kipy)";
    homepage = "https://gitlab.com/kicad/code/kicad-python";
    license = licenses.gpl3Plus;
    platforms = platforms.linux;
  };
}
