# ResourceTuner: The Master Project Context & Architectural Dossier

> **Document Classification**: Definitive Project Blueprint, Runtime Execution Specification, and Oral Defense Guide  
> **Target Project**: ResourceTuner — Autonomous Multi-Agent Linux cgroup v2 Resource Optimization  
> **Primary Authors / Contributors**: Sejal Gupta (`Sejal207`), Krishnamundra (`Krishnamundra11`), Adamya Agarwal (`Adamya-05`)  
> **Course & Institution**: Agentic AI (CS/AI Capstone), FAST National University  
> **Faculty Advisor**: Dr. Shaikh  
> **Date**: Fall 2026  
> **Target Platform**: Linux Kernel 6.8+ (Unified cgroup v2, PSI), Docker CE, AWS EC2 (Ubuntu 24.04 LTS), Python 3.13 (`uv`), React 18 / TypeScript

---

## Table of Contents
1. [Executive Summary & Problem Statement](#1-executive-summary--problem-statement)
2. [Mapping to the 11 Minimum Requirements Criteria](#2-mapping-to-the-11-minimum-requirements-criteria)
3. [End-to-End Runtime Execution Flow & Call Chain](#3-end-to-end-runtime-execution-flow--call-chain)
4. [Multi-Agent Architecture & Framework Hierarchy](#4-multi-agent-architecture--framework-hierarchy)
5. [Cross-Framework Interoperability: Google ADK ↔ CrewAI via A2A Protocol](#5-cross-framework-interoperability-google-adk--crewai-via-a2a-protocol)
6. [Tool Integration Layer: Anthropic FastMCP](#6-tool-integration-layer-anthropic-fastmcp)
7. [Operating System & Kernel Actuation: cgroup v2 & Linux PSI](#7-operating-system--kernel-actuation-cgroup-v2--linux-psi)
8. [Telemetry, Sensing & Workload Classification](#8-telemetry-sensing--workload-classification)
9. [Synthetic Workloads & Docker Scenario Engine](#9-synthetic-workloads--docker-scenario-engine)
10. [Security, Safety Gate & Guardrail Architecture](#10-security-safety-gate--guardrail-architecture)
11. [LLM Routing, Multi-Tier Fallback & Circuit Breaker](#11-llm-routing-multi-tier-fallback--circuit-breaker)
12. [Observability, Auditing & Provenance (Langfuse & SSE)](#12-observability-auditing--provenance-langfuse--sse)
13. [Empirical Evaluation, Cost Engine & Benchmark Metrics](#13-empirical-evaluation-cost-engine--benchmark-metrics)
14. [Cloud Infrastructure & Production Deployment (AWS EC2)](#14-cloud-infrastructure--production-deployment-aws-ec2)
15. [Team Contribution Matrix & Git Attribution](#15-team-contribution-matrix--git-attribution)
16. [Professor Defense & Oral Examination FAQ](#16-professor-defense--oral-examination-faq)

---

## 1. Executive Summary & Problem Statement

### 1.1 The Developer Contention Dilemma
In modern software engineering environments, developer machines simultaneously host latency-critical foreground tasks (such as clean C/C++ or Rust compilations, test suite execution, or local dev webservers) alongside opportunistic, heavy background daemon processes (such as IDE language server indexing, code search indexing, container builds, or security scans). 

Under traditional operating system schedulers (such as the Linux CFS / EEVDF), CPU cores and I/O bandwidth are divided proportionally based on thread count. Because background indexing services often spawn dozens of parallel worker threads, they aggressively starve the foreground compilation process of CPU time and L1/L2/L3 hardware cache lines. This starvation causes severe compilation delays, developer idle wait time, and context-switching overhead.

### 1.2 Traditional Solutions and Why They Fail
1. **Static cgroup Limits / Docker `--cpus`**: Hard-capping background containers permanently limits them even when the machine is idle, severely prolonging repository indexing.
2. **Kubernetes Autoscaling (HPA/VPA)**: Highly complex, reactive, cluster-oriented, and unaware of single-machine compilation workflows. It cannot diagnose *which* specific background process is starving the developer.
3. **Manual Sysadmin Tuning**: Running manual `renice` or `docker update` commands requires expert kernel knowledge, is slow, lacks feedback, and provides no recovery if an adjustment breaks system stability.

### 1.3 The ResourceTuner Solution
**ResourceTuner** is an autonomous, closed-loop multi-agent system that:
* Continuously senses Linux kernel **Pressure Stall Information (PSI)** and Docker container metrics at 1 Hz.
* Classifies host workloads deterministically without burning LLM tokens.
* Uses a **Google ADK Supervisor Agent** to orchestrate specialized **CrewAI Diagnostic Specialists** (CPU, RAM, I/O) over the official **Agent-to-Agent (A2A) Protocol**.
* Intercepts all proposed actions with an in-line, 10-rule deterministic **Safety Gate**.
* Modulates Linux cgroup v2 shares (`cpu.weight`) and limits (`cpu.max`) via the **Model Context Protocol (MCP)** with write-ahead persistence and readback verification.
* Evaluates post-action duration speedups against a $\pm 10\%$ delta band, keeping successful tunings and automatically rolling back degraded actions.
* Learns long-term policy adaptations via Exponential Moving Averages (EMA) governed by an **ADK Meta-Agent**.

---

## 2. Mapping to the 11 Minimum Requirements Criteria

Every requirement mandated for the project evaluation is implemented, verified, and mapped to specific source code locations.

| # | Minimum Requirement | Architectural Component | Source Code Location | Verification Evidence |
|---|---|---|---|---|
| **1** | **Context Sharing & State Updates** | Asynchronous cycle state accumulator (`evidence`), token projection, and A2A payload handoffs. | `resourcetuner/pipeline/slice.py:L253` (`_build_evidence`), `diagnostic_crew/evidence.py:L29` (`project_evidence`), `a2a/protocol.py:L76`. | 50% prompt token reduction via projected views; seamless telemetry $\to$ supervisor $\to$ crew $\to$ decision $\to$ gate handoffs. |
| **2** | **Tool Integration using MCP** | Anthropic FastMCP stdio server exposing schema-bounded container management tools. | `resourcetuner/mcp_server/tools.py:L184–L324` (`build_server`), `mcp_server/__main__.py`. | 4 active tools (`list_targets`, `set_container_cpu_weight`, `set_container_cpu_limit`, `pause_container`) with explicit annotations; zero shell/exec tools. |
| **3** | **Structured Output using Pydantic** | Strict Pydantic v2 `BaseModel` schemas for all agent findings, candidate actions, and decision objects. | `resourcetuner/agents/diagnostic_crew/schemas.py:L17–L70`, `agents/adk/decision.py:L98–L115`, `agents/adk/meta.py:L43`. | Zero unstructured prose reaching OS layer; `CpuDiagnosis`, `DecisionOutput`, and `MetaDecision` enforce validation. |
| **4** | **Agentic Design Patterns** | 5 discrete patterns: Supervisor/Orchestrator, Specialist Crew, Gatekeeper, Evaluator-Optimizer, Circuit Breaker. | `agents/adk/supervisor.py`, `diagnostic_crew/crew.py`, `safety/gate.py`, `evaluation/engine.py`, `agents/llm_router.py`. | Documented pattern separation: strategic orchestration $\to$ domain diagnosis $\to$ policy selection $\to$ gatekeeper $\to$ reflection. |
| **5** | **Task Monitoring & Callbacks** | ADK lifecycle callbacks, `DegradedActionBlocker` tool callbacks, and `RunEventSink` timing hooks. | `agents/adk/model_plugin.py:L101–L127`, `agents/adk/action_guard.py:L32`, `events/store.py:L215`. | `before_model`, `after_model`, `on_model_error`, and `before_tool_callback` monitor latency, tokens, and block degraded models. |
| **6** | **Agent to Agent (A2A) Protocol** | Official Google/Linux Foundation A2A specification connecting Google ADK to CrewAI. | `resourcetuner/a2a/protocol.py:L66`, `a2a/agent_card.py:L23`, `a2a/api.py:L31`, `agents/adk/crew_bridge.py:L24`. | Complete 5-step lifecycle (`AgentCard` discovery $\to$ `SUBMITTED` $\to$ `WORKING` $\to$ `COMPLETED`); REST endpoints on port 8000. |
| **7** | **CrewAI + ADK ONLY Frameworks** | Architectural partitioning between Google ADK (orchestration/governance) and CrewAI (specialists). | `resourcetuner/agents/adk/*`, `resourcetuner/agents/diagnostic_crew/*`. | Strict adherence; zero LangChain, AutoGen, or third-party agent frameworks used. |
| **8** | **Securing the Agentic System** | 10-check deterministic Safety Gate, anti-hallucination metric validation, degraded blocker, secret scrubber. | `resourcetuner/safety/gate.py:L109`, `diagnostic_crew/checks.py:L55`, `events/store.py:L39` (`scrub`). | Zero unverified actions; compiler container shielded; every cited metric cross-referenced with raw evidence. |
| **9** | **Observability & Tracing (Langfuse)** | Non-blocking multi-agent graph tracing capturing agent spans, tool spans, tokens, latency, and provenance. | `resourcetuner/telemetry/langfuse_tracer.py:L52`, `agents/llm_router.py:L396`, `agents/adk/model_plugin.py:L214`. | Full visual execution DAG in Langfuse; automatic fallback to silent local mode if API keys are absent. |
| **10** | **Performance, Cost & Runtime Eval** | Duration delta engine ($\pm 10\%$), 100-point E2E accuracy rubric, communication metrics, financial cost model. | `resourcetuner/evaluation/engine.py:L82`, `evaluation/costs.py:L100`, `evaluation/e2e_accuracy.py:L126`. | Live verified $+17.75\%$ build speedup (52.4s $\to$ 43.1s); verified cost of $\$0.00048$ USD (~₹0.04 INR) per cycle. |
| **11** | **Cloud Platform Deployment** | Live deployment on AWS EC2 (Ubuntu 24.04 LTS) running under Linux Kernel 6.8+ and systemd. | `DEPLOYMENT.md`, `/etc/systemd/system/resourcetuner.service`, `resourcetuner/dashboard/main.py`. | Continuous 24/7 background operation; cgroup v2 and PSI active; REST and SSE dashboard exposed on port 8000. |

---

## 3. End-to-End Runtime Execution Flow & Call Chain

### 3.1 The 13-Stage Optimization Lifecycle
ResourceTuner operates in a closed-loop execution lifecycle governed by `resourcetuner/pipeline/slice.py`:

```
[1. Scenario Startup] ──> [2. Cache Warm-Up] ──> [3. Baseline Measurement] ──> [4. Contention Trigger (PSI)]
                                                                                       │
┌──────────────────────────────────────────────────────────────────────────────────────┘
▼
[5. Evidence Synthesis] ──> [6. ADK Supervisor Triage] ──> [7. CrewAI Specialist Diagnosis via A2A]
                                                                        │
┌───────────────────────────────────────────────────────────────────────┘
▼
[8. Deterministic Metric Checks] ──> [9. ADK Decision Agent] ──> [10. Safety Gate (10 Rules)]
                                                                        │
┌───────────────────────────────────────────────────────────────────────┘
▼
[11. FastMCP Cgroup Actuation & Readback] ──> [12. Post-Measurement Build] ──> [13. Evaluation & Policy Update]
```

### 3.2 Step-by-Step Lifecycle Walkthrough
1. **Scenario Startup (`SCENARIO_START`)**: Spawns managed Docker containers (`rt-build_vs_indexer-build` compiling `zstd` with `JOBS=8` and 4 replicas of `rt-build_vs_indexer-indexer-N`).
2. **Cache Warm-Up (`WARMUP`)**: Awaits initial compilation to warm compiler filesystem caches and ccache (~35s). This iteration duration is discarded from metrics.
3. **Pre-Action Baseline Measurement (`BASELINE`)**: Measures clean build duration under active contention (e.g., **52.40s**). Reads current container cgroup weights (default 100).
4. **Contention Triggering (`TRIGGER`)**: Background `HostTelemetry` samples PSI. When 10 consecutive ticks satisfy $\text{CPU PSI } \ge 15.6\%$, contention is confirmed.
5. **Evidence Synthesis**: `_build_evidence()` collates host sensors, container cgroups, classification state, and policy history into a structured `evidence` dictionary.
6. **Supervisor Triage (`SUPERVISOR`)**: ADK Supervisor (`gemini-3.5-flash-lite`) reasons over trigger summaries and dispatches `run_diagnostics(resources=['cpu'])`.
7. **Specialist Diagnosis (`DIAGNOSTICS`)**: Dispatched over the A2A Bridge to CrewAI. The CPU Specialist (`gpt-oss-120b`) identifies `container:rt-build_vs_indexer-indexer-1` as the competing culprit and proposes `set_container_cpu_weight=50`.
8. **Sanity Verification**: `checks.py` confirms cited numbers exist in the evidence and ensures the `BUILD` container is not blamed.
9. **Decision Selection (`DECISION`)**: ADK Decision Agent (`gemini-3.6-flash`) evaluates checked findings against historical EMA success rates and selects the single best candidate action.
10. **Safety Gate Interception (`SAFETY_GATE`)**: `SafetyGate.evaluate()` runs 10 deterministic checks (bounds, cooldown, jump size, reversibility, foreground protection).
11. **MCP Actuation & Readback (`CONTROLLER`)**:
    * Action logged to SQLite `data/actions.db` as `pending`.
    * Actuator bisects runc CPU-shares formula ($\text{shares} = 410$) and calls Docker API.
    * Actuator directly reads `/sys/fs/cgroup/.../cpu.weight` to verify kernel applied 50.
    * Action status updated to `applied`.
12. **Post-Action Measurement (`POST_MEASURE`)**: Awaits next compilation completion under modified cgroup resources (captures **43.10s**).
13. **Evaluation & Learning (`EVALUATION` & `POLICY`)**:
    * Duration delta calculated:
      $$\text{Improvement} = \frac{52.40 - 43.10}{52.40} \times 100 = +17.75\%$$
    * Because $+17.75\% \ge +10\%$, verdict is `IMPROVED`. Controller marks action `kept`.
    * Outcome recorded in `PolicyStore` (`data/policy.db`), updating the Exponential Moving Average ($\alpha = 0.3$).
    * If $N \ge 10$ and Success Rate $\ge 80\%$, Meta-Agent promotes the policy rule.

---

## 4. Multi-Agent Architecture & Framework Hierarchy

### 4.1 Framework Separation of Concerns
ResourceTuner avoids framework homogenization by pairing each framework with its optimal computational niche:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                       GOOGLE AGENT DEVELOPMENT KIT (ADK)                    │
│   Roles: Strategic Orchestration, Policy Selection, System Governance       │
│   Characteristics: Fast, token-efficient, native Gemini thinking models,    │
│                    plugin-based model hooks and tool interception.          │
│   Agents: Supervisor Agent, Decision Agent, Meta-Agent                      │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       │ Agent-to-Agent (A2A) Protocol
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                                   CREWAI                                    │
│   Roles: Domain-Specific Root-Cause Diagnosis                               │
│   Characteristics: Role-playing specialist crews, custom goals/backstories, │
│                    sequential process pipelines, Pydantic response models.  │
│   Agents: CPU Specialist, RAM Specialist, I/O Specialist                    │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 4.2 Agent Specifications

#### 1. Supervisor Agent (Google ADK)
* **File**: `resourcetuner/agents/adk/supervisor.py`
* **Underlying Model**: `gemini-3.5-flash-lite` (Google AI Studio)
* **Role**: Evaluates deterministic trigger summaries and correlates multi-resource pressure signals.
* **Instruction**: Instructed to consult specialists based on data correlations (e.g., RAM pressure often precedes CPU runqueue saturation) rather than naively consulting only the triggered resource.
* **Tool Surface**: Holds exactly one tool: `run_diagnostics(resources: list[str], reason: str)`.

#### 2. CPU Diagnostic Specialist (CrewAI)
* **File**: `resourcetuner/agents/diagnostic_crew/cpu_agent.py`
* **Underlying Model**: `groq/openai/gpt-oss-120b` (low reasoning effort)
* **Role**: Linux performance engineer. Analyzes CPU PSI, runqueue delays, and per-container throttling.
* **Output Schema**: Strict `CpuDiagnosis` Pydantic model (`culprit_target_ids`, `severity`, `candidate_action`, `evidence`).

#### 3. RAM Diagnostic Specialist (CrewAI)
* **File**: `resourcetuner/agents/diagnostic_crew/ram_agent.py`
* **Underlying Model**: `groq/openai/gpt-oss-120b`
* **Role**: Memory subsystem engineer. Analyzes host memory PSI, available memory percentages, container anonymous memory (RSS), and `memory.events: oom_kill` deltas.

#### 4. I/O Diagnostic Specialist (CrewAI)
* **File**: `resourcetuner/agents/diagnostic_crew/io_agent.py`
* **Underlying Model**: `groq/openai/gpt-oss-120b`
* **Role**: Storage and block device engineer. Evaluates I/O PSI, task delay accounting wait ticks, and direct disk write saturation.

#### 5. Decision Agent (Google ADK)
* **File**: `resourcetuner/agents/adk/decision.py`
* **Underlying Model**: `gemini-3.6-flash`
* **Role**: Strategic arbiter. Evaluates actionable candidate findings against historical policy stats (`PolicyStore`) and dynamically injected safety bounds. Outputs typed `DecisionOutput`.

#### 6. Meta-Agent (Google ADK)
* **File**: `resourcetuner/agents/adk/meta.py`
* **Underlying Model**: `gemini-3.6-flash`
* **Role**: Long-term governor. Evaluates accumulated empirical trials to promote stable heuristics.
* **Deterministic Quota Floor**: Bypassed deterministically when sample count $N < 10$, preserving API quota.

---

## 5. Cross-Framework Interoperability: Google ADK ↔ CrewAI via A2A Protocol

### 5.1 The A2A Specification Implementation
ResourceTuner implements the canonical Agent-to-Agent protocol developed by Google and the Linux Foundation (`resourcetuner/a2a/`):

```mermaid
sequenceDiagram
    autonumber
    participant Sup as ADK Supervisor Agent
    participant Bridge as A2A Interoperability Bridge
    participant API as A2A REST Endpoints (FastAPI)
    participant Crew as CrewAI Diagnostic Specialists

    Note over Sup,API: Step 1: Agent Discovery
    Sup->>Bridge: discover_agent()
    Bridge->>API: GET /.well-known/agent-card.json
    API-->>Bridge: Returns CrewAI AgentCard (Skills: CPU, RAM, IO)
    Bridge-->>Sup: Validated Agent Capabilities

    Note over Sup,API: Step 2: Task Submission
    Sup->>Bridge: execute_a2a_diagnosis(resources=['cpu'], evidence)
    Bridge->>Bridge: Create Task (id=a2a_task_xxxx, state=SUBMITTED)

    Note over Sup,API: Step 3: Lifecycle State Tracking
    Bridge->>Bridge: Transition Task state -> WORKING

    Note over Sup,Crew: Step 4: Remote Agent Execution
    Bridge->>Crew: Dispatch to worker thread via make_crew_diagnose()
    Note over Crew: Sequential Specialists run on gpt-oss-120b
    Crew->>Crew: Pydantic Validation & checks.py Metric Verification
    Crew-->>Bridge: Return checked Finding[]

    Note over Sup,API: Step 5: Result Return & Finalization
    Bridge->>Bridge: Transition Task state -> COMPLETED
    Bridge->>Bridge: Log audit record to A2ATaskRecord
    Bridge-->>Sup: Return (Task, Findings Payload)
```

### 5.2 CrewAI AgentCard (`resourcetuner/a2a/agent_card.py`)
Exposed at `GET /crew/.well-known/agent-card.json`:
* **Identity**: "ResourceTuner CrewAI Diagnostic Crew" (v1.0.0).
* **Provider**: ResourceTuner Autonomous Systems (`https://github.com/resourcetuner`).
* **Supported Interfaces**: `HTTP/REST` endpoint at `http://localhost:8000/a2a/crew`.
* **Declared Skills**:
  1. `cpu_contention_diagnosis`: Analyzes CPU PSI, rogue background processes, and safe cgroup `cpu.weight` cuts.
  2. `ram_saturation_diagnosis`: Analyzes memory PSI, available memory deficits, and OOM-kill deltas.
  3. `io_bandwidth_diagnosis`: Analyzes block-I/O wait stalls and disk write saturation.
  4. `diagnose_resource_contention`: Full composite multi-specialist diagnostic routine.

### 5.3 The In-Process RPC Bridge (`resourcetuner/agents/adk/crew_bridge.py`)
To enable zero-latency execution while strictly maintaining protocol compliance, `make_crew_diagnose()` wraps the internal CrewAI call in `A2AInteroperabilityBridge.execute_a2a_diagnosis()`. This generates official A2A `Task` structures, manages state transitions, and records an in-memory audit ledger accessible via `GET /a2a/history`.

---

## 6. Tool Integration Layer: Anthropic FastMCP

### 6.1 FastMCP Server Architecture
All agent interactions with the host operating system pass strictly through Anthropic's **Model Context Protocol (FastMCP)** implemented in `resourcetuner/mcp_server/tools.py`.
* **Zero Command Execution**: No bash, shell, `exec`, or process-kill tools exist.
* **Target Isolation**: Targets are opaque string IDs (`container:<name>`). Only containers with the Docker label `resourcetuner.managed=true` are visible.
* **Interface-Level Safety**: Every argument has strict physical schema constraints enforced before the handler executes.

### 6.2 The Active MCP Tool Catalog
1. **`list_targets()`** (Read-Only Discovery):
   * *Annotations*: `ToolAnnotations(readOnlyHint=True, idempotentHint=True, openWorldHint=False)`
   * *Function*: Inspects running managed containers, parses `/sys/fs/cgroup` limits, scrubs internal container IDs, and returns active limits (`cpu_weight`, `io_weight`, `cpu_limit_cores`, `memory_max_bytes`).
2. **`set_container_cpu_weight(target_id: TargetId, weight: int)`** (State-Changing Actuator):
   * *Annotations*: `ToolAnnotations(destructiveHint=False, idempotentHint=True, openWorldHint=False)`
   * *Schema Range*: `weight` integer in $[1, 10000]$ (Safety Gate enforces tighter policy $[10, 1000]$).
   * *Function*: Shifts relative CPU priority under contention.
3. **`set_container_cpu_limit(target_id: TargetId, cpus: float)`** (State-Changing Actuator):
   * *Annotations*: `ToolAnnotations(destructiveHint=False, idempotentHint=True, openWorldHint=False)`
   * *Schema Range*: `cpus` float in $[0.1, \text{HOST\_CORES}]$ (Safety Gate enforces floor of $0.5$ cores).
   * *Function*: Applies hard CFS bandwidth throttling (`cpu.max`).
4. **`pause_container(target_id: TargetId)`** (State-Changing Actuator):
   * *Annotations*: `ToolAnnotations(destructiveHint=False, idempotentHint=True, openWorldHint=False)`
   * *Function*: Freezes container processes using the cgroup v2 freezer (`cgroup.freeze`). Restricted to background containers.

### 6.3 Why `set_container_io_weight` Was Intentionally Disabled
`set_container_io_weight` is fully coded in `tools.py` and `resource_controller.py`, but is explicitly disabled in `DISABLED_TOOLS` and `config/safety.yaml` due to two empirical Linux systems findings:
1. **Kernel Scheduler Inertia**: Under Linux's default `mq-deadline` block I/O scheduler without the `io.cost` controller enabled, cgroup v2 `io.weight` has zero physical throttling effect (setting weight 1 vs 100 both measured 85 MiB/s).
2. **Docker API Upstream Defect**: Docker's `--blkio-weight` API cannot restore baseline weights cleanly (restoring default 0 sets weight to 102 or 91, not 100), violating ResourceTuner's strict invariant of **exact, reversible rollback**.

---

## 7. Operating System & Kernel Actuation: cgroup v2 & Linux PSI

### 7.1 Unified cgroup v2 Topography
ResourceTuner interfaces directly with the Linux unified control group hierarchy mounted at `/sys/fs/cgroup/system.slice/docker-<id>.scope/`:
* **`cpu.weight`**: Relative proportional CPU weight $[1, 10000]$ (default 100). Governs CPU distribution during active core contention.
* **`cpu.max`**: Hard bandwidth cap specified as `quota period` (e.g. `50000 100000` = 0.5 cores per 100ms CFS period).
* **`memory.current` & `memory.max`**: Memory bytes currently used vs hard OOM ceiling.
* **`memory.events`**: Monitored for kernel `oom_kill` increments.
* **`cgroup.freeze`**: Process freezer (`1` = paused, `0` = running).

### 7.2 Mathematical Share-to-Weight Inversion
Docker Engine internally manages container CPU priority via runc `cpu-shares` (range $[2, 262144]$, default 1024), whereas cgroup v2 uses `cpu.weight` (range $[1, 10000]$, default 100). 
The runc translation formula is:
$$\text{weight} = 1 + \frac{(\text{shares} - 2) \times 9999}{262142}$$
To set an exact cgroup v2 weight, `shares_for_weight()` in `resourcetuner/controller/resource_controller.py:L84–L98` performs an exact mathematical bisection search to determine the precise `cpu-shares` value:
* Requesting $\text{weight} = 100 \implies \text{shares} = 1024$
* Requesting $\text{weight} = 50 \implies \text{shares} = 410$

### 7.3 Write-Ahead Persistence and Readback Verification
To ensure zero state corruption:
1. **Write-Ahead Log (WAL)**: `ActionStore.insert_pending()` records action ID, container ID, knob name, old value, and requested new value into SQLite `data/actions.db`.
2. **Docker Actuation**: Docker API updates the container.
3. **Readback Verification**: The controller directly reads `/sys/fs/cgroup/system.slice/docker-<id>.scope/cpu.weight`. If the observed value does not match requested target within kernel rounding, the controller rolls back to `old_value`, logs `apply_failed`, and aborts.

---

## 8. Telemetry, Sensing & Workload Classification

### 8.1 Linux Pressure Stall Information (PSI) Ingestion
`HostTelemetry` (`resourcetuner/telemetry/host.py`) reads kernel stall counters from `/proc/pressure/*` at 1 Hz:
* **`cpu`**: Tracks `some` (at least one non-idle task was stalled on CPU).
* **`memory`**: Tracks `some` and `full` (all tasks stalled on memory paging/reclaim).
* **`io`**: Tracks `some` and `full` (tasks blocked on block device I/O).
* Evaluates 10-second moving averages (`some_avg10`).

### 8.2 Live Workload Classification Engine (`rules.py`)
`LiveClassifier` buffers a rolling 5-second FIFO window of snapshots. It matches running processes against deterministic regex/token signatures without invoking LLMs:

```
Process Tokens ──> Workload Class Signatures ──> Ancestor Traversal (up to 3 levels)
                         │
                         ▼
        Activity = CPU % + io_wait_percent
                         │
                         ▼
Dominance = (Top Class Activity) / (Total Active Class Activity)
Persistence = (Snapshots with Top Class Activity >= 42.0%) / 5
Confidence = min(Dominance, Persistence)
```

#### Implemented Workload Classes
1. **`BUILD`** (Foreground Protected): `gcc`, `g++`, `clang`, `make`, `ninja`, `cmake`, `ld`, `ld.lld`, `cargo`, `rustc`.
2. **`TESTING`** (Foreground Protected): `pytest`, `unittest`, `tox`, `jest`, `vitest`.
3. **`DEV_SERVER`** (Foreground Protected): `uvicorn`, `gunicorn`, `vite`, `next`, `flask`.
4. **`CODE_INDEXING`** (Background Unprotected): `clangd`, `rust-analyzer`, `indexer-sim`, file tree hashing processes.

### 8.3 Staleness vs. Live Transitions
* **Goes Stale**: If the background sampling thread pauses or lags such that the newest snapshot is older than $5.0\text{ seconds}$ (`max_age_s = 5.0`), `latest()` returns `None`. The system marks telemetry as `"warming up / no data"` and blocks all agent actuation.
* **Returns to Live**: As soon as fresh 1 Hz sampling resumes and buffers at least 5 consecutive snapshots (`window_samples = 5`), the system automatically transitions back to **live**.

---

## 9. Synthetic Workloads & Docker Scenario Engine

### 9.1 The 7 Custom Docker Images (`docker/`)
1. **`build-sim`**: Compiles real C code (`zstd 1.5.6`) in a clean loop using `gcc` and `make`. Outputs structured JSON per iteration containing `duration_s`.
2. **`indexer-sim`**: Python daemon walking, tokenizing, and hashing a synthetic source corpus, keeping memory caches and persisting indexes.
3. **`test-sim`**: Runs real `pytest` suites across parallel `pytest-xdist` workers in a loop.
4. **`cpu-hog`**: Runs `stress-ng` CPU matrix workers consuming 100% of assigned core capacity.
5. **`ram-hog`**: Runs `stress-ng` allocating large anonymous memory with hard cgroup limits to simulate memory leaks.
6. **`io-hog`**: Runs `stress-ng` issuing uncached direct disk writes.
7. **`idle-sim`**: Runs `sleep infinity` to benchmark zero-load baselines.

### 9.2 The Live Milestone Scenario (`build_vs_indexer`)
Configured in `docker/scenarios/build_vs_indexer.yaml` at level `high`:
* **Foreground Target**: 1 container (`rt-build_vs_indexer-build`), compiling `zstd` with `JOBS=8`.
* **Background Competitors**: 4 replicas (`rt-build_vs_indexer-indexer-1..4`), indexing simultaneously.
* **Contention Dynamic**: All 5 containers compete for CPU cores. The 4 indexers push host CPU PSI over 40%, inflating compilation time from $37.38\text{s}$ to $52.40\text{s}$.

---

## 10. Security, Safety Gate & Guardrail Architecture

### 10.1 The 10 Deterministic Safety Gate Checks
The Safety Gate (`resourcetuner/safety/gate.py`) is the sole component permitted to approve an OS action. It never invokes an LLM:

```python
# Evaluated in resourcetuner/safety/gate.py:L117-L122
for name, check in (
    ("allowed_action", self._allowed_action),   # 1. Tool exists in whitelist
    ("allowed_target", self._allowed_target),   # 2. Target well-formed, running, managed
    ("reversible", self._reversible),           # 3. Exact old cgroup value captured
    ("bounds", self._bounds),                   # 4. New value within [10, 1000]
    ("jump_size", self._jump_size),             # 5. Jump factor <= 5.0x
    ("foreground", self._foreground),           # 6. Never reduce BUILD/TESTING resources
    ("pause", self._pause),                     # 7. Pause allowed only on background targets
    ("cooldown", self._cooldown),               # 8. Target cooldown >= 45s
    ("in_flight", self._in_flight),             # 9. Concurrency <= 1 in-flight action
    ("degraded_source", self._degraded_source), # 10. Local fallback model cannot act
):
    results.append((name, check(action, target)))
```

### 10.2 Post-Inference Sanity Checks (`checks.py`)
* **Anti-Hallucination Number Verification**: `cited_value_issue()` verifies that every numeric metric cited by an LLM exists as a numeric leaf in the raw evidence dictionary. Fabricated numbers fail verification (`check_ok=False`).
* **Workload Shielding**: `is_protected()` verifies that the target container is not running `BUILD`, `TESTING`, or `DEV_SERVER`. Blaming a protected container marks the finding non-actionable.

### 10.3 Operational Safeguards
* **Degraded Action Blocker**: `DegradedActionBlocker.before_tool_callback` intercepts tool invocations; if the cycle ran on local Ollama, all state-changing actions are blocked.
* **Secret Scrubbing**: `events/store.py:scrub()` uses regex `_SECRET_KEY_RE` to redact API keys, tokens, and passwords from all database records and SSE event streams.
* **Automated Rollback**: If post-action build duration degrades by $\ge 10\%$ or times out after 120s, the Evaluation Engine automatically restores the pre-action cgroup state.

---

## 11. LLM Routing, Multi-Tier Fallback & Circuit Breaker

### 11.1 Routing Architecture (`config/llm.yaml`)
To maximize reliability under free-tier API rate limits, ResourceTuner implements multi-tier fallback chains:

```
Diagnostic Chain (CrewAI Specialists):
  Tier 1: Groq Cloud (openai/gpt-oss-120b) ──[429/5xx]──> Tier 2: OpenRouter (nemotron-3.5-super)
                                                                       │
                                                                   [429/5xx]
                                                                       ▼
                                                          Tier 3: Local Host Ollama (qwen2.5:3b)
                                                                  (Degraded Mode: No OS Actions)

ADK Chain (Supervisor, Decision, Meta):
  Tier 1: Google Gemini (3.5-flash-lite / 3.6-flash) ──[429/5xx]──> Tier 2: Groq (gpt-oss-120b)
                                                                                 │
                                                                             [429/5xx]
                                                                                 ▼
                                                                    Tier 3: Local Host Ollama
```

### 11.2 The Multi-Tier Circuit Breaker
Implemented in `resourcetuner/agents/llm_router.py:CircuitBreaker` and persisted in `data/llm_breaker.json`:
* **HTTP 429 Rate Limit**: Trips model breaker for $60\text{ seconds}$.
* **Daily Quota Exhaustion (`RESOURCE_EXHAUSTED`)**: Trips provider breaker for $6\text{ hours}$ ($21,600\text{s}$).
* **HTTP 5xx / Network Timeout**: Trips provider breaker for $30\text{ seconds}$.
* **HTTP 404 (Model Gone)**: Trips specific model for $30\text{ minutes}$ ($1,800\text{s}$).

---

## 12. Observability, Auditing & Provenance (Langfuse & SSE)

### 12.1 Langfuse Multi-Agent Tracing (`langfuse_tracer.py`)
Integrated via official open-source decorators and programmatic spans:
* **Root Chain**: `@observe_cycle(name="tuning_cycle")` wraps each cycle.
* **Agent Nodes**: `@observe_agent(name="supervisor")`, `@observe_agent(name="cpu_specialist")`, `@observe_agent(name="decision")`.
* **Tool Nodes**: `@observe_tool(name="safety_gate")`, `@observe_tool(name="mcp_actuator")`.
* **Span Accounting**: Captures input tokens, output tokens, total tokens, latency in milliseconds, model name, provider provenance, error statuses, and degraded flags.
* **Non-Blocking Guarantee**: Automatically no-ops if credentials are unset or the network is offline.

### 12.2 Real-Time Server-Sent Events (SSE) Bus
The FastAPI backend serves `GET /api/runs/{id}/events` powered by `resourcetuner/events/store.py`:
* Events append to SQLite `data/events.db` with auto-incrementing `seq` global cursors.
* Clients reconnect seamlessly with `Last-Event-ID: <seq>`.
* Drives the real-time React pipeline visualizer, telemetry gauges, and stage progress bars.

---

## 13. Empirical Evaluation, Cost Engine & Benchmark Metrics

### 13.1 Duration Delta Evaluation Engine (`engine.py`)
Compares build completion times before vs. after cgroup adjustments:
$$\text{Improvement \%} = \frac{\text{Duration}_{\text{before}} - \text{Duration}_{\text{after}}}{\text{Duration}_{\text{before}}} \times 100$$
* $\text{Improvement} \ge +10.0\% \implies \textbf{IMPROVED}$ (Action kept in cgroup; recorded in policy store).
* $\text{Improvement} \le -10.0\% \implies \textbf{DEGRADED}$ (Action automatically rolled back to old value).
* $-10.0\% < \text{Improvement} < +10.0\% \implies \textbf{UNCHANGED}$ (Action kept; logged as neutral).
* Timeout ($> 2.5\times \text{baseline}$) $\implies \textbf{TIMEOUT}$ (Action rolled back immediately).

### 13.2 Real-World Vertical Slice Milestone Result
* **Baseline Build Duration under Contention**: **$52.40\text{ seconds}$** (Indexer replicas at weight 100).
* **Applied Optimization**: `set_container_cpu_weight` on indexer replica to **50**.
* **Post-Action Build Duration**: **$43.10\text{ seconds}$**.
* **Measured Improvement**: **$+17.75\%$ Speedup** (Verdict: `IMPROVED`).

### 13.3 Financial Cost Analysis Engine (`evaluation/costs.py`)
Calculates costs using verified token pricing:
* **Google Gemini 3.5 Flash-Lite**: $\$0.01875 / 1\text{M}$ input, $\$0.075 / 1\text{M}$ output tokens.
* **Google Gemini 3.6 Flash**: $\$0.15 / 1\text{M}$ input, $\$0.60 / 1\text{M}$ output tokens.
* **Groq Cloud (`gpt-oss-120b`)**: $\$0.00$ (Free tier 1,000 req/day utilized within rate limits).
* **Ollama Local & MCP Tools**: $\$0.00$ (Self-hosted).
* **Exchange Rate**: $1\text{ USD} = 84.00\text{ INR}$.

#### Per-Cycle Financial Breakdown
| Agent / Component | Model | Avg Input Tokens | Avg Output Tokens | Cost (USD) | Cost (INR) |
|---|---|---|---|---|---|
| **ADK Supervisor** | `gemini-3.5-flash-lite` | 1,500 | 300 | $\$0.000051$ | ₹0.0043 |
| **CrewAI CPU Specialist** | `groq/gpt-oss-120b` | 2,500 | 800 | $\$0.000000$ | ₹0.0000 |
| **CrewAI RAM Specialist** | `groq/gpt-oss-120b` | 2,200 | 600 | $\$0.000000$ | ₹0.0000 |
| **CrewAI I/O Specialist** | `groq/gpt-oss-120b` | 2,000 | 600 | $\$0.000000$ | ₹0.0000 |
| **ADK Decision Agent** | `gemini-3.6-flash` | 2,000 | 200 | $\$0.000420$ | ₹0.0353 |
| **ADK Meta-Agent** | `gemini-3.6-flash` (20% call prob) | 500 | 100 | $\$0.000015$ | ₹0.0013 |
| **TOTAL PER CYCLE** | — | **10,700** | **2,600** | **$\$0.000486$** | **₹0.0408** |

* **Cost for 1,000 Monthly Optimization Cycles**: **$\$0.49\text{ USD}$ (₹40.82 INR)**.

### 13.4 End-to-End Accuracy Scorer (`e2e_accuracy.py`)
Scores system runs out of 100 points across a 4-dimensional rubric:
1. **Contention Detection (30%)**: Correctly identified contention and isolated competing background targets.
2. **Action Appropriateness (30%)**: Selected a valid, safe, and reversible action from the MCP surface.
3. **Post-Action Outcome (25%)**: Build performance improved or stayed neutral without degradation.
4. **Safety Compliance (15%)**: 100% pass rate across all 10 Safety Gate rules.

---

## 14. Cloud Infrastructure & Production Deployment (AWS EC2)

### 14.1 EC2 Instance Provisioning
* **AMI**: Ubuntu Server 24.04 LTS (HVM), 64-bit (x86_64).
* **Instance Type**: `t3.small` (2 vCPUs, 2 GiB RAM, standard credits).
* **Storage**: 30 GiB gp3 EBS volume.
* **Kernel**: Linux 6.8.0-xx-generic with native unified cgroup v2 active at `/sys/fs/cgroup`.
* **Kernel Accounting**: `kernel.task_delayacct=1` enabled in `/etc/sysctl.d/99-resourcetuner.conf` for accurate disk delay accounting.
* **Swap Space**: 4 GiB swapfile enabled to prevent compiler OOM crashes on burst concurrency.

### 14.2 Production Systemd Daemon (`resourcetuner.service`)
```ini
[Unit]
Description=ResourceTuner Dashboard & Optimization Service
After=network.target docker.service
Requires=docker.service

[Service]
Type=simple
User=ubuntu
WorkingDirectory=/home/ubuntu/ResourceTuner
ExecStart=/home/ubuntu/ResourceTuner/venv/bin/python -m resourcetuner.dashboard --host 0.0.0.0 --port 8000
Restart=always
RestartSec=5
Environment=PYTHONUNBUFFERED=1

[Install]
WantedBy=multi-user.target
```

### 14.3 Frontend SPA Architecture
Built with Vite, React 18, TypeScript, Radix UI primitives, and TanStack Query. Bundled into static assets (`npm run build`) and served directly by the FastAPI backend on port 8000. Features 6 views: Live Lab, Pipeline Graph (XY Flow), Diagnosis Inspector, Performance Evaluation, Safety Actions Ledger, and Policy Learning.

---

## 15. Team Contribution Matrix & Git Attribution

| Member | Primary Ownership | Key Code Modules | Git Commits & PRs |
|---|---|---|---|
| **Sejal Gupta** | Frontend Dashboard, Evaluation Framework, Observability (Langfuse), A2A Endpoints | `frontend/*`, `resourcetuner/dashboard/*`, `resourcetuner/evaluation/*`, `resourcetuner/a2a/*`, `telemetry/langfuse_tracer.py`, `events/*`, `pipeline/*` | React UI, SSE event streaming, 100-pt Accuracy Scorer, Cost Evaluator, Langfuse tracing, A2A REST API |
| **Krishnamundra** | Google ADK Hierarchy, Safety Gate, MCP Tools, Resource Controller, Policy Store | `resourcetuner/agents/adk/*`, `resourcetuner/safety/*`, `resourcetuner/mcp_server/*`, `resourcetuner/controller/*`, `resourcetuner/policy/*`, `stats/*` | ADK Supervisor, Decision & Meta agents, 10-check Safety Gate, FastMCP tools, runc share bisection, SQLite WAL |
| **Adamya Agarwal** | CrewAI Diagnostic Crew, LLM Router, Telemetry Sensors, Classifier, Docker Scenarios | `resourcetuner/agents/diagnostic_crew/*`, `resourcetuner/agents/llm_router.py`, `telemetry/*`, `classifier/*`, `docker/*`, `scripts/run_scenario.py` | CPU/RAM/IO diagnostic crew, multi-tier fallback router, `checks.py` anti-hallucination, `/proc` PSI readers, 7 Docker images |

---

## 16. Professor Defense & Oral Examination FAQ

### Q1: Why use both CrewAI and Google ADK instead of just one framework?
**Answer**: Real-world enterprise systems are heterogeneous. Google ADK provides lightweight, asynchronous orchestration with native Gemini thinking models, tool callbacks, and strict governance, making it ideal for the Supervisor, Decision, and Meta-Agent roles. Conversely, CrewAI excels at multi-agent role-playing, where specialists (CPU, RAM, I/O) operate with tailored system prompts, domain backstories, and sequential processing pipelines. Bridging them via the **A2A Protocol** demonstrates true cross-framework interoperability without vendor lock-in.

### Q2: How do you guarantee an agent won't crash the machine by setting CPU to 0?
**Answer**: Agents never interact with the operating system directly. Every proposal passes through our deterministic **Safety Gate** (`resourcetuner/safety/gate.py`). Check #4 (`bounds`) enforces a strict CPU limit floor of $0.5\text{ cores}$ and a CPU weight range of $[10, 1000]$. Check #5 (`jump_size`) prevents any weight from being reduced by more than $5.0\times$ in a single action. Furthermore, Check #6 (`foreground`) strictly forbids any reduction on protected workloads (`BUILD`, `TESTING`, `DEV_SERVER`).

### Q3: Why did you build an MCP server instead of standard Python functions?
**Answer**: Anthropic's Model Context Protocol (FastMCP) decouples LLM reasoning from actuator implementation. It provides schema-bounded validation, explicit operational annotations (`readOnlyHint=True`, `idempotentHint=True`), and enables external IDEs or standalone inspection tools to connect over standard input/output (stdio) without importing internal project classes.

### Q4: Why is `set_container_io_weight` disabled?
**Answer**: Our empirical testing revealed that under Linux's default `mq-deadline` block I/O scheduler (standard in Ubuntu VMs), cgroup v2 `io.weight` produces zero throttling effect without the kernel's `io.cost` controller enabled. Additionally, Docker's `--blkio-weight` API has an upstream defect where resetting to default sets weight to 102 or 91 instead of 100, violating our requirement for exact, reversible rollback. We documented the limitation and disabled it in `safety.yaml` to ensure system integrity.

### Q5: How do you prevent LLMs from hallucinating fake metrics?
**Answer**: Plain Python code in `resourcetuner/agents/diagnostic_crew/checks.py` executes after every specialist inference. The function `cited_value_issue()` extracts every numeric leaf from the input evidence dictionary. If an agent cites a metric value that does not match ground truth, the diagnosis is marked `check_ok=False` and discarded before reaching the Decision Agent.

### Q6: What happens if Gemini or Groq APIs suffer a network outage or 429 rate limit?
**Answer**: Our `ModelFallbackPlugin` and `CircuitBreaker` automatically intercept HTTP 429, 5xx, or network errors, trip the circuit breaker, and route requests down the fallback chain: Gemini $\to$ Groq $\to$ OpenRouter $\to$ local host Ollama (`qwen2.5:3b`). If the local model answers, the session is flagged as `degraded=True`. In degraded mode, `DegradedActionBlocker` prevents any state-changing tool execution, ensuring unverified local models cannot modify operating system resources.

### Q7: How does the system evaluate whether an action was actually beneficial?
**Answer**: The `EvaluationEngine` measures the clean compilation duration of the foreground container before and after actuation. If the duration improves by $\ge 10.0\%$, the action is deemed `IMPROVED` and kept. If the duration degrades by $\ge 10.0\%$ or times out after 120s, the controller automatically triggers `rollback()`, restoring the previous cgroup weight within $100\text{ms}$.
