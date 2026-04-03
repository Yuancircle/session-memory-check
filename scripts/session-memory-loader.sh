#!/bin/bash
# session-memory-loader.sh - 会话记忆加载器
# 用途：根据触发级别加载记忆上下文

set -e

WORKSPACE="/root/.openclaw/workspace"
LEVEL="${1:-L1}"  # L1, L2, L3
TODAY=$(date +%Y-%m-%d)
YESTERDAY=$(date -d "yesterday" +%Y-%m-%d)

# 读取指定行数的文件
read_lines() {
    local file="$1"
    local lines="${2:-20}"
    if [ -f "$file" ]; then
        head -n "$lines" "$file"
    else
        echo "⚠️ 文件不存在：$file"
    fi
}

# 获取进行中的任务
get_ongoing_tasks() {
    echo "【进行中的任务】"
    grep -l "🔄\|⏳\|进行中\|等待" "$WORKSPACE/life/areas/tasks/"*.md 2>/dev/null | while read file; do
        task_name=$(basename "$file" .md)
        status=$(grep -E "🔄|⏳|进行中 | 等待" "$file" | head -1 | xargs)
        echo "  - $task_name: $status"
    done
}

# 读取 MEMORY.md 的指定章节
read_memory_sections() {
    local sections="$1"
    for section in $sections; do
        echo "【$section】"
        grep -A 20 "##.*$section" "$WORKSPACE/MEMORY.md" 2>/dev/null | head -20 || echo "  （未找到）"
        echo ""
    done
}

# 输出上下文
echo "【会话上下文 - 代码强制注入】"
echo "注入时间：$(date -Iseconds)"
echo "触发级别：$LEVEL"
echo ""

# L1: 轻量级（总是加载）
echo "--- L1 基础上下文 ---"
echo "【身份】"
read_lines "$WORKSPACE/SOUL.md" 10 | grep -E "^#|名字 | 身份|Emoji" | head -5
echo ""

echo "【服务对象】"
read_lines "$WORKSPACE/USER.md" 10 | grep -E "^#|Name|称呼 | 时区 | 项目" | head -5
echo ""

echo "【今日记忆】"
if [ -f "$WORKSPACE/memory/$TODAY.md" ]; then
    read_lines "$WORKSPACE/memory/$TODAY.md" 20 | grep -E "^#|^##|任务 | 状态" | head -5
else
    echo "  （今日记忆文件不存在）"
fi
echo ""

get_ongoing_tasks
echo ""

# L2: 标准级（任务相关时加载）
if [ "$LEVEL" = "L2" ] || [ "$LEVEL" = "L3" ]; then
    echo "--- L2 扩展上下文 ---"
    read_memory_sections "当前项目"
    read_memory_sections "重要规则"
fi

# L3: 完整级（纠正/失忆时加载）
if [ "$LEVEL" = "L3" ]; then
    echo "--- L3 完整上下文 ---"
    
    # 搜索相关教训
    echo "【相关教训】"
    if ls "$WORKSPACE/life/areas/lessons/"*/**.md 1>/dev/null 2>&1; then
        grep -l "失忆\|忘记\|记忆" "$WORKSPACE/life/areas/lessons/"*/**.md 2>/dev/null | head -3 | while read file; do
            echo "  - $(basename $file)"
            grep -E "^##|问题 | 根因 | 解决" "$file" | head -3
        done
    else
        echo "  （无相关教训）"
    fi
    echo ""
    
    # 搜索相关规范
    echo "【相关规范】"
    if ls "$WORKSPACE/life/areas/requirements/"*.md 1>/dev/null 2>&1; then
        grep -l "会话启动\|记忆\|任务" "$WORKSPACE/life/areas/requirements/"*.md 2>/dev/null | head -3 | while read file; do
            echo "  - $(basename $file)"
        done
    else
        echo "  （无相关规范）"
    fi
    echo ""
fi

echo "--- 上下文结束 ---"
