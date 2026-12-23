usage() {
  cat >&2 <<EOF2
Usage: concept-link                    link the .concept folder of every repository in the dev tree
       concept-link init [dir]         link the repository containing dir, creating its .concept when missing
       concept-link repo <dir>         link one repository, only when it already has a concept
       concept-link add <folder>       keep any other folder in the dev tree in the store as well
       concept-link moved <old> <new>  follow a repository that moved inside the dev tree

Concepts live in $store_root/<path under $dev_root>/.concept and the repository holds a symlink
to that folder. A .concept folder still inside a repository is moved there first. Folders added
with add live at $store_root/<path under $dev_root> and are listed in $manifest, so every
machine links them too.
EOF2
}

dev_root=${CONCEPT_DEV_ROOT:-$HOME/dev}
store_root=${CONCEPT_STORE_ROOT:-$HOME/Nextcloud/concepts}
manifest=$store_root/linked

die() {
  echo "concept-link: $*" >&2
  exit 1
}

relative() {
  local repo=$1
  case /$repo/ in
    */.worktrees/*) die "$repo is a worktree, link its main checkout" ;;
  esac
  case $repo/ in
    "$dev_root"/?*/) printf '%s' "${repo#"$dev_root"/}" ;;
    *) die "$repo is not under $dev_root" ;;
  esac
}

store_for() {
  local rel
  rel=$(relative "$1")
  printf '%s/%s/.concept' "$store_root" "$rel"
}

link_folder() {
  local link=$1 store=$2 create=$3
  if [ -L "$link" ]; then
    if [ "$(readlink "$link")" != "$store" ]; then
      echo "concept-link: $link points to $(readlink "$link"), not $store" >&2
      return 1
    fi
    return 0
  fi
  if [ -d "$link" ]; then
    if [ -e "$store" ]; then
      echo "concept-link: both $link and $store exist, merge them by hand" >&2
      return 1
    fi
    mkdir -p "$(dirname "$store")"
    mv "$link" "$store"
    echo "moved $link -> $store" >&2
  elif [ -e "$link" ]; then
    echo "concept-link: $link is not a folder" >&2
    return 1
  elif [ ! -d "$store" ]; then
    [ "$create" = yes ] || return 0
    mkdir -p "$store"
  fi
  ln -s "$store" "$link"
  echo "linked $link" >&2
}

link_one() {
  link_folder "$1/.concept" "$(store_for "$1")" "$2"
}

record() {
  mkdir -p "$store_root"
  touch "$manifest"
  grep -qxF "$1" "$manifest" || printf '%s\n' "$1" >>"$manifest"
}

add_folder() {
  local path rel
  path=$(realpath -s "$1")
  [ "$(basename "$path")" != .concept ] || die "use init for a .concept folder"
  rel=$(relative "$path")
  link_folder "$path" "$store_root/$rel" yes
  record "$rel"
}

link_recorded() {
  local rel failed=0
  [ -f "$manifest" ] || return 0
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    if [ -d "$(dirname "$dev_root/$rel")" ]; then
      link_folder "$dev_root/$rel" "$store_root/$rel" no || failed=1
    fi
  done <"$manifest"
  return "$failed"
}

link_all() {
  local dir rel failed=0
  while IFS= read -r -d '' dir; do
    link_one "${dir%/.concept}" no || failed=1
  done < <(find "$dev_root" \( -name .git -o -name node_modules -o -name .worktrees \) -prune \
    -o -name .concept -type d -prune -print0 2>/dev/null)
  if [ -d "$store_root" ]; then
    while IFS= read -r -d '' dir; do
      rel=${dir#"$store_root"/}
      rel=${rel%/.concept}
      if [ -d "$dev_root/$rel" ]; then
        link_one "$dev_root/$rel" no || failed=1
      fi
    done < <(find "$store_root" -name .concept -type d -prune -print0)
  fi
  link_recorded || failed=1
  return "$failed"
}

toplevel() {
  git -C "$1" rev-parse --show-toplevel 2>/dev/null || die "not inside a git repository: $1"
}

move_concept() {
  local old=$1 new=$2 old_store new_store
  old_store=$(store_for "$old")
  new_store=$(store_for "$new")
  if [ ! -d "$old_store" ]; then
    link_one "$new" no
    return
  fi
  [ -e "$new_store" ] && die "$new_store already exists"
  mkdir -p "$(dirname "$new_store")"
  mv "$old_store" "$new_store"
  rmdir -p --ignore-fail-on-non-empty "$(dirname "$old_store")" 2>/dev/null || true
  if [ -L "$new/.concept" ]; then
    rm "$new/.concept"
  fi
  ln -s "$new_store" "$new/.concept"
  echo "moved $old_store -> $new_store" >&2
}

move_recorded() {
  local old_rel new_rel rel target next
  [ -f "$manifest" ] || return 0
  old_rel=$(relative "$1")
  new_rel=$(relative "$2")
  next=$(mktemp "$manifest.XXXXXX")
  while IFS= read -r rel; do
    case $rel/ in
      "$old_rel"/*)
        target=$new_rel${rel#"$old_rel"}
        if [ -d "$store_root/$rel" ]; then
          [ ! -e "$store_root/$target" ] || die "$store_root/$target already exists"
          mkdir -p "$(dirname "$store_root/$target")"
          mv "$store_root/$rel" "$store_root/$target"
          rmdir -p --ignore-fail-on-non-empty "$(dirname "$store_root/$rel")" 2>/dev/null || true
          echo "moved $store_root/$rel -> $store_root/$target" >&2
        fi
        if [ -L "$dev_root/$target" ]; then
          rm "$dev_root/$target"
        fi
        link_folder "$dev_root/$target" "$store_root/$target" no
        printf '%s\n' "$target" >>"$next"
        ;;
      *) printf '%s\n' "$rel" >>"$next" ;;
    esac
  done <"$manifest"
  mv "$next" "$manifest"
}

follow_move() {
  move_concept "$1" "$2"
  move_recorded "$1" "$2"
}

command=${1:-}
case $command in
  "") link_all ;;
  init | repo)
    [ "$command" = init ] || [ $# -eq 2 ] || { usage; exit 1; }
    repo=$(toplevel "${2:-.}")
    link_one "$repo" "$([ "$command" = init ] && echo yes || echo no)"
    ;;
  add) [ $# -eq 2 ] || { usage; exit 1; }; add_folder "$2" ;;
  moved) [ $# -eq 3 ] || { usage; exit 1; }; follow_move "$2" "$3" ;;
  *) usage; exit 1 ;;
esac
