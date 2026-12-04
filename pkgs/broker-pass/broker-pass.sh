usage() {
  printf 'Usage: broker-pass <%s> <%s> [pass arguments]\n' "${!stores[*]}" "$commands" >&2
  printf '       broker-pass <store> otp [code] <entry>\n       broker-pass <store> otp <insert|append|uri|validate> [arguments]\n' >&2
  exit "${1:-2}"
}

[[ ${1:-} != --help ]] || usage 0
(( $# >= 2 )) || usage
broker=$1
action=$2
shift 2
[[ -n $broker ]] || usage
repo=${stores[$broker]:-}
[[ -n $repo ]] || usage
case $action in
  ls|show|edit|insert|mv|rm) ;;
  otp)
    (( $# )) || usage
    case $1 in
      code|insert|append|uri|validate) ;;
      *) set -- code "$@" ;;
    esac
    export PASSWORD_STORE_ENABLE_EXTENSIONS=false
    ;;
  sync) (( $# == 0 )) || usage ;;
  *) usage ;;
esac

export PASSWORD_STORE_DIR="$HOME/.local/share/$repo"
unset PASSWORD_STORE_KEY
url="ssh://forgejo@git.breakds.org/breakds/$repo.git"
umask 077
mkdir -p "$HOME/.local/share"
exec 9>"$PASSWORD_STORE_DIR.lock"
flock 9
if [[ ! -e $PASSWORD_STORE_DIR ]]; then
  git clone "$url" "$PASSWORD_STORE_DIR"
fi
cd "$PASSWORD_STORE_DIR"
if [[ $(git rev-parse --show-toplevel) != "$(pwd -P)" ||
      $(git remote get-url --all origin) != "$url" ||
      $(git remote get-url --push --all origin) != "$url" || ! -s .gpg-id ]]; then
  echo "Expected the $repo checkout with origin $url in $PASSWORD_STORE_DIR" >&2
  exit 1
fi

case "$action:${1:-}" in
  ls:*|show:*|otp:uri|otp:validate) pass "$action" "$@" 9>&-; exit ;;
  otp:code)
    # HOTP advances a stored counter. Retry on the publish path before changing it.
    result=0
    BROKER_PASS_READ_ONLY=1 pass otp "$@" 9>&- || result=$?
    (( result == 75 )) || exit "$result"
    ;;
esac

branch=$(git symbolic-ref --short HEAD)
default_branch=$(git ls-remote --symref origin HEAD | sed -n 's@^ref: refs/heads/\([^[:space:]]*\)[[:space:]]HEAD$@\1@p')
if [[ $(git rev-parse --symbolic-full-name '@{u}') != "refs/remotes/origin/$branch" ||
      $branch != "$default_branch" ||
      -n $(git status --porcelain) ]]; then
  echo 'Use a clean checkout on the tracked default branch before publishing.' >&2
  exit 1
fi
broker_pass_publish() {
  local -a sync_command
  if ! git push origin "HEAD:refs/heads/$branch"; then
    echo "Push failed. Your commit is local. Retry with broker-pass $broker sync." >&2
    exit 1
  fi

  # Only malenia has the SSH identities and host aliases for the boxes.
  case $broker in
    host) sync_command=(dccc secret sync) ;;
    personal-box) sync_command=(ssh -F /etc/ssh/ssh_config dccc-box-personal dccc secret sync) ;;
    lets-psynk) sync_command=(ssh -F /etc/ssh/ssh_config dccc-box-lets-psynk dccc secret sync) ;;
  esac
  if [[ $(uname -n) != malenia ]]; then
    sync_command=(ssh malenia-home "${sync_command[@]}")
  fi
  if ! "${sync_command[@]}"; then
    echo "Pushed. Broker sync failed. Retry with broker-pass $broker sync." >&2
    exit 1
  fi
}

git pull --ff-only origin "$branch" >&2
if [[ $action == otp && $1 == code ]]; then
  export broker branch
  export -f broker_pass_publish
  BROKER_PASS_READ_ONLY=0 pass otp "$@" 9>&-
  exit
fi
if [[ $action != sync ]]; then
  pass "$action" "$@" 9>&-
fi
broker_pass_publish
