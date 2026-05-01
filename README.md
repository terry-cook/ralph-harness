# Ralph Harness —— 轻量级 AI Coding Agent 治理系统

## 概述

Ralph Harness 是一个**以文件为中心**的 AI Coding Agent 治理系统。它融合了三个开源项目的核心理念：

| 来源 | 贡献 |
|------|------|
| [learn-harness-engineering](https://github.com/walkinglabs/learn-harness-engineering) | Harness 层：规则定义、状态管理、验证检查、范围控制、干净收尾 |
| [ralph](https://github.com/snarktank/ralph) | 执行引擎：自主循环、新鲜上下文、prd.json 驱动、git 持久化 |
| Goal-Driven 方法 | 目标导向：显式 Goal + Success Criteria、超时/不活跃检测、persist 模式 |

### 双层架构

```
┌─────────────────────────────────────────────────┐
│  Harness 层 (监督层)                              │
│  规则定义 · 状态管理 · 验证检查 · 范围控制          │
│  AGENTS.md · feature_list.json · init.sh          │
│  clean-state-checklist.md · evaluator-rubric.md   │
│                                                   │
│  ┌─────────────────────────────────────────────┐ │
│  │  Ralph 引擎 (执行层)                         │ │
│  │  自主循环 · 新鲜上下文 · 超时/不活跃检测       │ │
│  │  ralph.sh · CLAUDE.md · prd.json · progress.md │
│  │                                             │ │
│  │  ┌───────────────────────────────────────┐  │ │
│  │  │  Coding Agent (Claude Code)           │  │ │
│  │  │  单轮迭代 · 实现一个 story · 验证 · 提交 │  │ │
│  │  └───────────────────────────────────────┘  │ │
│  └─────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────┘
```

### 核心理念

1. **一次只做一个功能** —— 每轮迭代只实现一个 user story
2. **必须验证通过才标记完成** —— typecheck + test + clean-state checklist
3. **新鲜上下文 + 持久状态** —— 每轮启动全新 Claude Code 实例，状态靠 git + prd.json + progress.md
4. **目标驱动，不到终点不停止** —— 显式 Goal + Success Criteria，persist 模式持续运行

---

## 目录结构

```
your-project/
├── harness/                           # ← 复制此目录到你的项目
│   ├── AGENTS.md                     # Harness 宪法：规则、边界、DoD
│   ├── CLAUDE.md                     # 每轮迭代注入 Claude Code 的指令
│   ├── feature_list.json             # 功能全量注册表（主数据源）
│   ├── prd.json                      # 当前冲刺：用户故事 + passes 状态
│   ├── init.sh                       # 环境验证（安装→检查→测试→构建）
│   ├── ralph.sh                      # 自主循环脚本
│   ├── progress.md                   # 追加式进度日志 + Codebase Patterns
│   ├── clean-state-checklist.md      # 完成前必须通过的检查清单
│   ├── evaluator-rubric.md           # 实现后质量评分矩阵（6 维 0-2 分）
│   ├── templates/                    # 可填写的空白模板
│   │   └── PRD-TEMPLATE.md           # PRD 模板（填入你的需求）
│   ├── prompts/                      # 自包含的 Claude Code 提示词
│   │   ├── generate-prd.md           # 粘贴到 Claude Code 生成 PRD
│   │   └── convert-to-prd-json.md    # 粘贴到 Claude Code 转为 prd.json
│   ├── scripts/                      # 辅助脚本
│   │   └── new-feature.sh            # 一键创建新 feature 的 PRD + prd.json 骨架
│   └── archive/                      # 历史完成的冲刺存档
│
├── src/                              # 你的实际项目代码
└── tasks/                            # 人类可读的 PRD markdown（由模板或 prompt 生成）
```

---

## 快速开始

### 0. 前置条件

```bash
# 必须安装
node --version        # Claude Code 需要 (npm install -g @anthropic-ai/claude-code)
                      # 或者任何可以运行 jq + bash 的环境

# 你的项目只需有：
#   - 一个可运行的构建/测试命令
#   - Git 仓库
```

### 1. 复制 harness 目录

```bash
# 从 ralph-harness 项目复制到你的项目根目录
cp -r /path/to/ralph-harness/harness/ ./harness/
chmod +x harness/ralph.sh harness/init.sh
```

### 2. 自定义项目配置

编辑 `harness/init.sh`，替换 5 个命令为你的项目实际命令：

```bash
# 示例：Python 项目
INSTALL_CMD=(pip install -r requirements.txt)
CHECK_CMD=(ruff check .)
TEST_CMD=(pytest)
BUILD_CMD=(echo "no build step")
START_CMD=(python main.py)
```

编辑 `harness/AGENTS.md`，填入项目名称和一句话描述。

### 3. 验证环境

```bash
bash harness/init.sh
# 看到 "INIT COMPLETE — All checks passed." 即就绪
```

### 4. 创建第一个 PRD

**方式 A：用脚本一键创建（推荐）**

```bash
# 自动创建 tasks/prd-<name>.md + harness/prd.json 骨架 + 重置 progress.md
bash harness/scripts/new-feature.sh my-feature-name

# 示例：
bash harness/scripts/new-feature.sh task-priority
```

**方式 B：手动填写模板**

```bash
# 复制空白模板，用编辑器填写
cp harness/templates/PRD-TEMPLATE.md tasks/prd-my-feature.md
```

**方式 C：让 Claude 帮你填写**

```bash
# 复制 generate-prd.md 的内容，粘贴到 Claude Code：
cat harness/prompts/generate-prd.md
# → 全选复制，粘贴到 Claude Code 对话框
# → Claude 会通过 3-5 个问题引导你完成 PRD
# → 生成的 PRD 保存在 tasks/prd-<feature>.md
```

### 5. 将 PRD 转换为 prd.json

**方式 A：让 Claude 帮你转换（推荐）**

```bash
# 复制 convert-to-prd-json.md 的内容，粘贴到 Claude Code：
cat harness/prompts/convert-to-prd-json.md
# → 全选复制，粘贴到 Claude Code 对话框
# → Claude 会读取 tasks/ 中的 PRD，拆分为合适大小的 stories
# → 生成 harness/prd.json，自动归档旧文件
```

**方式 B：手动编辑**

```bash
# 直接编辑 prd.json，按照模板格式填入 stories
# harness/prd.json 已经由 new-feature.sh 生成了骨架
```

**转换规则（无论哪种方式都要遵守）：**
- 每个 story 必须能在一次迭代（~10-30min）内完成
- Story 按依赖排序：schema → backend → UI
- 每个 story 的 acceptance criteria 必须可验证
- 每个 story 最后必须包含 "Typecheck passes" 和 "Tests pass"

### 6. 填写 Goal 和 Success Criteria

编辑 `harness/prd.json`，填入真实的 Goal 和可验证的 Success Criteria。

### 7. 运行

```bash
cd harness

# 标准模式（10 轮迭代，Claude Code）
./ralph.sh

# 先初始化检查，再开始
./ralph.sh --init

# Persist 模式（达到上限后继续，直到 criteria 全部满足）
./ralph.sh --persist --timeout 900

# 完整推荐命令
./ralph.sh --init --persist --timeout 600 20
```

---

## 完整工作流

```
阶段 1: 需求
  │  方式 A: bash harness/scripts/new-feature.sh <name>
  │  方式 B: 复制 harness/prompts/generate-prd.md → Claude Code → 问答 → 生成
  │  方式 C: 填写 harness/templates/PRD-TEMPLATE.md
  │  输出: tasks/prd-xxx.md
  ▼
阶段 2: 转换
  │  方式 A: 复制 harness/prompts/convert-to-prd-json.md → Claude Code → 拆分 → 生成
  │  方式 B: 手动编辑 harness/prd.json
  │  填入 Goal + Success Criteria
  │  输出: harness/prd.json
  ▼
阶段 3: 注册
  │  将 prd.json 的 stories 同步到 feature_list.json
  │  输出: harness/feature_list.json (可选的辅助步骤)
  ▼
阶段 4: 执行
  │  ./ralph.sh --persist
  │  每轮迭代: 读 prd.json → 选 story → 实现 → 验证 → 提交 → 更新
  │  watchdog: 超时检测 + 不活跃检测 + 自动重启
  ▼
阶段 5: 验证
  │  COMPLETE 信号 → 验证 successCriteria → 运行 init.sh
  │  → clean-state-checklist → evaluator-rubric 评分
  ▼
阶段 6: 完成
   │  feature_list.json 回写 status → "passing"
   │  git commit → 合并到主分支
```

---

## 典型开发示例：猪舍环境控制算法

以下是一个基于 Python 的猪舍环境控制算法项目的完整示例。

### 项目背景

- **项目名**：PigEnv Controller
- **技术栈**：Python 3.11+, pytest, ruff, SQLite
- **目标**：构建一个可以根据温度、湿度、氨气浓度自动控制风机、湿帘、加热器的算法系统

---

### 示例 1：创建 PRD

**方式 A：使用脚本（最快）**

```bash
# 一键生成 tasks/prd-pig-env-control.md + harness/prd.json 骨架
bash harness/scripts/new-feature.sh pig-env-control
```

**方式 B：使用 prompt 让 Claude 引导**

```bash
# 复制提示词
cat harness/prompts/generate-prd.md
```

**复制内容粘贴到 Claude Code 后，对话示例**：

```
Claude 提问:
1. 控制算法的核心策略是什么？
   A. 简单阈值触发
   B. PID 控制（比例-积分-微分）
   C. 模糊逻辑控制
   D. 其他

2. 传感器数据从哪里来？
   A. 模拟数据（用于开发和测试）
   B. Modbus RTU 硬件接口
   C. MQTT 消息队列
   D. 先做模拟，预留硬件接口

3. 配置管理方式？
   A. JSON 配置文件
   B. SQLite 数据库
   C. 环境变量
   D. YAML 配置文件 + 数据库
```

**你回答**：`1B, 2D, 3D`

**生成的文件**：`tasks/prd-pig-env-control.md`

---

### 示例 2：PRD 转换为 prd.json

**方式 A：使用 prompt 让 Claude 转换（推荐）**

```bash
# 复制提示词
cat harness/prompts/convert-to-prd-json.md
```

将内容粘贴到 Claude Code，Claude 会：
1. 读取 `tasks/prd-pig-env-control.md`
2. 检查是否有旧的 `harness/prd.json` 需要归档
3. 将每个 user story 拆分为合适大小
4. 验证依赖顺序（schema → backend → UI）
5. 生成 `harness/prd.json`

**方式 B：手动填写**

直接编辑 `harness/prd.json`（已由 `new-feature.sh` 生成骨架），填入 stories。

**生成的文件**：`harness/prd.json`

```json
{
  "project": "PigEnv Controller",
  "branchName": "ralph/pig-env-control",
  "goal": "构建一个完整的猪舍环境自动控制系统：从传感器数据采集、PID 控制决策、到执行器指令输出和决策日志持久化，支持多阶段猪只参数配置。",
  "successCriteria": [
    "所有 7 个 userStories 的 acceptance criteria 全部通过",
    "bash harness/init.sh 退出码为 0",
    "harness/clean-state-checklist.md 所有检查项通过",
    "pytest 覆盖率 ≥ 80%",
    "PID 控制仿真测试在 3 种场景下输出正确的控制指令"
  ],
  "description": "猪舍环境 PID 控制算法，支持温度/湿度/氨气传感器输入，控制风机/湿帘/加热器，多阶段参数配置",
  "userStories": [
    {
      "id": "US-001",
      "title": "定义传感器和执行器数据模型",
      "description": "作为系统开发者，我需要定义传感器读数和执行器状态的数据结构，以便所有模块使用统一的类型。",
      "acceptanceCriteria": [
        "SensorReading dataclass: temperature(°C), humidity(%), ammonia(ppm), timestamp",
        "ActuatorState dataclass: fan_speed(0-100), cooling_pad(bool), heater(bool)",
        "ControlDecision dataclass: actuator_state, reason, timestamp",
        "所有 dataclass 有 __repr__ 和 JSON 序列化方法",
        "ruff check 通过",
        "pytest 通过"
      ],
      "priority": 1,
      "passes": false,
      "notes": ""
    },
    {
      "id": "US-002",
      "title": "实现 PID 控制器核心算法",
      "description": "作为系统开发者，我需要一个可配置的 PID 控制器，用于根据设定点和当前值计算控制输出。",
      "acceptanceCriteria": [
        "PIDController 类: Kp, Ki, Kd 参数 + setpoint",
        "compute(current_value, dt) 返回控制输出 (0-100)",
        "积分抗饱和 (integral windup prevention)",
        "输出限幅 (output clamping 0-100)",
        "3 个 pytest 参数化用例: 纯比例、比例积分、全 PID",
        "ruff check 通过"
      ],
      "priority": 2,
      "passes": false,
      "notes": ""
    },
    {
      "id": "US-003",
      "title": "实现阶段参数配置管理",
      "description": "作为系统运维人员，我需要为不同猪只生长阶段配置不同的环境参数，系统从 YAML 文件加载配置。",
      "acceptanceCriteria": [
        "PigStage 枚举: PIGLET, GROWING, SOW",
        "StageConfig dataclass: temp_setpoint, humidity_setpoint, ammonia_limit, pid_params",
        "ConfigLoader 从 config/pig_stages.yaml 加载所有阶段配置",
        "支持配置热加载 (SIGHUP)",
        "YAML 格式校验（缺少字段时报清晰错误）",
        "pytest 通过，ruff check 通过"
      ],
      "priority": 3,
      "passes": false,
      "notes": ""
    },
    {
      "id": "US-004",
      "title": "实现传感器数据模拟器",
      "description": "作为开发者，我需要一个传感器模拟器来生成测试数据，同时预留真实硬件接口。",
      "acceptanceCriteria": [
        "SensorSimulator 类: 生成温度/湿度/氨气的时间序列数据",
        "支持注入异常值（高温、高湿、传感器故障）",
        "支持正弦波日变化模式（白天升温、夜间降温）",
        "预留 SensorInterface 抽象基类（用于后续 Modbus/MQTT 实现）",
        "pytest: 验证模拟数据在合理范围内",
        "ruff check 通过"
      ],
      "priority": 4,
      "passes": false,
      "notes": ""
    },
    {
      "id": "US-005",
      "title": "实现环境控制主循环",
      "description": "作为系统运维人员，我需要一个主控制循环：读取传感器 → PID 计算 → 输出控制指令 → 记录日志。",
      "acceptanceCriteria": [
        "ControlLoop 类: run_once(sensor_reading, stage_config) → ControlDecision",
        "温度 PID 控制风机转速 (温度↑ → 风机↑)",
        "湿度 PID 控制湿帘开关 (湿度↓ → 湿帘开)",
        "氨气超限强制通风 (氨气 > limit → 风机 100%)",
        "控制决策包含 reason 字段（可解释性）",
        "pytest: 3 种场景验证（正常、高温、高氨气）",
        "ruff check 通过"
      ],
      "priority": 5,
      "passes": false,
      "notes": ""
    },
    {
      "id": "US-006",
      "title": "实现决策日志 SQLite 持久化",
      "description": "作为系统运维人员，我需要所有控制决策持久化到 SQLite，以便审计和分析。",
      "acceptanceCriteria": [
        "DecisionLogger 类: log(decision) 写入 SQLite",
        "表结构: id, timestamp, temperature, humidity, ammonia, fan_speed, cooling_pad, heater, reason, stage",
        "查询接口: get_recent(hours), get_by_stage(stage), get_alerts(limit)",
        "自动创建数据库和表 (CREATE TABLE IF NOT EXISTS)",
        "pytest: 使用内存 SQLite，验证写入和查询",
        "ruff check 通过"
      ],
      "priority": 6,
      "passes": false,
      "notes": ""
    },
    {
      "id": "US-007",
      "title": "实现控制日志 CLI 查询工具",
      "description": "作为运维人员，我需要通过命令行查询历史控制记录和异常告警。",
      "acceptanceCriteria": [
        "CLI 工具: python -m pigenv.cli --recent 24h",
        "支持 --stage PIGLET/GROWING/SOW 筛选",
        "支持 --alerts 只显示氨气超限或温度异常记录",
        "支持 --export csv 导出",
        "输出格式化为表格 (rich 库)",
        "pytest: 验证各 CLI 参数组合",
        "ruff check 通过"
      ],
      "priority": 7,
      "passes": false,
      "notes": ""
    }
  ]
}
```

---

### 示例 3：自定义 init.sh（Python 项目）

编辑 `harness/init.sh`：

```bash
# ═══════════════════════════════════════════════════════
# PigEnv Controller — Python 项目配置
# ═══════════════════════════════════════════════════════
INSTALL_CMD=(pip install -r requirements.txt)
CHECK_CMD=(ruff check src/ tests/)
TEST_CMD=(pytest tests/ -v --cov=src --cov-report=term-missing)
BUILD_CMD=(echo "Python project: no build step")
START_CMD=(python -m pigenv.main)
```

---

### 示例 4：自定义 feature_list.json

编辑 `harness/feature_list.json`：

```json
{
  "project": "PigEnv Controller",
  "last_updated": "2026-05-01",
  "goal": "构建完整的猪舍环境自动控制系统：从传感器采集、PID 控制决策、到执行器指令输出和日志持久化。",
  "successCriteria": [
    "所有功能 status 为 'passing'",
    "bash harness/init.sh 退出码为 0",
    "clean-state-checklist.md 全部通过",
    "evaluator-rubric.md 评分 ≥ 10/12"
  ],
  "rules": {
    "single_active_feature": true,
    "passing_requires_evidence": true,
    "do_not_skip_verification": true,
    "scope_discipline": "one_feature_per_iteration"
  },
  "features": [
    {
      "id": "feat-001",
      "priority": 1,
      "area": "core",
      "title": "传感器和执行器数据模型",
      "user_visible_behavior": "其他模块可以使用统一的 SensorReading / ActuatorState / ControlDecision 数据结构",
      "status": "not_started",
      "verification": [
        "python -c 'from pigenv.models import SensorReading, ActuatorState, ControlDecision'",
        "pytest tests/test_models.py -v",
        "ruff check src/pigenv/models/"
      ],
      "evidence": [],
      "notes": "对应 prd.json 的 US-001"
    }
  ]
}
```

---

### 示例 5：运行 Ralph 循环

```bash
cd harness

# 首次运行：init 检查 + persist 模式
./ralph.sh --init --persist --timeout 900 10
```

**终端输出示例**：

```
==============================================================
  Ralph — Goal-Driven Agent Loop
  Tool: claude | Max iterations: 10
  Timeout: 900s/iter | Persist: true
==============================================================

  GOAL: 构建一个完整的猪舍环境自动控制系统...

  Success Criteria (5):
    ✓ [ ] 所有 7 个 userStories 的 acceptance criteria 全部通过
    ✓ [ ] bash harness/init.sh 退出码为 0
    ✓ [ ] harness/clean-state-checklist.md 所有检查项通过
    ✓ [ ] pytest 覆盖率 ≥ 80%
    ✓ [ ] PID 控制仿真测试在 3 种场景下输出正确的控制指令

==============================================================

===============================================================
  Iteration 1 (total: 1)  (claude)
===============================================================
  Stories: 0 done, 7 remaining
[Claude Code 实现 US-001: 数据模型...]
[运行 ruff check → 通过]
[运行 pytest → 3 passed]
[git commit: feat: US-001 - Define sensor and actuator data models]
[prd.json: US-001 passes → true]
[progress.md: 追加迭代日志]
  Iteration 1 complete. Continuing...

===============================================================
  Iteration 2 (total: 2)  (claude)
===============================================================
  Stories: 1 done, 6 remaining
[Claude Code 实现 US-002: PID 控制器...]

  💤 INACTIVE: No output for 60s
  Killing stalled subagent (PID 12345) and restarting...

[新一轮 Claude Code 重新实现 US-002...]
[运行 pytest → 4 passed]
[git commit: feat: US-002 - Implement PID controller]
  Iteration 2 complete. Continuing...

  ... (迭代继续) ...

===============================================================
  Iteration 8 (total: 8)  (claude)
===============================================================
  Stories: 6 done, 1 remaining
[Claude Code 实现 US-007: CLI 查询工具...]
  Iteration 8 complete. Continuing...

===============================================================
  SUBAGENT DECLARES COMPLETE
  At iteration 8 (total: 8)
==============================================================

Master agent: verifying success criteria...
  ✓ MET: All userStories marked passing
  ✓ MET: prd.json is valid JSON
  ✓ MET: working tree clean

  ALL SUCCESS CRITERIA MET. Goal achieved.

  Post-completion harness verification:
    → Review harness/clean-state-checklist.md
    → Score with harness/evaluator-rubric.md
    → Run: bash harness/init.sh
```

---

### 示例 6：跨会话恢复工作

```bash
# ─── 第二天，新终端 ───

# 1. 进入项目
cd ~/projects/pigenv-controller

# 2. 验证环境
bash harness/init.sh
# → INIT COMPLETE — All checks passed.

# 3. 查看上次做到哪了
cat harness/progress.md

# Current Verified State:
# - Active feature: US-004 (Sensor Simulator)
# - Blocker: none
# - Last updated: 2026-05-01 18:30

# 4. 查看故事状态
python3 -c "
import json
data = json.load(open('harness/prd.json'))
for s in data['userStories']:
    status = '✓' if s['passes'] else '○'
    print(f'  {status} {s[\"id\"]}: {s[\"title\"]}')
"
#   ✓ US-001: Define sensor and actuator data models
#   ✓ US-002: Implement PID controller core algorithm
#   ✓ US-003: Implement stage parameter configuration
#   ○ US-004: Implement sensor data simulator
#   ○ US-005: Implement environmental control main loop
#   ○ US-006: Implement decision log SQLite persistence
#   ○ US-007: Implement control log CLI query tool

# 5. 继续执行
cd harness && ./ralph.sh --persist 10
# Ralph 从 US-004 继续...
```

---

### 示例 7：完成后的人工验收

```bash
# 1. 运行完整初始化
bash harness/init.sh

# 2. 逐项检查 clean-state-checklist
cat harness/clean-state-checklist.md
# 手动确认每个 checkbox

# 3. 对每个 feature 评分
cat harness/evaluator-rubric.md
# 编辑文件，填入每 feature 的 6 维评分

# 示例评分：
# US-005: Environmental Control Main Loop
# | Correctness      | 2 | PID 计算正确，3 场景测试通过 |
# | Verification     | 2 | pytest 5/5, ruff 通过        |
# | Scope Discipline | 2 | 只改了 control_loop.py       |
# | Reliability      | 1 | 需确认氨气极限值配置路径      |
# | Maintainability  | 2 | 代码清晰，docstring 完整      |
# | Handoff Readiness| 2 | progress.md 有完整记录        |
# Total: 11/12 — Accept

# 4. 回写 feature_list.json
# 将完成的功能 status 改为 "passing"，填入 evidence

# 5. 最终提交
git add harness/feature_list.json harness/progress.md harness/evaluator-rubric.md
git commit -m "chore: finalize PigEnv Control sprint — all 7 stories passing"
```

---

## 一页速查

| 操作 | 命令 |
|------|------|
| 一键创建新 feature | `bash harness/scripts/new-feature.sh <name>` |
| 创建 PRD (Claude 引导) | `cat harness/prompts/generate-prd.md` (内容→Claude Code) |
| 转换 PRD→prd.json | `cat harness/prompts/convert-to-prd-json.md` (内容→Claude Code) |
| 手动填写 PRD | 复制 `harness/templates/PRD-TEMPLATE.md` → `tasks/prd-<name>.md` |
| 验证环境 | `bash harness/init.sh` |
| 标准执行 | `cd harness && ./ralph.sh` |
| Persist 执行 | `./ralph.sh --persist --timeout 900 20` |
| Init + 执行 | `./ralph.sh --init --persist` |
| 查看进度 | `cat harness/progress.md` |
| 查看故事状态 | `python3 -c "import json; [print(f'{s[\"id\"]}: {s[\"passes\"]}') for s in json.load(open('harness/prd.json'))['userStories']]"` |
| 深度验证 | 打开 `clean-state-checklist.md` + `evaluator-rubric.md` |
| 恢复工作 | `bash harness/init.sh` → `cat harness/progress.md` → `./ralph.sh --persist` |
| 查看存档 | `ls harness/archive/` |

---

## 命令行参数参考

```
ralph.sh [选项] [迭代次数]

选项:
  --tool claude|amp    选择 Coding Agent (默认: claude)
  --init, -i           启动前运行 harness/init.sh 环境验证
  --persist, -p        达到迭代上限后重置计数器，持续运行
  --timeout, -t SEC    单轮迭代超时秒数 (默认: 600)
  --help               显示此帮助

示例:
  ./ralph.sh                              # 10 轮, claude, 非 persist
  ./ralph.sh --init --persist             # 10 轮, init 检查, persist
  ./ralph.sh --persist --timeout 1200 30  # 30 轮, 20min 超时, persist
  ./ralph.sh --tool amp --init 5          # 5 轮, amp, init 检查
```

---

## 自定义清单

将 harness 目录复制到你的项目后，需要修改以下内容：

| 优先级 | 文件 | 修改内容 |
|--------|------|---------|
| **必须** | `harness/init.sh` | 第 10-15 行：替换 INSTALL/CHECK/TEST/BUILD/START 命令 |
| **必须** | `harness/AGENTS.md` | 第 3 行：填入项目名称和一句话描述 |
| **必须** | `harness/prd.json` | 每次冲刺前：填入 Goal、Success Criteria、User Stories |
| **推荐** | `harness/feature_list.json` | 填入实际功能列表和验证步骤 |
| 可选 | `harness/ralph.sh` | 调整默认 TOOL、MAX_ITERATIONS、ITERATION_TIMEOUT |
| 可选 | `harness/clean-state-checklist.md` | 添加项目特有的检查项 |
| 可选 | `harness/evaluator-rubric.md` | 添加项目特有的评分维度 |
