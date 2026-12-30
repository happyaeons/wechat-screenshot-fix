#!/bin/zsh -f
# WeChatWindowRepair for macOS. Standalone, no installer or network.
emulate -LR zsh
setopt PIPE_FAIL NO_UNSET
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset PERL5OPT PERL5LIB CDPATH
umask 077
zmodload zsh/stat || exit 1

mode=${1:---repair}
case "$mode" in
  --repair|--restore|--check) ;;
  *) print -u2 '允许的参数为 --repair、--restore 或 --check。'; exit 2 ;;
esac
readonly cfg="$HOME/Library/Containers/com.tencent.xinWeChat/Data/Documents/xwechat_files/all_users/config"
readonly vault="$HOME/微信配置备份/WindowRepair"
readonly app="/Applications/WeChat.app"
readonly lock="$vault/.working"
typeset -ar pair=(global_config global_config.crc)
typeset -a present=() moved=() installed=()
typeset -A original
typeset -i locked=0 committed=0 changing=0
batch='' sourceDir=''
say() { print -r -- "$*"; }
fail() { print -ru2 -- "$*"; exit 1; }
exists() { [[ -e "$1" || -L "$1" ]]; }
real_path() {
  local item="$1"
  while [[ "$item" != / && -n "$item" ]]; do
    [[ ! -L "$item" ]] || return 1
    item=${item:h}
  done
}
valid_file() {
  local -A s
  [[ -f "$1" && ! -L "$1" && -O "$1" && -r "$1" ]] &&
    zstat -H s -- "$1" && (( s[nlink]==1 && s[size]>0 && s[size]<=16777216 ))
}
digest() {
  local line
  line=$(/usr/bin/shasum -a 256 < "$1") || return 1
  print -r -- "${line%% *}"
}
verify() {
  local file="$1" sh
  valid_file "$file" || return 1
  sh=$(digest "$file") || return 1
  [[ ${#sh} == 64 && "$sh" == "$2" ]]
}
is_running() {
  local code
  /usr/bin/pgrep -x WeChat >/dev/null 2>&1
  code=$?
  (( code <= 1 )) || fail '无法确认微信进程状态，已停止。'
  return $code
}
ensure_idle() {
  if is_running; then fail '请在微信按 ⌘Q 完全退出后再运行。'; fi
  local name msg code
  for name in "${pair[@]}"; do
    exists "$cfg/$name" || continue
    msg=$(/usr/sbin/lsof -t "$cfg/$name" 2>&1)
    code=$?
    [[ $code == 1 && -z "$msg" ]] || fail '配置仍被占用或状态不可确认。请退出微信后再试。'
  done
}
# Never replace an existing path. Backups and active files must share a volume.
move_new() {
  ! exists "$2" && /bin/mv -n "$1" "$2" && ! exists "$1" && exists "$2"
}
cleanup() {
  local name
  if (( changing && !committed )); then
    say '操作未完成，尝试放回本次移出的文件。'
    for name in "${installed[@]}"; do
      if [[ -f "$cfg/$name" ]] && /usr/bin/cmp -s "$cfg/$name" "$sourceDir/copy/$name"; then
        move_new "$cfg/$name" "$batch/unused-$name" || say "请检查 $batch"
      fi
    done
    for name in "${moved[@]}"; do
      if exists "$batch/original/$name"; then
        move_new "$batch/original/$name" "$cfg/$name" || say "检测到文件冲突，未覆盖。原件在 $batch/original"
      fi
    done
  fi
  if (( locked )); then /bin/rmdir "$lock" 2>/dev/null || :; fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

[[ "$HOME" == /* && -d "$HOME" && -O "$HOME" ]] || fail '无法确认用户目录。'
[[ -d "$app" ]] || fail '未找到 /Applications/WeChat.app，请确认安装位置。'
[[ "$(/usr/bin/plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist" 2>/dev/null)" == com.tencent.xinWeChat ]] || fail '微信应用标识不匹配，已停止。'
real_path "$cfg" && real_path "$vault" || fail '发现符号链接。为保护数据，已停止。'
[[ -d "$cfg" && -O "$cfg" ]] && /bin/ls -d "$cfg/." >/dev/null 2>&1 && /bin/ls -A "$cfg" >/dev/null 2>&1 ||
  fail '无法访问微信配置目录。请确认已登录过微信，并在 macOS 提示时允许本工具访问相关目录。'
for name in "${pair[@]}"; do
  if exists "$cfg/$name"; then
    valid_file "$cfg/$name" || fail "文件异常或没有读取权限：$name"
    present+=("$name")
  fi
done
if [[ "$mode" == --check ]]; then
  say "找到 ${#present} / 2 个配置文件。检查模式没有写入任何文件。"
  exit 0
fi
if [[ "$mode" == --repair ]]; then
  (( ${#present}==2 )) || fail '缺少配套文件，未开始修复。请核对版本或恢复之前的备份。'
  say '将备份并移出 global_config 和 global_config.crc，由微信重建。'
else
  say '将先保存当前配置，再放回最近一次未撤销的修复备份。'
fi
for folder in "${vault:h}" "$vault"; do
  if ! exists "$folder"; then /bin/mkdir -m 700 "$folder" || fail '无法创建本地备份目录。'; fi
  [[ -O "$folder" && -d "$folder" && ! -L "$folder" ]] || fail '备份位置不可用。'
done
typeset -A a b
zstat -H a -- "$cfg" && zstat -H b -- "$vault" && (( a[device]==b[device] && (b[mode] & 8#77)==0 )) ||
  fail '备份目录需位于同一磁盘，且仅当前用户可访问。'
/bin/mkdir "$lock" 2>/dev/null || fail '已有任务正在运行，或上次任务异常中断。请先检查备份。'
locked=1
if is_running; then
  say '微信仍在运行。请先保存工作，在微信按 ⌘Q。工具会等候 90 秒，不会强制退出。'
  for i in {1..90}; do
    /bin/sleep 1
    if ! is_running; then break; fi
  done
fi
ensure_idle
present=()
for name in "${pair[@]}"; do
  if exists "$cfg/$name"; then
    valid_file "$cfg/$name" || fail '文件已变化，请检查后重试。'
    present+=("$name")
  fi
done
[[ "$mode" == --restore || ${#present} == 2 ]] || fail '退出微信时配置发生变化，已停止。'
if [[ "$mode" == --restore ]]; then
  for candidate in "$vault"/repair-*(/NOn); do
    if [[ -f "$candidate/success" && ! -e "$candidate/restored" ]]; then sourceDir="$candidate"; break; fi
  done
  [[ -n "$sourceDir" ]] || fail '没有可恢复的修复备份。'
  real_path "$sourceDir/copy" && real_path "$sourceDir/original" || fail '备份路径异常。'
  for name in "${pair[@]}"; do
    valid_file "$sourceDir/$name.sha256" || fail '缺少备份校验凭据。'
    sum=$(<"$sourceDir/$name.sha256")
    verify "$sourceDir/copy/$name" "$sum" && verify "$sourceDir/original/$name" "$sum" ||
      fail '历史备份校验失败，未触碰现有配置。'
  done
  say "恢复来源：${sourceDir:t}"
fi
batch=$(/usr/bin/mktemp -d "$vault/${mode#--}-$(/bin/date +%Y%m%d-%H%M%S)-XXXXXXXX") || fail '无法建立独立备份。'
say "备份目录：$batch"
/bin/mkdir "$batch/copy" "$batch/original" || fail '创建备份子目录失败。'
for name in "${present[@]}"; do
  file="$cfg/$name"
  valid_file "$file" || fail '配置发生变化，已停止。'
  original[$name]=$(digest "$file") || fail '无法计算校验值。'
  /bin/cp -p "$file" "$batch/copy/$name" && verify "$batch/copy/$name" "${original[$name]}" &&
    /usr/bin/cmp -s "$file" "$batch/copy/$name" && print -r -- "${original[$name]}" > "$batch/$name.sha256" ||
    fail '备份未通过校验，未移出文件。'
done
if [[ "$mode" == --restore ]]; then
  for name in "${pair[@]}"; do
    /bin/cp -p "$sourceDir/copy/$name" "$batch/staged-$name" &&
      verify "$batch/staged-$name" "$(<"$sourceDir/$name.sha256")" || fail '准备恢复文件失败。'
  done
fi
say '备份已通过 SHA-256 和逐字节校验。'
ensure_idle
changing=1
for name in "${present[@]}"; do
  verify "$cfg/$name" "${original[$name]}" || fail '检测到配置变化，已停止。'
  moved+=("$name")
  move_new "$cfg/$name" "$batch/original/$name" || fail '无法移出原件。'
  verify "$batch/original/$name" "${original[$name]}" || fail '原件复核失败。'
done
if [[ "$mode" == --restore ]]; then
  for name in "${pair[@]}"; do
    move_new "$batch/staged-$name" "$cfg/$name" || fail '无法放回备份。'
    installed+=("$name")
    verify "$cfg/$name" "$(<"$sourceDir/$name.sha256")" || fail '恢复复核失败。'
  done
  print -r -- "${batch:t}" > "$sourceDir/restored" || fail '无法记录恢复结果。'
else
  for name in "${pair[@]}"; do
    if exists "$cfg/$name"; then fail '微信已重新创建文件，保留两份备份。'; fi
  done
fi
if [[ "$mode" == --repair ]]; then
  print -r -- repair > "$batch/success" || fail '不能记录修复结果。'
fi
committed=1
if [[ "$mode" == --restore ]]; then
  print -r -- restore > "$batch/success" || say '恢复已完成，未能记录结果。'
fi
if [[ "$mode" == --restore ]]; then say '已放回原先的配套文件。'; else say '两个原件均已安全移出。'; fi
/usr/bin/open "$app" || fail '已完成文件操作。请手动打开微信。'
for i in {1..20}; do
  if valid_file "$cfg/global_config" && valid_file "$cfg/global_config.crc"; then
    say '已检查到两份配置。请登录微信，用 ⌘⇧4 再按空格，点主窗口验证。'
    exit 0
  fi
  /bin/sleep 1
done
say '尚未看到完整的新配置。请检查微信启动和登录状态，勿重复修复。备份已保留。'
exit 3
