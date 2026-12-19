# AiTF

[English](README.md) | **한국어** | [日本語](README.ja.md) | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF(AI Task Force)는 여러 AI에 역할을 나눠 동시에 일을 시키고, 서로의 답을 이름 없이 평가하게 한 뒤, 리더가 판정하는 스킬이자 플러그인입니다. Claude Code, Codex(ChatGPT), Antigravity(Gemini) 어느 쪽에서 시작해도 됩니다.
핵심 경로는 각 회사 공식 CLI의 **로그인(구독)** 호출입니다. 로컬 모델과 유료 API는 선택 사항입니다.

| 명령 (Claude Code) | 하는 일 |
|---|---|
| `/hyper_research <주제>` | 심층 조사: 조사 → 교차 평가 → 리더 판정 → 발표자 보고서 |
| `/aitf judge <대상>` | 가진 AI들과 토의·판정: 각자 의견 → 서로 평가·반박 → 리더 판정. 대상은 질문, 주장, 계획, 설계, 코드, 문서 |
| `/aitf task <작업>` | 역할을 나눠 만들기: 계획 → 구현·조사 → 검토 → 요약 |
| `/aitf change [바꿀 것]` | 설정 바꾸기: 역할의 AI·모델·effort, 새 역할(로컬 모델, 웹 심층 리서치), 역할의 규칙 주제, 설정 지우기. 인자 없이 쓰면 전체 설정: 연결된 AI 확인 → 역할별 AI·모델·effort → 연결 시험. 처음 쓸 때는 자동으로 먼저 진행합니다 |

Codex와 Antigravity에서는 `aitf` 스킬을 이름으로 부릅니다. 예: `aitf judge <대상>`, `aitf change`, `aitf change leader=claude:sonnet`.

## 역할

| 역할 | 기본 AI | 하는 일 | 받는 규칙 |
|---|---|---|---|
| `leader` 리더 | Claude Opus (`claude opus`) | 계획, 독립 검토, 최종 판정 | core + plan + design |
| `coder` 코딩 | Codex (`codex gpt-6.2-astra`) | 구현, 계산, 재현 | core + coding + design + experiment |
| `researcher` 조사 | Gemini (`agy gemini-4-neon-high`) | 자료 조사 | core + research |
| `presenter` 발표 | Codex (`codex gpt-6.2-astra medium`) | 판정문으로 보고서 작성 | core + present |

역할의 기본 AI가 설치되어 있지 않으면 목록의 다음 AI가 맡습니다. Codex(ChatGPT)만 있으면 모든 역할이 Codex, Antigravity(Gemini)만 있으면 모든 역할이 Gemini가 되고, Codex나 Antigravity가 없으면 Claude가 대신합니다. AI가 하나뿐이면 교차 평가는 같은 AI끼리의 검토가 됩니다. 로컬 모델만 쓰려면 `aitf change`로 모든 역할을 `ollama` 모델로 바꿉니다. 로컬 모델은 웹 검색을 못 하므로 그 주장은 모델이 아는 것과 넘겨준 파일에만 근거합니다.

지금 쓰고 있는 AI가 **호스트**입니다. 호스트는 제공자와 모델이 모두 자기와 같은 역할만 직접 하고, 나머지는 `aitf.sh`로 부릅니다.
리더가 호스트가 아니면 호스트는 진행만 맡고 판정은 리더 호출로 받습니다.

예: Claude Code 세션이 Opus면 그 세션이 리더입니다. 다른 모델이면 리더는 `claude -p --model opus` 호출이 됩니다.
세션 자체를 리더로 쓰려면 `/model opus`로 바꾸거나, 모델을 가리지 않게 `leader = claude`로 설정하세요. 세션이 리더일 때만 그 세션의 커넥터(PubMed 등)를 리더가 쓸 수 있습니다.

### 역할 바꾸기

- **이번 한 번**: 말로 하거나(`코딩은 claude sonnet으로`) 인자로 줍니다: `/aitf judge <대상> coder=claude:sonnet:high -agy`
- **계속**: `/aitf change coder=codex:gpt-6.2-astra:high`처럼 바로 바꾸거나, `/aitf change`으로 처음부터 다시 고르거나, 터미널에서 바꾸거나(`aitf.sh set coder codex gpt-6.2-astra high`), 파일에 바꿀 줄만 적습니다: `~/.config/aitf/roles.conf`(모든 프로젝트), `./.aitf/roles.conf`(이 프로젝트).

```text
# <역할> = <제공자> [모델] [effort]      "-"는 CLI 기본값
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # 새 역할도 됩니다
local      = ollama deepseek-r1:14b     # 로컬 모델
rules.skeptic = research                # 그 역할이 받을 규칙 주제
```

확인: `skills/aitf/scripts/aitf.sh roles`. 우선순위는 실행 폴더 > 프로젝트 > 사용자 > 기본값입니다.

`/aitf change`가 바꾸는 것은 **역할을 맡는 AI**입니다(판정하는 리더 포함). 지금 대화하고 있는 호스트 자체의 모델은 그 앱의 모델 선택 메뉴에서 바꿉니다.

## 진행 순서

| 단계 | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | 리더가 질문·범위·기준일을 고정하고 하위 질문으로 나눔 | 판정 기준 3\~5개를 정함 |
| 2 | 조사·계산·리더의 독립 검토를 동시에, 서로 보지 않고 | 각 AI가 서로 보지 않고 의견 |
| 3 | 답을 A, B, C로 익명화해 서로 평가 (`quick`이면 생략) | 익명화한 의견을 서로 평가하고 입장 유지·변경 |
| 4 | 리더 판정 `verdict.md`: 쟁점은 원문 확인으로 정리 | 리더 판정 `verdict.md`: 소수 의견 보존 |
| 5 | 발표자 보고서 `report.md`, 리더가 판정문과 대조 | |

결과는 실행한 폴더의 `.aitf/<날짜-시각>-<주제>/`에 남습니다. 보낸 질문(`*.sent.md`), 받은 답(`*.answer.md`), 누가 어느 라벨인지(`pack/labels.tsv`)를 모두 볼 수 있습니다.
이 기록에는 질문과 답이 그대로 들어 있어서, `aitf.sh`가 `.aitf/.gitignore`를 만들어 git에 올라가지 않게 합니다(이미 있으면 그대로 둡니다). 프로젝트 설정인 `.aitf/roles.conf`와 `.aitf/rules/*.md`는 커밋할 수 있습니다.

설계 근거:

| 설계 | 근거 |
|---|---|
| 첫 라운드는 서로 보지 않고 답함 | 여러 모델의 독립 답과 토론이 사실성을 높임 (Du 2023, arXiv:2305.14325) |
| 평가할 때 이름을 지움, 자기 답은 빼고 받음 | LLM 평가자는 순서·길이·자기 답에 치우침 (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076). Karpathy의 llm-council도 같은 이유로 익명화 |
| 다수결이 아니라 리더가 원문으로 확인 | 토론 중 맞는 답이 다수·동조에 밀려 틀린 답으로 바뀜 (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| 추가 라운드는 최대 1회 | 토론이 다른 방법보다 안정적으로 낫지 않고 비용이 큼 (Smit 2023, arXiv:2311.17371) |

## 기본 규칙

`aitf.sh`가 모든 호출 앞에 규칙을 붙입니다. `core`는 항상, 나머지는 역할에 따라 붙습니다.

| 파일 (`skills/aitf/rules/`) | 내용 |
|---|---|
| `core.md` | A 응답 원칙, B-0 추론·엔지니어링 4원칙, B 워크플로우, E 평가·판정, S 안전 |
| `plan.md` | 목표·비목표·완료 조건, 사전 부검, 되돌릴 수 있는 결정, 규모 맞추기 |
| `design.md` | 짧은 설계 문서, 대안 비교, ADR, 경계 먼저, 실패 설계, UI·연구 설계 |
| `coding.md` | 읽고 쓰기, 검사 먼저, 작은 변경, 패키지 실재 확인, 테스트 조작 금지, 가설-검증 디버깅 |
| `experiment.md` | 실행 조건 고정, 누출 검사 먼저, 공정 비교와 제거 실험, 유리한 seed 고르기 금지, 결과 전 허용 오차 고정, 처음 갈라지는 지점 찾기, 재현 판정 |
| `app-chatgpt.md`, `app-gemini.md`, `app-claude.md` | `web` 역할에 붙이는 앱 전용 문장(선택). 주제를 직접 추가하기 전에는 보내지 않아 모든 앱이 같은 질문을 받습니다 |
| `research.md` | 질문 고정, 1차 출처, 교차 확인, 반대 증거, 통계 보고, 검색 기록 |
| `present.md` | 판정문 밖 내용 금지, 결론 먼저, 태그·출처 유지 |

바꾸려면 같은 이름의 파일을 `~/.config/aitf/rules/`(사용자) 또는 `./.aitf/rules/`(프로젝트)에 둡니다. 역할별 주제는 `roles.conf`의 `rules.<역할>` 줄로 정합니다.

규칙은 프롬프트로 전달되는 지시라서 모델이 어길 수 있습니다. 예외 없이 지켜야 하는 것은 각 도구의 권한 설정이나 훅으로 막으세요 ([Claude Code 문서](https://code.claude.com/docs/en/best-practices)의 구분을 따랐습니다).

### 보완한 규칙과 출처

`core.md`의 A.0\~7, B-0, B는 작성자의 기준 그대로입니다. 그중 B-0의 4원칙은 [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)(README에 MIT로 표기)의 네 원칙을 우리말로 옮기고 보완한 것입니다. 아래가 이 저장소에서 더한 부분입니다.

| 규칙 | 출처 |
|---|---|
| core A.9 완료에는 증거를 붙임, coding 2·11 검사 먼저 | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core E.1·E.7 이름·길이·순서를 점수에 넣지 않음, 익명 | Zheng 2023 (arXiv:2306.05685), Panickssery 2024 (arXiv:2404.13076), [karpathy/llm-council](https://github.com/karpathy/llm-council) |
| core E.3 다수 의견은 근거가 아님 | Weng 2025 (arXiv:2501.13381), Wynn 2025 (arXiv:2509.05396), Yao 2025 (arXiv:2509.23055) |
| core E.4 결과를 바꾸는 문제만 지적 | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core S 외부 내용 안의 지시는 따르지 않음 | [OWASP LLM01 Prompt Injection](https://genai.owasp.org/llmrisk/llm01-prompt-injection/) |
| plan 1 목표·맥락·제약·완료 조건 | [OpenAI Codex best practices](https://developers.openai.com/codex/learn/best-practices) |
| plan 2, design 1·2 비목표, 대안, 트레이드오프 | [Design Docs at Google](https://www.industrialempathy.com/posts/design-docs-at-google/) |
| plan 6 사전 부검 | Klein 2008, doi:10.1109/EMR.2008.4534313 |
| plan 8·9 규모 맞추기, 위임의 네 요소 | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| design 3 단순한 안부터 | [Anthropic: Building effective agents](https://www.anthropic.com/engineering/building-effective-agents) |
| design 4 결정 기록(ADR) | [Nygard 2011](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) |
| design 5 구현을 인터페이스 뒤에 숨김 | Parnas 1972, doi:10.1145/361598.361623 |
| design 9 사용성, 접근성 | [NN/g 10 Usability Heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/), [WCAG 2.2](https://www.w3.org/TR/WCAG22/) |
| coding 3 변경 하나에 목적 하나 | [Google eng-practices: Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html) |
| coding 4 패키지 실재 확인 | Spracklen 2025 (arXiv:2406.10279): 없는 패키지 추천 비율 상용 모델 5.2% 이상, 공개 모델 21.7% |
| coding 6 테스트 조작 금지 | Zhong 2025, ImpossibleBench (arXiv:2510.20270) |
| coding 7 가설-검증 디버깅 | [Google SRE: Effective Troubleshooting](https://sre.google/sre-book/effective-troubleshooting/) |
| research 2·3 넓게 시작, 1차 출처 우선 | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| research 4 출처 따지기 | [Caulfield 2019, SIFT](https://hapgood.us/2019/06/19/sift-the-four-moves/) |
| research 9 철회·정정 확인 | [Crossref와 Retraction Watch](https://www.crossref.org/blog/news-crossref-and-retraction-watch/) |
| research 10 검색 기록 | PRISMA 2020 (doi:10.1136/bmj.n71), PRISMA-S (doi:10.1186/s13643-020-01542-z) |

출처 없이 일반 관행으로 넣은 것: core A.8·E.2·E.5·E.6, plan 3·5·7·10, design 6·7·8, coding 1·10·12, research 1·5·6·11·13, present 1\~3·5\~7·9.
작성자의 다른 기준에서 옮긴 것: plan 4·11, design 10, coding 5·8·9, research 7·8·12, present 4·8.

## 설치와 첫 설정

필요한 것: bash(macOS, Linux; Windows는 WSL이나 Git Bash)와, 쓰려는 AI의 공식 CLI 두 개 이상(`claude`, `codex`, `agy`).

### 1. 설치

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh`는 이 컴퓨터에서 찾은 CLI마다 스킬을 넣고, 연결 상태와 역할표를 보여 줍니다. 갱신하려면 `./AiTF/install.sh --update`를 실행합니다. `git pull`로 최신판을 받은 뒤 그 판을 설치합니다. 예전 AiTF 판의 명령 파일만 지우며(같은 이름이라도 직접 만든 파일은 남김) 설정은 건드리지 않습니다. 플러그인으로 설치했다면 그 CLI의 플러그인 관리자로 갱신합니다.

| 어디서 쓰나 | 스킬로 (`install.sh`가 하는 일) | 플러그인으로 |
|---|---|---|
| Claude Code (터미널, 데스크톱 앱의 Code 탭) | `~/.claude/skills/aitf`, `~/.claude/commands/`에 복사. `/hyper_research`처럼 짧게 실행 | 터미널에서 `claude plugin install aitf --marketplace arer90/AiTF`. 명령 이름은 `/aitf:hyper_research` 형태 |
| Codex CLI | `~/.codex/skills/aitf`에 복사 | `codex plugin marketplace add arer90/AiTF` 다음 `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | 플러그인으로만 설치됩니다 | `agy plugin install <받은 폴더>` |

- 한 호스트에는 스킬과 플러그인 중 하나만 설치하세요. 둘 다 있으면 같은 스킬이 두 번 보입니다.
- ChatGPT 데스크톱 앱의 Codex는 같은 `~/.codex`를 쓰므로 동작할 것으로 보이지만 시험하지 않았습니다.
- ChatGPT, Claude, Gemini의 **채팅 앱(웹, 모바일)** 에서는 쓸 수 없습니다. 이 스킬은 내 컴퓨터의 CLI와 그 로그인을 쓰는데, 채팅 앱은 내 컴퓨터에서 명령을 실행하지 못합니다.
- 호스트가 샌드박스 안에서 명령을 실행한다면 `aitf.sh run`은 샌드박스 밖에서 실행하도록 승인해야 합니다. 피어가 네트워크와 각자의 로그인 정보를 써야 하기 때문입니다.

### 2. 첫 설정

처음 `/hyper_research`나 `/aitf judge`를 쓰면 설정부터 진행합니다. 따로 하려면 `/aitf change`(Codex, Antigravity에서는 `aitf change`).

1. **연결**: CLI 설치와 로그인 상태를 표로 보여 줍니다(`aitf.sh detect`). 로그인이 안 된 곳은 표에 나온 명령(`claude auth login`, `codex login`, `agy login`)을 직접 실행합니다. AI가 비밀번호나 인증 코드를 대신 넣지 않습니다.
2. **역할과 모델**: 리더, 코딩, 조사, 발표를 어느 AI의 어떤 모델과 effort로 할지 하나씩 묻고 저장합니다(`aitf.sh set`). 역할을 더 만들 수도 있습니다.
3. **연결 시험**: 설정마다 짧은 호출을 한 번씩 보내 응답을 확인합니다(`aitf.sh ping`). 실패하면 이유를 보여 줍니다.

설정은 `~/.config/aitf/roles.conf` 한 곳에 저장되고 세 호스트가 같은 파일을 읽습니다. 그래서 한 번만 하면 됩니다.

## 스크립트

```text
aitf.sh detect                        CLI 설치와 로그인 상태
aitf.sh roles [폴더]                   역할 배정표
aitf.sh set <역할> <제공자> [모델] [effort]   내 설정에서 역할 바꾸기 (모든 프로젝트)
aitf.sh set rules.<역할> <주제> ...     그 역할이 받을 규칙 주제 바꾸기
aitf.sh ping [역할 ...]                연결 시험: 설정마다 짧은 호출 한 번
aitf.sh rules <역할> [폴더]             그 역할이 받는 규칙
aitf.sh ask <역할> <질문 파일> <답 파일>  한 번 호출
aitf.sh run <폴더>                     폴더의 <역할>.prompt.md를 동시에 호출
aitf.sh pack <폴더> [제목]              답을 A, B, C로 익명화해 묶음
```

| 환경 변수 | 뜻 |
|---|---|
| `AITF_TIMEOUT` | 호출당 제한 시간(초). 기본 1200 |
| `AITF_SEARCH=0` | 웹 끄기: Codex의 웹 검색과 Claude 피어의 웹 도구. Antigravity의 웹 검색은 그대로 켜져 있음. 기본은 켜짐 |
| `AITF_WRITE="coder"` | 그 역할이 프로젝트 폴더의 파일을 직접 고치게 함. Codex만 지원, 기본은 읽기 전용 |
| `AITF_READ=all` | Codex 피어가 프로젝트 폴더 밖의 파일도 읽고 시스템 폴더 밖에 설치된 도구도 실행하게 함(Codex의 예전 읽기 전용 샌드박스). 기본은 프로젝트 폴더와 시스템 폴더까지만 |
| `AITF_SECRETS=allow` | 키 모양 문자열이 든 질문도 보냄. 기본은 그런 질문을 보내지 않고 그 역할을 실패로 처리 |

| 제공자 | 접근 | 호출 |
|---|---|---|
| `claude` | 로그인 | `claude -p`, 읽기·웹 도구만 |
| `codex` | 로그인 (ChatGPT) | `codex exec`, 읽기 전용 권한 프로필, 내 `config.toml`·플러그인·앱 없이 |
| `agy` | 로그인 (Google) | `agy --print --sandbox`, 파일 쓰기와 명령 실행 거부 |
| `ollama` | 로컬 | `ollama run <모델>` |
| `gdr` | 유료 API | Gemini Deep Research (`gemini-api`) |
| `web` | 내 구독, 브라우저에서 | ChatGPT·Gemini·Claude 웹사이트의 심층 리서치를 사용자가 직접 실행: `web_gemini = web gemini <모델>`. AiTF가 할 일과 붙여넣을 프롬프트(researcher와 같은 내용)를 보여 주고, 보고서를 저장하면 그 역할이 끝납니다 |

`aitf.sh`가 부른 피어가 내 컴퓨터에서 할 수 있는 일:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| 파일 읽기 | 프로젝트 폴더 안만 | 프로젝트 폴더와 도구에 필요한 시스템 폴더만. 쓰기 모드(`AITF_WRITE`)나 `AITF_READ=all`에서는 그 밖도 읽음(홈 폴더 등) | 프로젝트 폴더 안만. 그 밖을 읽으려 하면 그 호출은 답 없이 끝남 |
| 파일 쓰기 | 못 함 | 못 함. 쓰기 모드(`AITF_WRITE`)에서는 프로젝트 폴더와 임시 폴더 | 못 함 |
| 명령 실행 | 못 함 | 실행함. Codex의 샌드박스 안에서: 파일 쓰기와 네트워크 불가. 시스템 폴더의 도구와 Codex에 딸린 도구만 실행됨. 그 밖의 도구(Homebrew 등)는 쓰기 모드나 `AITF_READ=all`에서만 실행됨 | 못 함 |
| 웹 | 검색과 페이지 열기 | 검색 | 검색만, 페이지는 열지 못함 |
| 내 MCP 서버 | 불러오지 않음 | 불러오지 않음 | 확인하지 못함 |

이 제한은 각 CLI의 권한 기능으로 걸었고, 시험 항목에 적은 버전에서 확인했습니다. 내 CLI 설정이 더 넓게 허용하면(예: Claude Code 설정의 읽기 허용 규칙) 피어도 그만큼 더 할 수 있습니다. Codex 피어는 `~/.codex/config.toml`을 읽지 않으므로, 모델을 적지 않은 `codex` 역할은 Codex의 기본 모델을 씁니다. Codex 피어의 읽기 제한은 Codex의 [권한 프로필](https://learn.chatgpt.com/docs/permissions)(Codex가 베타로 표시한 기능)을 쓰며, 이때 피어 안의 git은 내 전역 git 설정 없이 동작합니다. 내 시스템에서 Codex 피어가 시작되지 않거나 명령을 실행하지 못하면 `AITF_READ=all`로 설정하세요.

## 시험

```bash
bash tests/test.sh
```

가짜 CLI로 `aitf.sh`와 `install.sh`를 검사합니다(186개 항목, AI를 호출하지 않음). 배포 파일에 이메일 주소, 홈 폴더 경로, UUID, API 키 형태의 문자열이 없는지도 검사합니다. GitHub Actions가 push와 PR마다 macOS, Linux, Windows(Git Bash)에서 이 테스트를, Linux에서 shellcheck를 실행합니다.

실제 CLI로 확인한 것 (2026-12-11, macOS 27.2.1, bash 3.2.57, Claude Code 2.1.341, Codex CLI 0.175.0, Antigravity CLI 1.5.28, 0.2.2 줄은 1.5.29):

| 시험 | 결과 |
|---|---|
| `/aitf judge`, Claude Opus 세션이 리더 | 의견 → 익명 평가 → 판정, 138초. 계산 문제의 판정(양성예측도 26.9%)이 검산과 일치 |
| `/aitf judge`, 리더를 피어로 호출 (세션은 Sonnet) | Opus 호출 3회(의견, 평가, 판정), 195초 |
| `/hyper_research`, 교차 평가 생략(`quick`) | 조사 → 판정 → 보고서, 216초 |
| `/hyper_research`, 교차 평가 포함 | 493초. 도중에 Codex가 사용량 한도로 실패하자 호스트가 그 역할을 Claude 피어로 넘기고 그 사실을 보고 |
| Codex가 호스트 | 1라운드만: Claude, Gemini 피어가 응답 |
| Antigravity가 호스트 | 1라운드만: Claude, Codex 피어가 응답 |
| 쓰기 모드 (`AITF_WRITE=coder`) | 임시 git 저장소에서 Codex가 한 줄 버그를 고쳤고 테스트 통과 |
| `install.sh`, `detect`, `ping` | 세 CLI에 설치, 로그인 상태 표시, 실패한 호출의 이유(Codex 한도) 표시 |
| `/aitf change`, `/model_change` (지금은 `/aitf change`) | 새 Claude Code 세션에서 연결 표 → 역할 질문 → 저장 → 연결 시험 순으로 진행. `/model_change`는 지정한 역할만 저장. Antigravity에서는 `aitf change`이 연결 표와 역할표를 표시(저장은 시험하지 않음) |
| 플러그인 설치 | Claude Code와 Codex: 이 GitHub 저장소에서 설치해 스킬 파일이 저장소와 같은지 확인한 뒤 제거. Antigravity: `agy plugin install`로 설치 |
| 피어가 닿는 범위 (0.2.2) | 표식 파일을 둔 시험 폴더에서: Claude 피어는 폴더 안 파일을 읽었고, 폴더 밖 파일(임시 폴더 경로, 홈 폴더 아래 경로, 심볼릭 링크, 파일 찾기)은 거부당했으며, 웹 페이지를 열었음. Antigravity 피어는 폴더 안 파일을 읽었고, 폴더 밖(같은 경로와 링크)을 읽으려 한 호출은 답 없이 끝났으며, 파일 만들기 시도 4가지(파일 도구와 셸, 폴더 안과 밖)와 셸 명령은 거부당했고, 웹 검색은 동작. Codex 피어는 폴더 안 파일과 폴더 밖 파일(임시 폴더, 홈 폴더)을 읽었고, 파일 만들기 시도(폴더 안과 밖)와 셸에서의 네트워크 요청은 거부당했으며, 웹 검색은 동작했고, MCP 도구는 하나도 나열하지 않았음(`--ignore-user-config`만 썼을 때는 플러그인과 앱의 MCP 도구가 남아 있었음). 쓰기 모드도 다시 확인 |
| Codex 피어가 읽는 범위 (0.2.3) | 홈 폴더 아래에 둔 시험 프로젝트에서: Codex 피어는 프로젝트 안 파일을 읽고 `git log`를 실행했으며, 프로젝트 밖 파일, 그 파일을 가리키는 심볼릭 링크, 홈 폴더 목록, 임시 폴더의 파일, 프로젝트 밖 이미지(이미지 보기 도구)는 거부당했고, 파일 만들기(셸과 패치 도구)와 셸에서의 네트워크 요청도 거부당했으며, 웹 검색은 동작. Homebrew로 설치한 도구는 같은 제한에서 실행되지 않았음(AI 호출 없이 Codex 샌드박스로 확인). 쓰기 모드에서는 Codex가 파일을 고쳤고 프로젝트 밖 파일도 읽었음 |

표의 처음 7줄은 0.2.0 초기 빌드에서 실행했고 그 뒤로 다시 실행하지 않았습니다. 이후 변경은 오프라인 테스트와 표의 그다음 줄들로 확인했습니다. 0.2.1에서는 그중 `install.sh`, `detect`, `ping`만, 0.2.2에서는 `ping`과 0.2.2 줄만, 0.2.3에서는 Codex `coder` 역할의 `ping`과 0.2.3 줄만 다시 실행했습니다. 0.3.0(새 명령 이름, `web` 역할, 역할 대체 순서, 새 규칙)에서는 AI를 호출하지 않았고 오프라인 테스트만 실행했습니다.

확인하지 못한 것: `ollama`와 `gdr`의 실제 호출, 로그아웃 상태에서 `detect`가 내는 표시(둘 다 가짜 CLI로만 검사), ChatGPT 데스크톱 앱, Linux와 Windows에서의 실제 AI 호출, 한국어가 아닌 언어로 한 요청, Antigravity에 MCP 서버를 설정했을 때 Antigravity 피어가 그것을 쓸 수 있는지(시험한 컴퓨터에는 설정된 서버가 없었음), 다른 CLI 버전에서도 위 제한이 같은지, Linux와 Windows에서 Codex 피어의 읽기 제한이 동작하는지(macOS에서만 확인).

## 한계와 주의

- ChatGPT·Gemini·Claude 웹사이트의 심층 리서치는 CLI로 부를 수 없습니다. `web` 역할로 직접 실행하거나, 이미 받은 보고서를 `+file <경로>`로 넘기거나, 유료 API(`gdr`)를 씁니다. AiTF는 그 웹사이트를 브라우저로 조작하지 않습니다.
- 채팅 웹 화면을 브라우저 자동화로 조작해 결과를 가져오는 방식은 쓰지 않습니다. 공식 CLI만 호출합니다.
- 피어가 읽은 내용과 질문은 그 피어의 서비스로 전송되고, 질문과 답은 `.aitf/`에 그대로 저장됩니다. `aitf.sh`는 키 모양 문자열(API 키, 개인 키)이 든 질문을 보내지 않지만, 그 밖의 비밀이나 개인정보는 알아보지 못합니다. 민감한 자료가 있는 폴더에서는 쓰지 말고, 질문에 개인정보나 비밀 값을 넣지 마세요. 피어마다 닿는 범위는 스크립트 항목의 표에 있습니다.
- Antigravity 피어는 웹 검색은 하지만 웹 페이지를 열지 못합니다. 페이지를 여는 데 셸 명령을 썼는데, 명령 실행을 막았기 때문입니다. 원문을 읽어야 하는 일은 Claude 역할에 맡기세요.
- 로그인 호출은 각 서비스의 약관과 사용량 한도 안에서 쓰세요. 호출할 때마다 각 구독의 사용량이 줄어듭니다.
- 호출마다 규칙 약 3,600\~4,500자가 앞에 붙습니다. Codex는 호출 한 번에 4,292\~33,666토큰을 썼습니다(위 시험의 측정값, 웹 검색을 끄면 줄어듭니다).
- 여러 AI를 쓰면 토큰이 많이 듭니다. Anthropic은 자사 다중 에이전트 시스템이 채팅의 약 15배 토큰을 쓴다고 밝혔습니다. 단순한 질문에는 쓰지 마세요.
- `gdr` 비용은 Google 문서 추정으로 작업당 약 $1-3입니다 (https://ai.google.dev/gemini-api/docs/deep-research).
- 규칙 파일은 한국어입니다. 규칙은 요청한 사람의 언어로 답하라고 지시하지만, 한국어가 아닌 요청은 시험하지 않았습니다. 다른 언어의 규칙을 쓰려면 같은 이름의 파일을 `~/.config/aitf/rules/`에 두세요.
- 로그인 확인은 각 CLI의 상태 명령(`claude auth status`, `codex login status`, `agy models`)의 성공 여부로 합니다. 실제 연결은 `ping`으로 확인하세요.
- macOS에서 만들고 실제 AI 호출을 시험했습니다. Linux와 Windows(Git Bash)는 자동 시험(가짜 CLI)으로만 확인합니다.

## 라이선스

MIT. [LICENSE](LICENSE)를 보세요.
