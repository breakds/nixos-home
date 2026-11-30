{ config, lib, pkgs, osConfig, ... }:

let
  niri-session-menu = pkgs.writeShellScriptBin "niri-session-menu" ''
    choice=$(printf "lock\nexit\nreboot\npoweroff" | ${pkgs.fuzzel}/bin/fuzzel --dmenu -p "Session: ")
    case "$choice" in
      lock) ${lib.getExe pkgs.noctalia} msg session lock ;;
      exit) niri msg action quit ;;
      reboot) systemctl reboot ;;
      poweroff) systemctl poweroff ;;
    esac
  '';

  niri-screen-record = pkgs.writeShellApplication {
    name = "niri-screen-record";
    runtimeInputs = with pkgs; [ procps slurp wl-screenrec ];
    text = ''
      if pgrep -x wl-screenrec > /dev/null; then
        pkill -x wl-screenrec
      else
        mkdir -p "$HOME/syncthing/workspace/screenclips"
        filename="$(hostname)_$(date +%Y%m%d_%H%M%S).mp4"
        geometry="$(slurp)"
        if [ -n "$geometry" ]; then
          wl-screenrec --low-power=off -g "$geometry" -f "$HOME/syncthing/workspace/screenclips/$filename" &
          disown
        fi
      fi
    '';
  };
in {
  config = lib.mkIf osConfig.programs.niri.enable {
    xdg.configFile."niri/config.kdl".source = pkgs.substitute {
      src = ./config.kdl;
      substitutions = [ "--replace-fail" "@hostname@" osConfig.networking.hostName ];
    };
    xdg.configFile."noctalia/config.toml".source = ./noctalia.toml;
    xdg.configFile."noctalia/palettes/Break.json".source = ./palette.json;

    home.packages = with pkgs; [
      fuzzel
      noctalia
      niri-session-menu
      niri-screen-record
    ];
  };
}
