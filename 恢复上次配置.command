#!/bin/zsh -f
print '将先备份现有配置，再恢复本工具最近一次未撤销的修复备份。'
read -r 'answer?确认恢复？输入 y 再回车，其他输入取消。 '
[[ "$answer" == y || "$answer" == Y ]] || exit 0
exec /bin/zsh -f "${0:A:h}/修复微信截图.command" --restore
