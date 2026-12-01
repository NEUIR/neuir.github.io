#!/bin/bash
# 双击这个文件即可打开可视化录入界面（会在终端里启动一个本地服务）。
cd "$(dirname "$0")/.." || exit 1
exec bundle exec ruby scripts/form.rb
