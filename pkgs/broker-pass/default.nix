{ lib, pkgs, writeShellApplication, symlinkJoin }:

let
  stores = {
    host = "dccc-pass";
    lets-psynk = "psynk-pass";
    personal-box = "personal-pass";
  };
  commands = [ "ls" "show" "insert" "edit" "sync" ];
  # Both bash and zsh accept these associative array entries.
  storeMap = lib.concatStringsSep " " (lib.mapAttrsToList (name: repo: "[${name}]=${repo}") stores);
  completion = pkgs.replaceVars ./_broker-pass {
    inherit storeMap;
    commands = lib.concatStringsSep " " commands;
  };
  cli = writeShellApplication {
    name = "broker-pass";
    runtimeInputs = with pkgs; [ coreutils git openssh util-linux ];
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
