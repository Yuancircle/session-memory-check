#!/bin/bash
# session-memory-trigger.sh - 会话记忆触发器
# 用途：检测消息类型，决定触发级别

set -e

MESSAGE="$1"
MESSAGE_TYPE="unknown"
TRIGGER_LEVEL="none"

# 检测消息类型
detect_message_type() {
    local msg="$1"
    
    # 任务分配关键词
    case "$msg" in
        *你去做*|*把*做了*|*要求*|*需要*|*怎么*|*安排*|*处理*|*修复*|*优化*|*创建*|*启动*|*执行*)
            echo "task"
            return
            ;;
    esac
    
    # 问题询问关键词
    case "$msg" in
        *怎么样*|*进度*|*状态*|*还记得*|*是什么*|*为什么*|*如何*|*怎么*)
            echo "question"
            return
            ;;
    esac
    
    # 纠正/要求关键词
    case "$msg" in
        *错了*|*不对*|*不是*|*以后*|*记得*|*规矩*|*确保*|*必须*|*禁止*)
            echo "correction"
            return
            ;;
    esac
    
    # 失忆相关
    case "$msg" in
        *失忆*|*忘了*|*忘记*|*不记得*|*又忘*)
            echo "amnesia"
            return
            ;;
    esac
    
    # 默认：普通聊天
    echo "chat"
}

# 决定触发级别
decide_trigger_level() {
    local msg_type="$1"
    local is_first_message="$2"
    
    # 会话第一条消息：强制 L1
    if [ "$is_first_message" = "true" ]; then
        echo "L1"
        return
    fi
    
    # 根据消息类型决定
    case "$msg_type" in
        task|question)
            echo "L2"
            ;;
        correction|amnesia)
            echo "L3"
            ;;
        *)
            echo "none"
            ;;
    esac
}

# 主逻辑
if [ -z "$MESSAGE" ]; then
    echo "用法：$0 <消息内容> [是否第一条消息]"
    exit 1
fi

IS_FIRST="${2:-false}"

# 检测消息类型
MESSAGE_TYPE=$(detect_message_type "$MESSAGE")

# 决定触发级别
TRIGGER_LEVEL=$(decide_trigger_level "$MESSAGE_TYPE" "$IS_FIRST")

# 输出结果
echo "消息类型：$MESSAGE_TYPE"
echo "触发级别：$TRIGGER_LEVEL"
echo ""

# 如果触发，加载记忆上下文
if [ "$TRIGGER_LEVEL" != "none" ]; then
    echo "【触发记忆加载】"
    SCRIPT_DIR="$(dirname "$0")"
    bash "$SCRIPT_DIR/session-memory-loader.sh" "$TRIGGER_LEVEL"
else
    echo "【不触发记忆加载】- 普通聊天，节省上下文"
fi
