{ lib, pkgs, writeShellApplication, symlinkJoin }:

let
  stores = {
    host = "dccc-pass";
    lets-psynk = "psynk-pass";
    personal-box = "personal-pass";
  };
  commands = [ "ls" "show" "insert" "edit" "mv" "rm" "otp" "sync" ];
  pass = pkgs.pass.withExtensions (exts: [
    (exts.pass-otp.overrideAttrs (old: {
      patchPhase = old.patchPhase + ''
        patch -p1 < ${./pass-otp.patch}
      '';
    }))
  ]);
  # Both bash and zsh accept these associative array entries.
  storeMap = lib.concatStringsSep " " (lib.mapAttrsToList (name: repo: "[${name}]=${repo}") stores);
  completion = pkgs.replaceVars ./_broker-pass {
    inherit storeMap;
    commands = lib.concatStringsSep " " commands;
  };
  cli = writeShellApplication {
    name = "broker-pass";
    runtimeInputs = [ pass ] ++ (with pkgs; [ coreutils git openssh util-linux ]);
    text = ''
      declare -A stores=(${storeMap})
      commands='${lib.concatStringsSep " " commands}'
    '' + builtins.readFile ./broker-pass.sh;
  };
in symlinkJoin {
  name = "broker-pass";
  paths = [ cli ];
  postBuild = ''
    install -Dm444 ${completion} "$out/share/zsh/site-functions/_broker-pass"
  '';
}
