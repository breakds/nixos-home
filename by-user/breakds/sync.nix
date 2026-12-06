{ pkgs, lib, ... }:

# 1. Placed after `writeBoundary` because the block may have side
#    effect of creating new files.
#
# 2. Need to specify a ssh binary to use
let cloneRepo = { source, path } : lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [[ ! -d "$HOME/${path}" ]]; then
        GIT_SSH_COMMAND="${pkgs.openssh}/bin/ssh -i /home/breakds/.ssh/breakds_malenia -o IdentitiesOnly=yes" ${pkgs.git}/bin/git clone ${source} $HOME/${path}
      fi
    '';

    clonePythonTypeStubs = { source, path } : lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [[ ! -d "$HOME/.local/share/pytypestubs/${path}" ]]; then
        mkdir -p $HOME/.local/share/pytypestubs
        GIT_SSH_COMMAND="${pkgs.openssh}/bin/ssh -i /home/breakds/.ssh/breakds_malenia -o IdentitiesOnly=yes" ${pkgs.git}/bin/git clone ${source} \
          $HOME/.local/share/pytypestubs/${path}
      fi
    '';

in {
  home.activation.initSharedInbox = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ -d "$HOME/syncthing/workspace" ]]; then
      run mkdir -p "$HOME/syncthing/workspace/inbox"
      if [[ ! -e "$HOME/inbox" && ! -L "$HOME/inbox" ]]; then
        run ln -sT "$HOME/syncthing/workspace/inbox" "$HOME/inbox"
      fi
    fi
  '';

  home.activation.initPasswordStore = cloneRepo {
    source = "git@github.com:breakds/PastOre.git";
    path = ".password-store";
  };

  home.activation.initEmacs = cloneRepo {
    source = "git@github.com:breakds/emacs.d.git";
    path = ".emacs.d";
  };

  home.activation.cloneTypeshed = clonePythonTypeStubs {
    source = "https://github.com/python/typeshed";
    path = "typeshed";
  };

  home.activation.cloneMSPythonTypeStubs = clonePythonTypeStubs {
    source = "https://github.com/microsoft/python-type-stubs";
    path = "python-type-stubs";
  };
}
