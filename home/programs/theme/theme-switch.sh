usage() {
  cat >&2 <<'USAGE'
usage: theme-switch <command>

  list                          theme names
  current                       the theme in effect
  apply <name> [--no-reload]    switch to a theme
  reapply [--no-reload]         regenerate the saved theme
  colors                        print the palette of the current theme
USAGE
  exit 2
}

has_theme() {
  jq -e --arg name "$1" 'has($name)' "$themes" >/dev/null
}

theme_field() {
  jq -r --arg name "$1" ".[\$name].$2 // empty" "$themes"
}

current_theme() {
  local saved
  saved=$(cat "$state_dir/current" 2>/dev/null || true)
  if [ -n "$saved" ] && has_theme "$saved"; then
    echo "$saved"
  else
    jq -r .default "$host"
  fi
}

run_matugen() {
  local name=$1
  shift
  matugen image "$(theme_field "$name" primary)" \
    --config "$matugen_config" \
    --mode dark \
    --type scheme-tonal-spot \
    --json hex \
    --contrast 0 \
    --lightness-dark 0 \
    --lightness-light 0 \
    --source-color-index "$(theme_field "$name" sourceColorIndex)" \
    --include-image-in-json=false \
    "$@"
}

# Generated files used to be store symlinks, and writing through one would
# fail on the read-only store.
drop_symlink() {
  if [ -L "$1" ]; then
    rm -f "$1"
  fi
}

# (monitor, image) pairs, one per line.
wallpaper_assignments() {
  local name=$1 primary secondary primary_monitor secondary_monitor
  primary=$(theme_field "$name" primary)
  secondary=$(theme_field "$name" secondary)
  primary_monitor=$(jq -r .monitors.primary "$host")
  secondary_monitor=$(jq -r '.monitors.secondary // empty' "$host")

  echo "$primary_monitor $primary"
  if [ -n "$secondary_monitor" ]; then
    echo "$secondary_monitor ${secondary:-$primary}"
  fi
}

write_hyprpaper_conf() {
  local monitor image
  mkdir -p "$(dirname "$hyprpaper_conf")"
  drop_symlink "$hyprpaper_conf"
  {
    while read -r monitor image; do
      printf 'wallpaper {\n    monitor = %s\n    path = %s\n    fit_mode = cover\n}\n\n' "$monitor" "$image"
    done < <(wallpaper_assignments "$1")
    echo 'splash = false'
  } >"$hyprpaper_conf"
}

generate() {
  local name=$1 output
  for output in "${outputs[@]}"; do
    drop_symlink "$output"
    mkdir -p "$(dirname "$output")"
  done
  run_matugen "$name" --quiet >/dev/null
  write_hyprpaper_conf "$name"
}

reload() {
  local name=$1 monitor image

  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    while read -r monitor image; do
      hyprctl hyprpaper wallpaper "$monitor,$image,cover" >/dev/null 2>&1 || true
    done < <(wallpaper_assignments "$name")
    # No `hyprctl reload`: Hyprland reloads itself when matugen rewrites the
    # required colors.lua, and a reload starts a fresh Lua state.
  fi

  if tmux has-session 2>/dev/null; then
    tmux source-file "$HOME/.config/tmux/tmux.conf" || true
  fi

  # nvim re-sources its colours on SIGUSR1.
  pkill -USR1 -u "$(id -u)" -x nvim || true
  # ghostty reloads its config on SIGUSR2 (GTK runtime). The binary is a
  # wrapper around .ghostty-wrapped, so the process name never reads
  # "ghostty"; the command line does.
  pkill -USR2 -u "$(id -u)" -f '^(/\S*/)?\.?ghostty(-wrapped)?( |$)' || true
}

apply() {
  local name=$1 reload_after=$2
  generate "$name"
  mkdir -p "$state_dir"
  printf '%s\n' "$name" >"$state_dir/current"
  if [ "$reload_after" = true ]; then
    reload "$name"
  fi
}

case "${1:-}" in
  list)
    jq -r 'keys[]' "$themes"
    ;;
  current)
    current_theme
    ;;
  apply)
    [ $# -ge 2 ] && [ $# -le 3 ] || usage
    reload_after=true
    case "${3:-}" in
      "") ;;
      --no-reload) reload_after=false ;;
      *) usage ;;
    esac
    if ! has_theme "$2"; then
      echo "theme-switch: unknown theme '$2' (known: $(jq -r 'keys | join(", ")' "$themes"))" >&2
      exit 1
    fi
    apply "$2" "$reload_after"
    ;;
  reapply)
    [ $# -le 2 ] || usage
    reload_after=true
    case "${2:-}" in
      "") ;;
      --no-reload) reload_after=false ;;
      *) usage ;;
    esac
    apply "$(current_theme)" "$reload_after"
    ;;
  colors)
    run_matugen "$(current_theme)" --dry-run --show-colors
    ;;
  *)
    usage
    ;;
esac
