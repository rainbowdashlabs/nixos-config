usage() {
  cat >&2 <<EOF
Usage: git place clone <url>   clone into the dev tree, asking work/private and a category
       git place clone-here <git clone arguments>
                               clone exactly as git clone does, and record the result
       git place move          move the current repository to another category
       git place remove [dir]  delete a repository whose work is all pushed, and its manifest entry
       git place sync          clone every repository of the manifest that is missing here
       git place scan          record every repository of the dev tree in the manifest

Work:    $work_root/[category/]<repo>
Private: $private_root/<owner>/[category/]<repo>

Clone and move keep the manifest (\$GIT_PLACE_MANIFEST, one "path<TAB>remote" per line) current,
so every machine rebuilds the same layout with sync. Clone, move and sync also link the
repository's concept folder with concept-link. Clone-here records only clones in the dev tree that
have a remote address, and leaves out hidden folders and clones inside another repository. The final path is printed on stdout, everything
else goes to stderr.

Every change to the manifest is committed in the repository that holds it, without pushing. The
commit contains only the manifest.

Remove takes the current repository when no directory is given, and asks before deleting. It refuses
uncommitted changes, stashes, unpushed commits and linked worktrees, in submodules too. For a
repository that is already gone it only drops the manifest entry. Concepts stay in the store.
EOF
}

dev_root=${GIT_PLACE_ROOT:-$HOME/dev}
work_root=$dev_root/work
private_root=$dev_root/private
manifest=${GIT_PLACE_MANIFEST:-}

record() {
  local rel=$1 url=$2 old=${3:-}
  [ -n "$manifest" ] || return 0
  mkdir -p "$(dirname "$manifest")"
  touch "$manifest"
  {
    awk -F '\t' -v rel="$rel" -v old="$old" '$1 != rel && $1 != old' "$manifest"
    [ -z "$url" ] || printf '%s\t%s\n' "$rel" "$url"
  } | sort -u >"$manifest.tmp"
  mv "$manifest.tmp" "$manifest"
}

commit_manifest() {
  local message=$1 dir file
  [ -n "$manifest" ] && [ -f "$manifest" ] || return 0
  dir=$(dirname "$manifest")
  file=$(basename "$manifest")
  git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || return 0
  [ -n "$(git -C "$dir" status --porcelain -- "$file")" ] || return 0
  if ! git -C "$dir" symbolic-ref -q HEAD >/dev/null; then
    echo "git place: manifest not committed, $dir is not on a branch" >&2
    return 0
  fi
  if ! git -C "$dir" add -- "$file" >&2; then
    echo "git place: manifest not committed, cannot stage $manifest" >&2
  elif git -C "$dir" commit --quiet --only -m "$message" -- "$file" >&2; then
    echo "committed the manifest: $message" >&2
  elif git -C "$dir" commit --quiet --no-gpg-sign --only -m "$message" -- "$file" >&2; then
    echo "committed the manifest unsigned: $message" >&2
  else
    echo "git place: could not commit $manifest" >&2
  fi
}

remote_of() {
  git -C "$1" remote get-url origin 2>/dev/null || true
}

repositories() {
  find "$dev_root" \( -name node_modules -o \( -name '.?*' ! -name .git \) \) -prune \
    -o -name .git -type d -printf '%h\n' -prune 2>/dev/null | sort
}

die() {
  echo "git place: $*" >&2
  exit 1
}

pick() {
  local prompt=$1
  shift
  printf '%s\n' "$@" | fzf --height=~15 --layout=reverse --prompt="$prompt> "
}

parse_url() {
  local path=$1
  path=${path%/}
  path=${path%.git}
  case $path in
    *://*) path=${path#*://}; path=${path#*/} ;;
    *@*:*) path=${path#*:} ;;
    *@*/*) path=${path#*/} ;;
    *) die "not a git url: $1" ;;
  esac
  repo=${path##*/}
  owner=${path%/*}
  [ -n "$repo" ] && [ "$owner" != "$path" ] || die "cannot read owner and repository from: $1"
  owner=${owner##*/}
}

categories() {
  local base=$1
  local repo_path
  [ -d "$base" ] || return 0
  find "$base" -mindepth 1 -maxdepth 4 \
    \( -name '.*' -prune \) -o \
    \( -type d -exec test -e '{}/.git' \; -printf '%P\n' -prune \) |
    while IFS= read -r repo_path; do
      while [ "$repo_path" != "${repo_path%/*}" ]; do
        repo_path=${repo_path%/*}
        printf '%s\n' "$repo_path"
      done
    done | sort -u
}

choose_kind() {
  pick "work or private" private work || die "aborted"
}

choose_category() {
  local base=$1 out status query choice
  local -a existing
  mapfile -t existing < <(categories "$base")
  status=0
  out=$(printf '%s\n' "(none)" "${existing[@]}" |
    fzf --height=~15 --layout=reverse --print-query \
      --prompt="category> " --header="pick one, or type a new name") || status=$?
  [ "$status" -le 1 ] || die "aborted"
  query=$(sed -n 1p <<<"$out")
  choice=$(sed -n 2p <<<"$out")
  if [ -z "$choice" ]; then
    choice=$query
  fi
  [ "$choice" = "(none)" ] && choice=
  choice=${choice#/}
  choice=${choice%/}
  case "/$choice/" in
    */../* | */./*) die "invalid category: $choice" ;;
  esac
  printf '%s' "$choice"
}

base_for() {
  local kind=$1
  if [ "$kind" = work ]; then
    printf '%s' "$work_root"
  else
    printf '%s/%s' "$private_root" "$owner"
  fi
}

target_in() {
  local base=$1 category=$2
  if [ -n "$category" ]; then
    printf '%s/%s/%s' "$base" "$category" "$repo"
  else
    printf '%s/%s' "$base" "$repo"
  fi
}

cmd_clone() {
  [ $# -eq 1 ] || { usage; exit 1; }
  local url=$1 kind base category target
  parse_url "$url"
  kind=$(choose_kind)
  base=$(base_for "$kind")
  category=$(choose_category "$base")
  target=$(target_in "$base" "$category")
  [ -e "$target" ] && die "already exists: $target"
  mkdir -p "$(dirname "$target")"
  if ! git clone "$url" "$target" >&2; then
    rmdir -p --ignore-fail-on-non-empty "$(dirname "$target")" 2>/dev/null || true
    exit 1
  fi
  record "${target#"$dev_root"/}" "$url"
  commit_manifest "Add ${target#"$dev_root"/} to dev tree"
  concept-link repo "$target" || true
  printf '%s\n' "$target"
}

record_clone() {
  local target=$1 rel url
  case $target in
    "$dev_root"/?*) rel=${target#"$dev_root"/} ;;
    *) return 0 ;;
  esac
  case /$rel in
    */.*) return 0 ;;
  esac
  if git -C "$(dirname "$target")" rev-parse --git-dir >/dev/null 2>&1; then
    return 0
  fi
  url=$(remote_of "$target")
  case $url in
    /* | file:* | "") return 0 ;;
  esac
  record "$rel" "$url"
  echo "recorded $rel in the manifest" >&2
  commit_manifest "Add $rel to dev tree"
  concept-link repo "$target" || true
}

cmd_clone_here() {
  local arg name dir
  local -a candidates=()
  for arg in "$@"; do
    case $arg in
      -* | "") continue ;;
    esac
    name=${arg%/}
    name=${name%.git}
    name=${name##*[/:]}
    for dir in "$arg" "$name"; do
      if [ -n "$dir" ] && [ ! -e "$dir/.git" ]; then
        candidates+=("$dir")
      fi
    done
  done
  git clone "$@" || return
  for dir in "${candidates[@]}"; do
    if [ -d "$dir/.git" ]; then
      record_clone "$(realpath -s -- "$dir")"
      return 0
    fi
  done
}

cmd_move() {
  [ $# -eq 0 ] || { usage; exit 1; }
  local current base category target
  current=$(git rev-parse --show-toplevel 2>/dev/null) || die "not inside a git repository"
  repo=${current##*/}
  case $current/ in
    "$work_root"/*) base=$work_root ;;
    "$private_root"/*/*)
      owner=${current#"$private_root"/}
      owner=${owner%%/*}
      base=$private_root/$owner
      ;;
    *) die "$current is not under $work_root or $private_root" ;;
  esac
  category=$(choose_category "$base")
  target=$(target_in "$base" "$category")
  [ "$target" = "$current" ] && { printf '%s\n' "$target"; return; }
  [ -e "$target" ] && die "already exists: $target"
  mkdir -p "$(dirname "$target")"
  mv "$current" "$target"
  rmdir -p --ignore-fail-on-non-empty "$(dirname "$current")" 2>/dev/null || true
  echo "moved $current -> $target" >&2
  record "${target#"$dev_root"/}" "$(remote_of "$target")" "${current#"$dev_root"/}"
  commit_manifest "Move ${current#"$dev_root"/} to ${target#"$dev_root"/} in dev tree"
  concept-link moved "$current" "$target" || true
  printf '%s\n' "$target"
}

unsaved_in() {
  local dir=$1 changes stashes unpushed branches head=
  local -a published
  git -C "$dir" fetch --quiet --all --prune >&2 || die "cannot fetch $dir, so its work cannot be checked"
  mapfile -t published < <(git -C "$dir" ls-remote --tags --refs origin 2>/dev/null | cut -f1)
  if git -C "$dir" rev-parse --quiet --verify HEAD >/dev/null; then
    head=HEAD
  fi

  changes=$(git -C "$dir" status --porcelain --untracked-files=normal --ignore-submodules=none) ||
    die "cannot read the status of $dir"
  stashes=$(git -C "$dir" stash list) || die "cannot read the stashes of $dir"
  unpushed=$(git -C "$dir" rev-list --count --ignore-missing --branches --tags ${head:+"$head"} \
    --not --remotes "${published[@]}") || die "cannot compare $dir with its remote"

  [ -z "$changes" ] || printf '%s: uncommitted changes\n%s\n' "$dir" "$changes"
  [ -z "$stashes" ] || printf '%s: stashes\n%s\n' "$dir" "$stashes"
  if [ "$unpushed" -gt 0 ]; then
    branches=$(git -C "$dir" for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads |
      while read -r branch track; do
        [ "$(git -C "$dir" rev-list --count "refs/heads/$branch" --not --remotes)" -eq 0 ] ||
          printf '  %s %s\n' "$branch" "$track"
      done)
    printf '%s: %s unpushed commits\n%s\n' "$dir" "$unpushed" "$branches"
  fi
}

linked_worktrees() {
  local main=$1 line
  git -C "$main" worktree list --porcelain | while IFS= read -r line; do
    case $line in
      "worktree $main") ;;
      "worktree "*) [ ! -d "${line#worktree }" ] || printf '%s\n' "${line#worktree }" ;;
    esac
  done
}

existing_parent() {
  local dir
  dir=$(dirname "$1")
  while [ ! -d "$dir" ]; do
    dir=$(dirname "$dir")
  done
  printf '%s\n' "$dir"
}

forget() {
  local target=$1 rel=${1#"$dev_root"/}
  [ -n "$manifest" ] && [ -f "$manifest" ] || die "no such repository: $target"
  cut -f1 "$manifest" | grep -qxF -- "$rel" || die "neither on disk nor in the manifest: $target"
  record "$rel" ""
  commit_manifest "Remove $rel from dev tree"
  echo "$target is already gone, dropped it from the manifest" >&2
  existing_parent "$target"
}

cmd_remove() {
  [ $# -le 1 ] || { usage; exit 1; }
  local target toplevel submodules dir found problems="" worktrees ignored answer
  if [ $# -eq 1 ]; then
    target=$(realpath -ms -- "$1")
  else
    target=$(git rev-parse --show-toplevel 2>/dev/null) || die "not inside a git repository"
  fi
  case $target in
    "$dev_root"/?*) ;;
    *) die "$target is not under $dev_root" ;;
  esac
  if [ ! -e "$target" ]; then
    forget "$target"
    return
  fi
  toplevel=$(git -C "$target" rev-parse --show-toplevel 2>/dev/null) || die "not a git repository: $target"
  [ "$toplevel" = "$target" ] || die "$target is not the root of a repository"
  [ -d "$target/.git" ] || die "$target is a worktree or a submodule"
  [ -n "$(remote_of "$target")" ] || die "$target has no origin, its work exists only here"

  worktrees=$(linked_worktrees "$target") || die "cannot list the worktrees of $target"
  [ -z "$worktrees" ] || die "$target has linked worktrees, remove them first:"$'\n'"$worktrees"

  submodules=$(git -C "$target" submodule foreach --quiet --recursive pwd) ||
    die "cannot list the submodules of $target"
  while IFS= read -r dir; do
    found=$(unsaved_in "$dir") || exit 1
    problems+=${found:+$found$'\n'}
  done <<<"$target${submodules:+$'\n'$submodules}"
  [ -z "$problems" ] || die "not removed, there is work that exists only here"$'\n'"$problems"

  ignored=$(git -C "$target" status --porcelain --ignored | sed -n 's/^!! /  /p')
  if [ -n "$ignored" ]; then
    printf 'Ignored files that are deleted as well:\n%s\n' "$ignored" >&2
  fi
  printf 'Delete %s? [y/N] ' "$target" >&2
  read -r answer || answer=
  case $answer in
    y | Y | yes) ;;
    *) die "aborted" ;;
  esac

  cd "$dev_root"
  rm -rf -- "$target"
  record "${target#"$dev_root"/}" ""
  commit_manifest "Remove ${target#"$dev_root"/} from dev tree"
  rmdir -p --ignore-fail-on-non-empty "$(dirname "$target")" 2>/dev/null || true
  echo "removed $target" >&2
  existing_parent "$target"
}

cmd_sync() {
  [ $# -eq 0 ] || { usage; exit 1; }
  [ -n "$manifest" ] || die "GIT_PLACE_MANIFEST is not set"
  [ -f "$manifest" ] || die "no manifest at $manifest"
  local rel url target failed=0
  while IFS=$'\t' read -r rel url; do
    [ -n "$rel" ] && [ -n "$url" ] || continue
    target=$dev_root/$rel
    [ -e "$target" ] && continue
    mkdir -p "$(dirname "$target")"
    if git clone "$url" "$target" >&2; then
      concept-link repo "$target" || true
    else
      echo "git place: could not clone $url into $target" >&2
      failed=1
    fi
  done <"$manifest"
  concept-link || true
  return "$failed"
}

cmd_scan() {
  [ $# -eq 0 ] || { usage; exit 1; }
  [ -n "$manifest" ] || die "GIT_PLACE_MANIFEST is not set"
  local dir url count=0
  while IFS= read -r dir; do
    url=$(remote_of "$dir")
    if [ -z "$url" ]; then
      echo "git place: no origin, not recorded: $dir" >&2
      continue
    fi
    record "${dir#"$dev_root"/}" "$url"
    count=$((count + 1))
  done < <(repositories)
  echo "recorded $count repositories in $manifest" >&2
  commit_manifest "Update dev tree manifest"
}

case ${1:-} in
  clone) shift; cmd_clone "$@" ;;
  clone-here) shift; cmd_clone_here "$@" ;;
  move) shift; cmd_move "$@" ;;
  remove) shift; cmd_remove "$@" ;;
  sync) shift; cmd_sync "$@" ;;
  scan) shift; cmd_scan "$@" ;;
  *) usage; exit 1 ;;
esac
