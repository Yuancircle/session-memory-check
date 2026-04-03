# Session Memory Check Skill

**Version:** 1.0.0  
**Type:** Context Enhancement Skill  
**Trigger:** Session startup + Task-related messages  

---

## 🎯 Purpose

Intelligently load memory context based on message type, balancing "memory coverage" and "context token efficiency".

---

## 📋 Trigger Mechanism (3-Layer Filter)

### Layer 1: Session Level (Mandatory)

**Condition:** First message of a session

**Detection:**
- Check if session ID changed
- Or check if time since last reply > 30 minutes

**Action:** Execute L1 Light load

---

### Layer 2: Message Type (Keyword Matching)

**Task Assignment Keywords:**
```
你去做... | 把...做了 | 要求... | 需要... | 怎么... | 
安排... | 处理... | 修复... | 优化... | 创建...
```

**Question Keywords:**
```
...怎么样 | ...进度 | ...状态 | 还记得... | XXX 是什么
```

**Correction/Requirement Keywords:**
```
错了 | 不对 | 不是... | 以后... | 记得... | 规矩... | 确保...
```

**Action:** Execute L2 Standard load

---

### Layer 3: Context Detection (AI Amnesia Detection)

**Detect AI amnesia signals:**
```
我不记得 | 我没找到 | 请问是 | 您说的是 | 能否再说 | 
失忆 | 忘了 | 上下文没有 | 之前没有提到
```

**Detect user correction:**
```
你又忘了 | 失忆了 | 不记得 | 说过多少次
```

**Action:** Execute L3 Full load + Create lesson log

---

## 📦 Load Scope (Graded Loading)

### L1 Light (~500 Chinese characters)

**Files:**
- `SOUL.md` - First 20 lines
- `USER.md` - First 20 lines
- `memory/YYYY-MM-DD.md` (today) - First 30 lines
- Ongoing tasks (grep from task files)

**Injection Format:**
```markdown
【Session Context】
Identity: [Name] | Service: [User]
Today: YYYY-MM-DD | Ongoing Tasks: N
```

---

### L2 Standard (~1000 Chinese characters)

**Includes L1 +**
- `MEMORY.md` - "Current Projects" section (first 50 lines)
- Related task files (matched by message keywords)

**Injection Format:**
```markdown
【Session Context】
Identity: [Name] | Service: [User]
Today: YYYY-MM-DD | Ongoing Tasks: N

【Current Projects】
- Project A: Status
- Project B: Status

【Related Rules】
- Rule 1
- Rule 2
```

---

### L3 Full (~2000 Chinese characters)

**Includes L2 +**
- Related lesson documents (`life/areas/lessons/`)
- Related requirement documents (`life/areas/requirements/`)
- Relevant `MEMORY.md` sections

**Injection Format:**
```markdown
【Session Context】
...(L2 content)

【Related Lessons】
- Lesson title
  Root cause: ...
  Solution: ...

【Related Requirements】
- Requirement 1
- Requirement 2
```

---

## 💉 Injection Strategy

### Injection Position

**System prompt prefix:**
```markdown
【Session Context - Code Forced Injection】
...memory content...

---

(Original system prompt)
```

### Injection Timing

| Scenario | Injection Timing | Description |
|----------|-----------------|-------------|
| Session 1st message | Immediate | Prevent amnesia |
| Task-related | After keyword detection | Provide context |
| AI amnesia | After amnesia signal detection | Correction |
| Normal chat | No injection | Save context tokens |

### Deduplication Mechanism

**Check if already injected:**
```javascript
if (systemPrompt.includes("【Session Context")) {
  // Already injected, skip
  return;
}
```

**Check session ID:**
```javascript
const lastSessionId = readFileSync('memory/last-session-id.txt');
if (currentSessionId === lastSessionId) {
  // Same session, no repeated injection
  return;
}
```

---

## 🔧 Implementation Details

### Memory Loader

```bash
#!/bin/bash
# session-memory-loader.sh

async function loadMemoryContext(level = 'L1') {
  const today = new Date().toISOString().split('T')[0];
  const context = {
    identity: await readLines('SOUL.md', 20),
    user: await readLines('USER.md', 20),
    today: await readLines(`memory/${today}.md`, 30),
    tasks: await getOngoingTasks(),
  };
  
  if (level === 'L2' || level === 'L3') {
    context.memory = await readMemorySections(['Current Projects', 'Important Rules']);
  }
  
  if (level === 'L3') {
    context.lessons = await searchLessons();
    context.requirements = await searchRequirements();
  }
  
  return formatContext(context);
}
```

### Keyword Matcher

```bash
#!/bin/bash
# session-memory-trigger.sh

detect_message_type() {
    local msg="$1"
    
    # Task assignment keywords
    case "$msg" in
        *你去做*|*把*做了*|*要求*|*需要*|*怎么*|*安排*|*处理*|*修复*|*优化*|*创建*)
            echo "task"
            return
            ;;
    esac
    
    # Question keywords
    case "$msg" in
        *怎么样*|*进度*|*状态*|*还记得*|*是什么*|*为什么*|*如何*)
            echo "question"
            return
            ;;
    esac
    
    # Correction/requirement keywords
    case "$msg" in
        *错了*|*不对*|*不是*|*以后*|*记得*|*规矩*|*确保*)
            echo "correction"
            return
            ;;
    esac
    
    # Amnesia signals
    case "$msg" in
        *失忆*|*忘了*|*忘记*|*不记得*|*又忘*)
            echo "amnesia"
            return
            ;;
    esac
    
    # Default: normal chat
    echo "chat"
}
```

### Amnesia Detector

```bash
detect_amnesia_signals() {
    local text="$1"
    local ai_signals="我不记得 | 我没找到 | 请问是 | 您说的是"
    local user_signals="你又忘了 | 失忆了 | 不记得"
    
    if [[ "$text" =~ $ai_signals ]] || [[ "$text" =~ $user_signals ]]; then
        return 0  # true
    fi
    return 1  # false
}
```

---

## 📊 Context Token Statistics

| Level | Files | Total Lines | Est. Characters | Use Case |
|-------|-------|-------------|-----------------|----------|
| L1 | 3-4 | ~70 | ~500 | Session startup |
| L2 | 5-8 | ~150 | ~1000 | Task-related |
| L3 | 10-15 | ~300 | ~2000 | Correction/Amnesia |

**Comparison:**
- Full MEMORY.md ≈ 8000 lines ≈ 50000 characters ❌ Too much
- L1 Light ≈ 70 lines ≈ 500 characters ✅ Reasonable
- L3 Full ≈ 300 lines ≈ 2000 characters ✅ Acceptable

---

## ✅ Verification

**Test Cases:**

1. **Session Startup Test**
   - Send first message
   - Check if L1 context injected
   - Check if reply reflects task status

2. **Task Assignment Test**
   - Send "你去做 XXX" (Do XXX task)
   - Check if L2 context injected
   - Check if task record created

3. **Amnesia Detection Test**
   - AI replies "我不记得" (I don't remember)
   - Check if L3 context injected
   - Check if lesson log created

4. **Normal Chat Test**
   - Send "今天天气不错" (Nice weather today)
   - Check if **NO** context injected
   - Check if reply is normal

---

## 🎯 Success Criteria

- ✅ Session startup 100% triggers L1
- ✅ Task assignment 100% triggers L2
- ✅ Amnesia signal 100% triggers L3
- ✅ Normal chat 0% triggers (no context waste)
- ✅ Average context usage < 1000 characters
- ✅ 10 consecutive sessions without "amnesia" issues

---

## 📁 File Structure

```
session-memory-check/
├── SKILL.md                      # Skill documentation
├── README.md                     # Usage guide
├── scripts/
│   ├── session-memory-loader.sh   # Memory loader
│   ├── session-memory-trigger.sh  # Trigger detector
│   └── run-tests.sh               # Test runner
└── tests/
    └── test-report.md            # Test results
```

---

## 🚀 Installation

```bash
# Clone to your skills directory
git clone https://github.com/YOUR_USERNAME/session-memory-check.git
# Place in: <workspace>/skills/session-memory-check/
```

---

## 📝 Usage

### Manual Test

```bash
# Test session startup trigger
./scripts/session-memory-trigger.sh "Hello" true

# Test task assignment trigger
./scripts/session-memory-trigger.sh "Do XXX task" false

# Test correction trigger
./scripts/session-memory-trigger.sh "You forgot again" false

# Test normal chat (no trigger)
./scripts/session-memory-trigger.sh "Nice weather" false
```

### Integration

Add to your `AGENTS.md` or system prompt:

```markdown
## Session Startup Check

On first message, execute:
```bash
./skills/session-memory-check/scripts/session-memory-trigger.sh "$MESSAGE" true
```
Inject output to system prompt prefix.
```

---

## 🎯 Core Advantages

1. **Precise Trigger** - Not every message loads memory
2. **Graded Loading** - L1/L2/L3 on-demand, avoid information overload
3. **Zero Startup Risk** - Pure shell scripts, no compilation
4. **Update Compatible** - Located in workspace, not overwritten
5. **Token Efficient** - Average <1000 characters

---

## 📄 License

MIT License

---

## 🤝 Contributing

Issues and PRs welcome!

---

**Created:** 2026-04-03  
**Version:** 1.0.0
