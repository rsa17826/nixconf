#!/usr/bin/env zsh

# @regex (?<!/)rm
# @replace /run/current-system/sw/bin/rm
# @endregex

# shellcheck disable=SC1071
ZSH_COMMAND_TIME_COLOR="yellow"
ZSH_COMMAND_TIME_MIN_SECONDS=3
ZSH_COMMAND_TIME_ECHO=1

setopt HIST_IGNORE_DUPS
setopt HIST_FIND_NO_DUPS
setopt INTERACTIVE_COMMENTS

bindkey '^[[A' history-beginning-search-backward
bindkey '^[[B' history-beginning-search-forward
bindkey "$terminfo[kcuu1]" history-beginning-search-backward
bindkey "$terminfo[kcud1]" history-beginning-search-forward

zsh-history-cleanup-hook() { return 0; }
autoload -Uz add-zsh-hook
add-zsh-hook preexec zsh-history-cleanup-hook

bindkey "\e[1;5D" backward-word
bindkey "\e[1;5C" forward-word
bindkey "\e[1;6D" backward-word
bindkey "\e[1;6C" forward-word
bindkey '^H' backward-kill-word
bindkey '^[d' kill-word
bindkey "\e[3;5~" kill-word
bindkey '^[[Z' reverse-menu-complete
[[ -n "$ZSH_VERSION" ]] && zmodload zsh/datetime

TIMER_PID_FILE="/tmp/termbar_timer_${USER}_$$.pid"
TIMER_START_FILE="/tmp/termbar_timer_start_${USER}_$$.txt"
# Shared ownership file — whichever shell most recently ran a command owns the display.
# Derived from TERMBAR_STATUS_FILE so it's scoped to this termbar session.
TERMBAR_OWNER_FILE="${TERMBAR_STATUS_FILE:+${TERMBAR_STATUS_FILE}.owner}"

# Write to the termbar status file (no-op if not running under termbar)
function _set_status() {
  [[ -n "$TERMBAR_STATUS_FILE" ]] && echo "$1" >|"$TERMBAR_STATUS_FILE"
}

_set_status "0s 000ms"

function format_duration() {
  local delta=$1
  integer d=$delta
  integer h=$((d / 3600))
  integer m=$(((d % 3600) / 60))
  integer s=$((d % 60))
  integer ms=$(((delta - d) * 1000))

  if ((h > 0)); then
    printf "%dh %02dm %02ds %03dms" $h $m $s $ms
  elif ((m > 0)); then
    printf "%dm %02ds %03dms" $m $s $ms
  else
    printf "%ds %03dms" $s $ms
  fi
}

function preexec() {
  if [[ -s "$TIMER_PID_FILE" ]]; then
    local old_pid=$(<"$TIMER_PID_FILE")
    [[ -n "$old_pid" ]] && kill -9 "$old_pid" 2>/dev/null
    /run/current-system/sw/bin/rm -f "$TIMER_PID_FILE"
  fi

  [[ -n "$TERMBAR_OWNER_FILE" ]] && echo "$$" >|"$TERMBAR_OWNER_FILE"

  local start_time=$EPOCHREALTIME
  local parent_pid=$$

  echo "$start_time" >|"$TIMER_START_FILE"
  unsetopt MONITOR 2>/dev/null

  (
    trap "exit" INT TERM EXIT
    while true; do
      kill -0 $parent_pid 2>/dev/null || exit

      if [[ -n "$TERMBAR_OWNER_FILE" ]] && [[ "$(<"$TERMBAR_OWNER_FILE")" != "$$" ]]; then
        sleep 0.1
        continue
      fi

      local now=$EPOCHREALTIME
      local delta=$((now - start_time))
      _set_status "$(format_duration $delta)"

      sleep 0.05
    done
  ) >/dev/null 2>&1 &|

  echo $! >|"$TIMER_PID_FILE"
  setopt MONITOR 2>/dev/null
}

function zsh-timer-exit-cleanup() {
  if [[ -s "$TIMER_PID_FILE" ]]; then
    local _pid=$(cat "$TIMER_PID_FILE" 2>/dev/null)
    [[ -n "$_pid" ]] && kill -9 "$_pid" 2>/dev/null
    /run/current-system/sw/bin/rm -f "$TIMER_PID_FILE"
  fi
  /run/current-system/sw/bin/rm -f "$TIMER_START_FILE"
  # Release display ownership only if this shell still holds it, so the
  # parent shell's timer can resume once we exit.
  if [[ -n "$TERMBAR_OWNER_FILE" ]] &&
    [[ "$(cat "$TERMBAR_OWNER_FILE" 2>/dev/null)" == "$$" ]]; then
    /run/current-system/sw/bin/rm -f "$TERMBAR_OWNER_FILE"
  fi
}
add-zsh-hook zshexit zsh-timer-exit-cleanup

function precmd() {
  local -a _codes=("${pipestatus[@]}")
  local exact_end_time=$EPOCHREALTIME

  local code_str=""
  local all_ok=true
  for c in "${_codes[@]}"; do
    ((c != 0)) && all_ok=false
    code_str+="${code_str:+,}$c"
  done

  if [[ -s "$TIMER_START_FILE" ]]; then
    local start_time=$(<"$TIMER_START_FILE")
    if [[ -n "$start_time" ]]; then
      local delta=$((exact_end_time - start_time))
      local time_str="$(format_duration $delta)"
      if $all_ok; then
        _set_status "$time_str"
      else
        _set_status "[$code_str] $time_str"
      fi
    fi
    /run/current-system/sw/bin/rm -f "$TIMER_START_FILE"
  fi

  if [[ -s "$TIMER_PID_FILE" ]]; then
    local target_pid=$(<"$TIMER_PID_FILE")
    if [[ -n "$target_pid" ]]; then
      unsetopt MONITOR 2>/dev/null
      kill -9 "$target_pid" 2>/dev/null
      setopt MONITOR 2>/dev/null
    fi
    /run/current-system/sw/bin/rm -f "$TIMER_PID_FILE"
  fi
}

# Auto-start termbar when in an interactive terminal that isn't already inside it
if [[ -n "$PS1" && -z "$ISTERM" ]] && tty | grep -qv tty; then
  if [[ "$(ps -o comm= -p $PPID 2>/dev/null)" != "termbar" ]]; then
    exec termbar
  fi
fi

parsepath() {
  local input_path="$1"
  local project_name="${PWD:t}" # zsh: basename of the current directory

  case "$input_path" in
  user://*)
    input_path="$HOME/.local/share/godot/app_userdata/$project_name/${input_path#user://}"
    ;;
  res://*)
    input_path="./${input_path#res://}"
    ;;
  esac

  print -r -- "$input_path"
}

e() {
  local -a paths
  local arg

  for arg in "$@"; do
    paths+=("$(parsepath "$arg")")
  done

  codium "${paths[@]}"
}

# eee() {
#   local -a paths
#   local arg

#   for arg in "$@"; do
#     paths+=("$(parsepath "$arg")")
#   done

#   codium "${paths[@]}"
# }
zstyle ':completion:*:default' accept-exact-dirs true
system_header() {
  local dir=${(D)PWD} empty=''
  local title="[ ${dir} ]"
  local pad=$(((COLUMNS - ${#title}) / 2 - 3 - 2))
  local left=$(((COLUMNS - 3) / 2))
  local right=$((COLUMNS - 3 - left))
  local locLeftPadding=3
  local largeDashLen=4

  print -nP -- "%F{#d9faff}${(l:largeDashLen::━:)empty}%F{#1f6f91}${(l:locLeftPadding::─:)empty}"
  print -nr -- $'\e[1;38;2;230;252;255m'"${title}"$'\e[0m'
  print -P "%F{#1f6f91}${(l:left-4-locLeftPadding-${#title}::─:)empty}%F{#d9faff}◀◆▶%F{#1f6f91}${(l:right-4::─:)empty}%F{#d9faff}${(l:largeDashLen::━:)empty}%f"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd system_header

PROMPT=''
