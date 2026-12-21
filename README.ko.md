# AiTF

[English](README.md) | **한국어** | [日本語](README.ja.md) | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

**Hyper Research (Hyper) — 다중 AI 심층 연구**

AiTF(AI Task Force)는 스킬이자 플러그인입니다. 요청 하나를 여러 AI에 역할별로 동시에 맡깁니다. AI들은 서로의 답을 보지 않고 답한 뒤, 이름을 가린 채 서로의 답을 평가합니다. 마지막에 리더 AI가 판정합니다.
Claude Code, Codex(ChatGPT), Antigravity(Gemini) 어디서든 시작할 수 있습니다. 각 회사의 공식 CLI를 내 **로그인**(구독)으로 부릅니다. 로컬 모델과 유료 API는 선택 사항입니다.

## 기능

| 명령 (Claude Code) | 하는 일 |
|---|---|
| `/hyper_research <topic>` / `/hyper` | 다중 AI 심층 연구 · 독립 조사 → 익명 교차 검토 → 판정 → 보고서 |
| `/aitf judge <대상>` | 가진 AI들과 토의·판정: 각자 의견 → 서로 평가·반박 → 리더 판정. 대상은 질문, 주장, 계획, 설계, 코드, 문서 |
| `/aitf task <작업>` | 역할을 나눠 만들기: 계획 → 구현·조사 → 검토 → 요약 |
| `/aitf change` | 연결 및 기본 설정 |
| `/aitf init` | 프로젝트 목표와 완료 기준 저장 또는 이어가기 |
| `/aitf model` | 역할 목록 확인 및 프로젝트별 모델 변경 |
| `/aitf frontier on` · `off` · `status` | 판단 지침 켜기·끄기·상태 확인, 기본 OFF |

Hyper는 조사와 검토를 조율합니다. 각 서비스의 전문 심층 리서치를 쓰려면 아래처럼 서비스를 지정하세요. AiTF는 사이트별 요청문을 준비하고 사용자가 직접 실행한 보고서를 기다립니다. 심층 리서치만 요청하면 Hyper가 시작되지 않습니다.

> aitf hyper 오프라인 문헌 관리 도구를 비교해 줘. 자료 수집은 ChatGPT Deep Research, Gemini Deep Research, Claude Research의 웹 역할만 사용하고 유료 API는 제외해 줘.

- **역할**: leader, coder, researcher, presenter에 원하는 역할을 더할 수 있습니다. 역할마다 AI, 모델, effort를 따로 정합니다.
- **독립 답변과 익명 평가**: 첫 라운드에서는 어느 AI도 다른 AI의 답을 보지 않습니다. 그다음 답을 A, B, C로 익명화해 평가하고, 어느 AI도 자기 답은 받지 않습니다.
- **근거로 판정**: 규칙은 리더에게 다수결이 아니라 원 출처를 확인해 쟁점을 정리하라고 지시합니다.
- **기록**: 실행의 모든 프롬프트와 답을 `.aitf/`에 남깁니다. 그 폴더에 `.gitignore`가 없으면 `aitf.sh`가 git에서 빼는 `.gitignore`를 만듭니다.
- **피어 제한**: 피어는 기본적으로 읽기 전용이고, 호출마다 시간 제한이 있습니다. Claude와 Codex 피어는 웹 검색을 끌 수 있고, 키 모양 문자열이 든 프롬프트는 보내지 않습니다.
- **사용 한도**: 사용 한도나 속도 제한에 걸린 피어는 `LIMIT`로 표시됩니다. 받은 답으로 진행할지, 역할을 다른 AI에 넘길지, 기다릴지 고릅니다.
- **요청할 때만 그림**: 요청에 `fig`를 넣으면 마지막 문서를 쓰는 AI에게 그림을 2개까지 요청합니다. 저널 그림(PDF, SVG, PNG)이나 Mermaid 그림입니다.

## 빠른 시작

필요한 것: bash(macOS, Linux; Windows는 WSL이나 Git Bash)와, 쓰려는 AI의 공식 CLI 두 개 이상(`claude`, `codex`, `agy`).

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

먼저 `aitf model`로 역할을 확인하고 첫 연구 전에 `aitf change`로 연결을 설정하세요.

`aitf <mode> <request>` — `hyper` / `hyper_research` / `research` · `judge` · `task` · `change` · `init` · `model` · `frontier`

| 호스트 | 부르는 방법 |
|---|---|
| Claude Code | `/aitf <모드> <요청>`, 또는 위의 명령 |
| Codex CLI·IDE 확장 | `$aitf <모드> <요청>`, 또는 `/skills`에서 `aitf` 선택 |
| ChatGPT 데스크톱 앱의 Codex | `@`를 입력하고 `aitf` 선택 |
| Antigravity | `/aitf <모드> <요청>` |

스킬 이름을 말로 불러도 됩니다: `aitf 스킬로 judge: <대상>`, `aitf change`, `aitf change leader=claude:sonnet`. 표의 호출 가운데 실제로 실행한 것은 Claude Code 호출뿐입니다. Codex와 Antigravity 호출은 각 문서([Codex](https://developers.openai.com/codex/skills), [Antigravity](https://antigravity.google/docs/skills)) 기준이고, 시험에서는 두 호스트 모두 스킬 이름을 말로 불렀습니다.

## 프로젝트 설정

프로젝트 루트에서 실행하세요. SH에는 실제 스크립트의 절대 경로를 넣습니다. 첫 명령은 목표를 한 번만 저장하고 인자 없이 실행하면 다시 읽습니다. 공유를 승인한 내용만 요청문에 넣으세요.

```bash
SH="/absolute/path/to/AiTF/skills/aitf/scripts/aitf.sh"
bash "$SH" init "Compare offline citation managers. Require PDF export."
bash "$SH" init
bash "$SH" model
bash "$SH" frontier status
AITF_FRONTIER=on bash "$SH" rules leader
```

`bash "$SH" model reviewer codex -`는 기존 계정으로 프로젝트 역할을 지정합니다. Frontier는 사용자 편익과 선례의 실패 조건을 살피고 반론을 보존하며 되돌릴 수 있는 소규모 검증을 제안합니다.

이번 요청만 적용 · `aitf judge frontier=on 이 계획을 검토해 줘`

## 자세한 설명

### 역할

| 역할 | 기본 AI | 하는 일 | 받는 규칙 |
|---|---|---|---|
| `leader` 리더 | Claude Opus (`claude opus`) | 계획, 독립 검토, 최종 판정 | core + plan + design |
| `coder` 코딩 | Codex (`codex gpt-6.2-astra high`) | 구현, 계산, 재현 | core + coding + design (실험에는 + experiment) |
| `researcher` 조사 | Gemini (`agy gemini-4-neon-high`) | 자료 조사 | core + research |
| `presenter` 발표 | Codex (`codex gpt-6.2-astra medium`) | 판정문으로 보고서 작성 | core + present |

역할의 기본 AI가 설치되어 있지 않으면 목록의 다음 AI가 맡습니다. Codex(ChatGPT)만 있으면 모든 역할이 Codex, Antigravity(Gemini)만 있으면 모든 역할이 Gemini가 되고, Codex나 Antigravity가 없으면 Claude가 대신합니다. AI가 하나뿐이면 교차 평가는 같은 AI끼리의 검토가 됩니다. 로컬 모델만 쓰려면 `aitf change`로 모든 역할을 `ollama` 모델로 바꿉니다. 로컬 모델은 웹 검색을 못 하므로 그 주장은 모델이 아는 것과 넘겨준 파일에만 근거합니다.

지금 쓰고 있는 AI가 **호스트**입니다. 호스트는 제공자와 모델이 모두 자기와 같은 역할만 직접 하고, 나머지는 `aitf.sh`로 부릅니다.
리더가 호스트가 아니면 호스트는 진행만 맡고 판정은 리더 호출로 받습니다.

예: Claude Code 세션이 Opus면 그 세션이 리더입니다. 다른 모델이면 리더는 `claude -p --model opus` 호출이 됩니다.
세션 자체를 리더로 쓰려면 `/model opus`로 바꾸거나, 모델을 가리지 않게 `leader = claude`로 설정하세요. 세션이 리더일 때만 그 세션의 커넥터(PubMed 등)를 리더가 쓸 수 있습니다.

#### 역할 바꾸기

- **이번 한 번**: 말로 하거나(`코딩은 claude sonnet으로`) 인자로 줍니다: `/aitf judge <대상> coder=claude:sonnet:high -agy`
- **계속**: `/aitf change coder=codex:gpt-6.2-astra:high`처럼 바로 바꾸거나, `/aitf change`으로 처음부터 다시 고르거나, 터미널에서 바꾸거나(`aitf.sh set coder codex gpt-6.2-astra high`), 파일에 바꿀 줄만 적습니다: `~/.config/aitf/roles.conf`(모든 프로젝트), `./.aitf/roles.conf`(이 프로젝트).

```text
# <역할> = <제공자> [모델] [effort]      "-"는 CLI 기본값
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # 새 역할도 됩니다
local      = ollama deepseek-r1:14b     # 로컬 모델
deepseek   = ollama deepseek-v4-pro:cloud  # 유료, ollama.com에서 실행 (ollama signin)
rules.skeptic = research                # 그 역할이 받을 규칙 주제
```

확인: `skills/aitf/scripts/aitf.sh roles`. 우선순위는 실행 폴더 > 프로젝트 > 사용자 > 기본값입니다. Codex 역할에 effort를 비워 두면 effort 없이 호출됩니다. AiTF는 내 Codex `config.toml`을 읽지 않으므로 그 파일의 effort는 쓰이지 않습니다. 원하는 effort를 적어 주세요.

`/aitf change`가 바꾸는 것은 **역할을 맡는 AI**입니다(판정하는 리더 포함). 지금 대화하고 있는 호스트 자체의 모델은 그 앱의 모델 선택 메뉴에서 바꿉니다.

### 진행 순서

| 단계 | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | 리더가 질문·범위·기준일을 고정하고 하위 질문으로 나눔 | 판정 기준 3\~5개를 정함 |
| 2 | 조사·계산·리더의 독립 검토를 동시에, 서로 보지 않고 | 각 AI가 서로 보지 않고 의견 |
| 3 | 답을 A, B, C로 익명화해 서로 평가 (`quick`이면 생략) | 익명화한 의견을 서로 평가하고 입장 유지·변경 |
| 4 | 리더 판정 `verdict.md`: 쟁점은 원문 확인으로 정리 | 리더 판정 `verdict.md`: 소수 의견 보존 |
| 5 | 발표자 보고서 `report.md`, 리더가 판정문과 대조 | |

결과는 실행한 폴더의 `.aitf/<날짜-시각>-<주제>/`에 남습니다. 보낸 질문(`*.sent.md`), 받은 답(`*.answer.md`), 누가 어느 라벨인지(`pack/labels.tsv`)를 모두 볼 수 있습니다. 한 실행 안에서는 라운드가 바뀌어도 같은 AI가 같은 라벨을 받습니다. 답에 프로젝트 폴더의 절대 경로가 있으면, 호출한 AI의 답 파일과 다른 AI에게 넘기는 파일에는 그 자리에 `./`가 들어갑니다.
이 기록에는 질문과 답이 그대로 들어 있어서, `aitf.sh`가 `.aitf/.gitignore`를 만들어 git에 올라가지 않게 합니다(이미 있으면 그대로 둡니다). 프로젝트 설정인 `.aitf/roles.conf`와 `.aitf/rules/*.md`는 커밋할 수 있습니다.

이 설계의 근거가 된 연구는 [REFERENCE](REFERENCE.ko.md)에 있습니다.

### 그림

그림은 기본으로 꺼져 있습니다. 요청에 `fig`라는 낱말을 넣으면 그 실행에서만 켜집니다. 예: `/aitf judge fig <대상>`.

- **결과물 안의 그림**: 실행의 마지막 문서(판정 모드의 판정문, 조사 모드의 보고서, 작업 모드의 요약)에 그림이 2개까지, 그림마다 한 줄 설명과 함께 들어갑니다. 그림은 본문에 적힌 것만 보여 줍니다. 이것은 문서를 쓰는 AI에게 주는 지시이므로, 모델이 그림을 빼거나 그려지지 않는 그림을 쓸 수 있습니다. 이 컴퓨터에서 두 가지 중 어느 그림이 되는지는 `aitf.sh detect`의 마지막 줄에 나옵니다:
  - **저널 그림**: Python 3에 matplotlib이 있을 때입니다(`python3 -m pip install matplotlib`, 다른 Python은 `AITF_PYTHON`으로 지정). AI는 좌표, 크기, 스타일 없이 짧은 `aitf-fig` 블록(아래 예)을 쓰고, `aitf.sh render <문서>`가 이 컴퓨터에서 문서 옆 `figures/`에 그립니다: 글자가 글자로 남는 벡터 PDF와 SVG, 300 dpi PNG.
    - 크기는 [Nature의 그림 지침](https://www.nature.com/nature/for-authors/final-submission)을 따릅니다: 한 단 89 mm 또는 페이지 너비 183 mm, Arial 또는 Helvetica, 글자 5\~7 pt(수식의 아래첨자와 위첨자는 더 작음), 패널 문자 8 pt 굵게.
    - 글자는 줄어들지 않으므로, 너비에 들어가지 않는 그림은 실패하고 필요한 너비를 알려 줍니다.
    - `render`는 본문에 없는 숫자, 부품을 가로지르는 화살표, 어느 글꼴에도 없는 글자도 알려 주고, 작성자가 블록을 한 번 고칩니다.
    - 카드와 상자에는 Material Symbols와 Health Icons의 아이콘 300개 중 하나를 평범한 영어 명사로 골라 넣을 수 있고(`icon=microphone`), [fig/icons.json](skills/aitf/fig/icons.json)의 벡터 경로로 그립니다. 없는 이름은 `render`가 알려 주고, 비슷한 이름이 있으면 함께 보여 줍니다.
    - 이모지는 그릴 수 없으므로, 판정 표시는 초록, 빨강, 주황 부품 위에 낱말로 씁니다.
  - **Mermaid 그림**: 그 밖의 경우입니다. 그림 안의 판정 표시는 낱말로 적습니다.
- **실행 과정 그림**: 실행 폴더의 `process.md`입니다. `aitf.sh fig <실행 폴더>`가 기록만으로 그리며 AI를 호출하지 않습니다. 호출 하나가 상자 하나입니다: 역할, AI, `ok`(초록) 또는 `FAILED`(빨강), 보낸 바이트와 받은 바이트, 걸린 초. 점선 화살표는 같은 라운드에서 같은 역할을 다시 부른 호출을 잇습니다(예: 실패한 호출과 그 역할을 넘겨받은 호출). 회색 상자는 호스트가 라운드 폴더에 직접 쓴 답입니다. 호스트가 라운드 폴더 밖에서 한 일은 그리지 않습니다.

호출은 `fig`를 주든 안 주든 라운드 폴더의 `calls.tsv`에 한 줄씩 기록되므로, 끝난 실행도 `aitf.sh fig <실행 폴더>`로 그릴 수 있습니다. 0.2.3 이하로 한 실행에는 이 기록이 없어서 상자에 `call not recorded`라고 나옵니다. 아래는 첫 라운드에서 Codex가 실패해 coder 역할을 Claude Sonnet이 넘겨받은 실행에서 이 명령이 내는 출력입니다(숫자는 예시).

```mermaid
flowchart LR
  subgraph g1["r1-opinion"]
    c1_1["researcher<br/>agy gemini-4-neon-high<br/>ok<br/>sent 14801 B<br/>answer 14258 B<br/>211 s"]:::ok
    c1_2["coder<br/>codex gpt-6.2-astra high<br/>FAILED, exit 1<br/>sent 20246 B<br/>answer 0 B<br/>12 s"]:::failed
    c1_3["coder<br/>claude sonnet<br/>ok<br/>sent 20246 B<br/>answer 9456 B<br/>127 s"]:::ok
    c1_4["leader<br/>this session<br/>answer 10793 B"]:::host
  end
  subgraph g2["r2-exchange"]
    c2_1["coder<br/>claude sonnet<br/>ok<br/>sent 41020 B<br/>answer 10287 B<br/>240 s"]:::ok
    c2_2["researcher<br/>agy gemini-4-neon-high<br/>ok<br/>sent 36218 B<br/>answer 11597 B<br/>201 s"]:::ok
    c2_3["leader<br/>this session<br/>answer 11001 B"]:::host
  end
  g1 --> g2
  c1_2 -. again .-> c1_3
  classDef ok fill:#d4edda,stroke:#1e7e34,color:#000
  classDef failed fill:#f8d7da,stroke:#b02a37,color:#000
  classDef host fill:#e2e3e5,stroke:#6c757d,color:#000
```

GitHub는 Mermaid 블록을 그림으로 그립니다([GitHub 문서](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)). Mermaid를 지원하지 않는 뷰어에서는 글자로 보입니다.

AI가 쓰는 `aitf-fig` 블록의 예입니다(지어낸 예): 범례가 있는 패널 하나, 격자에 놓인 부품 셋, 화살표 둘. 전체 형식(나란한 패널, 작은 차트가 든 카드, 수식)은 `aitf.sh figbrief`가 출력하는 지시인 [fig/brief.md](skills/aitf/fig/brief.md)에 있습니다.

```aitf-fig
width 120
panel A "Pipeline"
legend blue "learned" | grey "fixed"
grid
  src  enc  out
end
src: box grey "raw input"
enc: card blue "Encoder" "2 layers; 64 units" badge=E1
out: circle navy "$\Sigma$"
src -> enc : grey
enc -> out : blue "z"
```

학술지는 그림 제작을 도운 도구를 밝히라고 할 수 있습니다. 예를 들어 Elsevier는 흐름도나 모식도 같은 설명용 그림에 AI의 도움을 받는 것을, 그림 설명과 AI 사용 선언에 도구를 밝히면 허용하고, 연구 결과 이미지를 AI로 만들거나 고치는 것은 허용하지 않습니다([Elsevier](https://www.elsevier.com/about/policies-and-standards/generative-ai-policies-for-journals)).

### 기본 규칙

`aitf.sh`가 모든 호출 앞에 규칙을 붙입니다. `core`는 항상, 나머지는 역할에 따라 붙습니다.

| 파일 (`skills/aitf/rules/`) | 내용 |
|---|---|
| `core.md` | A 응답 원칙, B-0 추론·엔지니어링 4원칙, B 워크플로우, E 평가·판정(판정 표시 포함), S 안전 |
| `plan.md` | 목표·비목표·완료 조건, 사전 부검, 되돌릴 수 있는 결정, 규모 맞추기 |
| `design.md` | 짧은 설계 문서, 대안 비교, ADR, 경계 먼저, 실패 설계, UI·연구 설계 |
| `coding.md` | 읽고 쓰기, 검사 먼저, 작은 변경, 패키지 실재 확인, 테스트 조작 금지, 가설-검증 디버깅 |
| `experiment.md` | 실행 조건 고정, 누출 검사 먼저, 공정 비교와 제거 실험, 유리한 seed 고르기 금지, 결과 전 허용 오차 고정, 처음 갈라지는 지점 찾기, 재현 판정 |
| `app-chatgpt.md`, `app-gemini.md`, `app-claude.md` | `web` 역할에 붙이는 앱 전용 문장(선택). 주제를 직접 추가하기 전에는 보내지 않아 모든 앱이 같은 질문을 받습니다 |
| `research.md` | 질문 고정, 1차 출처, 교차 확인, 반대 증거, 통계 보고, 검색 기록 |
| `present.md` | 판정문 밖 내용 금지, 결론 먼저, 태그·출처 유지 |

바꾸려면 같은 이름의 파일을 `~/.config/aitf/rules/`(사용자) 또는 `./.aitf/rules/`(프로젝트)에 둡니다. 역할별 주제는 `roles.conf`의 `rules.<역할>` 줄로 정합니다.

보완한 규칙의 출처는 [REFERENCE](REFERENCE.ko.md)에 있습니다.

규칙은 프롬프트로 전달되는 지시라서 모델이 어길 수 있습니다. 예외 없이 지켜야 하는 것은 각 도구의 권한 설정이나 훅으로 막으세요 ([Claude Code 문서](https://code.claude.com/docs/en/best-practices)의 구분을 따랐습니다).

#### 답에 쓰는 표시

주장에 대한 판정은 동의 / 부정 / 보류이고, 답의 언어로 쓰며, 신뢰 구간과 그 근거를 붙입니다(core A.13: 높음 80–95%, 중간 50–80%, 낮음 50% 미만). 근거 태그는 영어 그대로 쓰고, 영어가 아닌 답에는 그 언어로 된 한 줄 범례가 붙습니다. 판정문, 보고서, 호스트의 답에서는 AI마다 이름 옆에 색 표시를 붙이고(claude 🟠, codex 🟢, agy 🔵, ollama ⚪, gdr 🟣. web 역할이나 같은 provider의 두 번째 모델은 🟡 🔴 🟤 ⚫ 🟦 🟩 🟧 중 남은 것), AI 평가(입장, 점수)는 따로 제목을 둡니다. 색 표시는 프롬프트와 pack에는 넣지 않으므로 익명 평가가 유지됩니다. `core.md`는 칭찬, 아부, 답 안의 근거가 받쳐 주지 않는 강조어도 쓰지 않게 합니다(A.10).

| 표시 | 한국어 | 日本語 | 简体中文 | 뜻 |
|---|---|---|---|---|
| agree | 동의 | 同意 | 同意 | 근거가 주장을 뒷받침함 |
| disagree | 부정 | 否定 | 否定 | 근거가 주장과 어긋남 |
| hold | 보류 | 保留 | 待定 | 판정하지 않음. 이유를 붙임: `no evidence`(근거 없음), `cannot check`(확인 불가), `disputed`(다툼 있음) |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | 직접 확인함: 코드를 실행했거나 원전·데이터를 읽음 |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | 논리로 도출함 |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | 검증하지 않은 가설, 검증 방법과 함께. 이것만으로는 동의·부정을 붙일 수 없음 |
| `fixed:` | 수정함 | 修正済み | 已修正 | 판정이 아님: 작성자가 자기 초안을 고친 것 |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | 판정이 아님: 사용자가 결정할 것, 답 맨 위에 둠 |

동의와 부정에는 `[MEASURED]`나 `[INFERRED]`가 함께 붙습니다. 판정문에서 주장은 동의, 부정, 보류 순으로 늘어놓습니다. 표의 일본어·중국어 낱말은 원어민 검토를 거치지 않았습니다. `~/.config/aitf/rules/`나 `./.aitf/rules/`에 둔 규칙 파일은 기본 파일을 대신하므로, 예전에 둔 파일에는 이전 표시와 낱말(`APPROVE`, `[+ AFFIRM]`, `확인 필요:`, `[측정됨]`)이 그대로 있습니다.

#### 스크립트가 강제하는 것과 지시일 뿐인 것

- **`aitf.sh`와 각 CLI의 권한 설정이 강제하는 것**: 호출당 시간 제한(`AITF_TIMEOUT`), 웹 끄기(`AITF_SEARCH=0`), 피어는 파일을 쓰지 못하고 프로젝트 폴더만 읽음(설정과 제공자 절의 표), `claude`·`codex` 피어에 MCP 도구 없음, 키 모양 문자열이 든 프롬프트는 보내지 않음, 파일 수정은 `AITF_WRITE`를 줄 때만.
- **지시일 뿐이라 모델이 어길 수 있는 것**: 짧은 답(core A.0, A.2, A.11), 프롬프트의 OUTPUT 줄에 적는 최대 길이, 라운드 수 제한(판정 모드의 추가 라운드 1회, 작업 모드의 수정 라운드 2회), `quick`, 표시와 그 색, 칭찬 금지(A.10), `fig`로 요청하는 결과물 안의 그림.
- `AITF_MAX_BYTES`는 `run` 또는 `ask` 한 번에 보낼 입력의 합계를 전송 전에 제한합니다. 답변을 자르거나 청구 토큰을 계산하지 않으며 출력·도구 비용·재시도는 제한하지 않습니다.

### 설치와 첫 설정

Git으로 복제했다면 `./AiTF/install.sh --update`가 `git pull --ff-only` 후 재설치합니다. ZIP은 다시 내려받으세요. Codex 플러그인은 플러그인 관리자에서 별도로 갱신합니다. GitHub 변경만으로 설치본이 바뀌지는 않습니다.

기존 연구 단축 명령은 유지합니다. 설치 프로그램은 폐기된 AiTF 명령을 정리할 수 있으며 Codex 중복 설치를 경고합니다.

| 어디서 쓰나 | 스킬로 (`install.sh`가 하는 일) | 플러그인으로 |
|---|---|---|
| Claude Code (터미널, 데스크톱 앱의 Code 탭) | `~/.claude/skills/aitf`, `~/.claude/commands/`에 복사. `/hyper_research`처럼 짧게 실행 | 터미널에서 `claude plugin install aitf --marketplace arer90/AiTF`. 명령 이름은 `/aitf:hyper_research` 형태 |
| Codex CLI | `~/.codex/skills/aitf`에 복사 | `codex plugin marketplace add arer90/AiTF` 다음 `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | 플러그인으로만 설치됩니다 | `agy plugin install <받은 폴더>` |

- 한 호스트에는 스킬과 플러그인 중 하나만 설치하세요. 둘 다 있으면 같은 스킬이 두 번 보입니다. `install.sh`는 Codex에 aitf 플러그인이 있으면 스킬을 복사하지 않습니다. 전에 복사해 둔 것은 직접 지울 때까지 남습니다.
- ChatGPT 데스크톱 앱의 Codex는 같은 `~/.codex`를 쓰므로 동작할 것으로 보이지만 시험하지 않았습니다.
- ChatGPT, Claude, Gemini의 **채팅 앱(웹, 모바일)** 에서는 쓸 수 없습니다. 이 스킬은 내 컴퓨터의 CLI와 그 로그인을 쓰는데, 채팅 앱은 내 컴퓨터에서 명령을 실행하지 못합니다.
- 호스트가 샌드박스 안에서 명령을 실행한다면 `aitf.sh run`은 샌드박스 밖에서 실행하도록 승인해야 합니다. 피어가 네트워크와 각자의 로그인 정보를 써야 하기 때문입니다.

#### 첫 설정

처음 `/hyper_research`나 `/aitf judge`를 쓰면 설정부터 진행합니다. 따로 하려면 `/aitf change`(Codex, Antigravity에서는 `aitf change`).

1. **연결**: CLI 설치와 로그인 상태를 표로 보여 줍니다(`aitf.sh detect`). 로그인이 안 된 곳은 표에 나온 명령(`claude auth login`, `codex login`, `agy login`)을 직접 실행합니다. AI가 비밀번호나 인증 코드를 대신 넣지 않습니다.
2. **역할과 모델**: 리더, 코딩, 조사, 발표를 어느 AI의 어떤 모델과 effort로 할지 하나씩 묻고 저장합니다(`aitf.sh set`). 역할을 더 만들 수도 있습니다.
3. **연결 시험**: 설정마다 짧은 호출을 한 번씩 보내 응답을 확인합니다(`aitf.sh ping`). 실패하면 이유를 보여 줍니다.

세 호스트가 사용자 기본값을 공유하며 프로젝트 설정이 우선합니다.

| `aitf` | 저장 경로 |
|---|---|
| `change` · `aitf.sh set` | `~/.config/aitf/roles.conf` |
| `model` | `.aitf/roles.conf` |
| `init` | `.aitf/goal.md` |
| `frontier` | `.aitf/frontier` |

### 스크립트

```text
aitf.sh detect                        CLI 설치와 로그인 상태
aitf.sh roles [폴더]                   역할 배정표
aitf.sh init ["goal"]
aitf.sh model [role provider [model] [effort]]
aitf.sh frontier on|off|status
aitf.sh preview <dir> [role ...]
aitf.sh reuse <dir> <role>
aitf.sh cite <file> <identifier> <passage>
aitf.sh unset <role>|rules.<role>
aitf.sh set <역할> <제공자> [모델] [effort]   내 설정에서 역할 바꾸기 (모든 프로젝트)
aitf.sh set rules.<역할> <주제> ...     그 역할이 받을 규칙 주제 바꾸기
aitf.sh ping [역할 ...]                연결 시험: 설정마다 짧은 호출 한 번
aitf.sh ping --quiz [역할 ...]         정답이 정해진 문제 10개를 설정마다 보내 코드로 채점
aitf.sh rules <역할> [폴더]             그 역할이 받는 규칙
aitf.sh ask <역할> <질문 파일> <답 파일>  한 번 호출
aitf.sh run <폴더> [role ...]                     폴더의 <역할>.prompt.md를 동시에 호출
aitf.sh pack <폴더> [제목]              답을 A, B, C로 익명화해 묶음
aitf.sh fig <실행 폴더>                 실행 과정을 기록에서 Mermaid 그림으로 그림
aitf.sh figbrief                      실행의 마지막 문서에 넣을 그림 지시: 저널 그림 또는 Mermaid
aitf.sh render <문서>             문서의 aitf-fig 블록을 PDF, SVG, PNG로 그림
```

웹 역할은 보고서를 저장할 때까지 `WAITING`으로 표시됩니다. `run`은 역할마다 한 줄을 냅니다: `ok`, `WAITING`, `FAILED` 또는 `LIMIT`, 제공자·모델·effort, 보낸 바이트와 받은 바이트. 실패하면 로그 경로와, CLI 로그에서 error, limit, denied, timed out이 든 마지막 줄(없으면 마지막 줄)을 보여 줍니다. `LIMIT`은 CLI가 사용 한도나 요청 한도(rate limit)에 걸렸다고 알린 경우이며, CLI가 재설정 시각을 적었으면 그 줄에 시각이 보입니다. 로그의 프롬프트 줄은 세지 않습니다(codex는 프롬프트를 로그에 적음). `LIMIT`이 나오면 호스트가 묻습니다: 받은 답만으로 진행할지, 같은 프롬프트와 시간 제한으로 그 역할을 다른 AI에게 맡길지, 재설정을 기다렸다가 `pack` 전에 그 역할을 다시 부를지.

`ping --quiz`는 설정 하나의 최저선 시험입니다. 정답이 정해진 문제 10개를 규칙 없이, 검색을 끄고, 호출마다 따로 둔 빈 폴더에서 한 번의 호출로 보냅니다. 답의 줄마다 통째로 코드가 채점하고(맞음, 틀림, 빠짐, 형식 오류: 맞는 값에 따옴표·굵은 글씨·다른 대소문자·문제 순서와 다른 자리), 개수를 시스템·CLI 버전·설정·제한 시간과 함께 보여 줍니다. 10개가 모두 맞고 다른 줄이 없을 때만 `ok`입니다. 개수는 그 컴퓨터와 그 설정에서만 맞고, 순위를 매기지 않습니다. 다른 명령은 퀴즈 파일을 읽지 않고, 유료 설정은 건너뜁니다.

새 모델이나 CLI 새 버전이 나오면 쓰기 전에 확인합니다. 최저선은 `aitf.sh ping --quiz <역할>`, 옛 모델에 맞춰 쓴 규칙 문구는 Claude Code의 `/doctor prompt-audit ~/.claude/skills/aitf`, 규칙을 바꾸면 바꾼 규칙마다 판정 모드 실행 한 번입니다. 퀴즈는 규칙을 시험하지 않기 때문입니다.

### 설정과 제공자

| 환경 변수 | 뜻 |
|---|---|
| `AITF_TIMEOUT` | 호출당 제한 시간(초). 기본 1200 |
| `AITF_FRONTIER` | `on` / `off` · 한 명령에서만 `.aitf/frontier`보다 우선 |
| `AITF_MAX_BYTES` | 양의 정수 바이트 상한. 같은 역할로 `preview`를 먼저 실행하세요. |
| `AITF_REVIEW` | `all` / `ring` · 기본 전체 검토. ring은 답변당 검토자 한 명을 배정합니다. |
| `AITF_SEARCH=0` | 웹 끄기: Codex의 웹 검색과 Claude 피어의 웹 도구. Antigravity의 웹 검색은 그대로 켜져 있음. 기본은 켜짐 |
| `AITF_WRITE="coder"` | 그 역할이 프로젝트 폴더의 파일을 직접 고치게 함. Codex만 지원, 기본은 읽기 전용 |
| `AITF_READ=all` | Codex 피어가 프로젝트 폴더 밖의 파일도 읽고 시스템 폴더 밖에 설치된 도구도 실행하게 함(Codex의 예전 읽기 전용 샌드박스). 기본은 프로젝트 폴더와 시스템 폴더까지만 |
| `AITF_SECRETS=allow` | 키 모양 문자열이 든 질문도 보냄. 기본은 그런 질문을 보내지 않고 그 역할을 실패로 처리 |

| 제공자 | 접근 | 호출 |
|---|---|---|
| `claude` | 로그인 | `claude -p`, 읽기·웹 도구만. 실패한 요청은 3번 재시도(`CLAUDE_CODE_MAX_RETRIES`, Claude Code 기본값 10) |
| `codex` | 로그인 (ChatGPT) | `codex exec`, 읽기 전용 권한 프로필, 내 `config.toml`·플러그인·앱 없이 |
| `agy` | 로그인 (Google) | `agy --print --sandbox`, 파일 쓰기와 명령 실행 거부 |
| `ollama` | 로컬. `cloud` 태그가 붙은 모델은 ollama.com에서 실행되며 유료 | `ollama run <모델>`. 줄바꿈 제어 코드 없이, Ollama 0.9.0 이상에서는 생각(thinking) 글도 없이 |
| `gdr` | 유료 API | Gemini Deep Research (`gemini-api`) |
| `web` | 내 구독, 브라우저에서 | ChatGPT·Gemini·Claude 웹사이트의 심층 리서치를 사용자가 직접 실행: `web_gemini = web gemini <모델>`. AiTF가 할 일과 붙여넣을 프롬프트(researcher와 같은 내용)를 보여 주고, 보고서를 저장하면 그 역할이 끝납니다 |

ChatGPT Work에서 AiTF에 세 사이트에 전달할 같은 조사 질문을 준비해 달라고 요청하세요. 해당 라운드의 `roles.conf`에 원하는 역할을 추가합니다. 유료 API인 `gdr`는 승인 후 별도로 추가하세요.

```ini
web_chatgpt = web chatgpt -
web_gemini = web gemini -
web_claude = web claude -
```

ChatGPT의 Chat에서 + → 심층 리서치를 선택합니다. 안 보이면 Instant로 바꾼 뒤 +를 다시 열고, 도구 검색이 있으면 “심층 리서치”를 찾아 선택 표시를 확인하세요. Gemini는 Deep Research를 선택하고 계획 검토 후 조사를 시작합니다. Claude는 웹 검색을 켜고 Research를 선택합니다. 각 `<role>.sent.md`를 붙여 넣고 완성된 보고서를 `<role>.answer.md`로 저장하세요. 도구가 없으면 `WAITING`을 유지합니다. API나 일반 검색 결과로 대체하지 마세요.

[ChatGPT](https://help.openai.com/en/articles/10500283) · [Gemini](https://support.google.com/gemini/answer/15719111) · [Claude](https://support.claude.com/en/articles/11088861)

`aitf.sh`가 부른 피어가 내 컴퓨터에서 할 수 있는 일:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| 파일 읽기 | 프로젝트 폴더 안만 | 프로젝트 폴더와 도구에 필요한 시스템 폴더만. 쓰기 모드(`AITF_WRITE`)나 `AITF_READ=all`에서는 그 밖도 읽음(홈 폴더 등) | 프로젝트 폴더 안만. 그 밖을 읽으려 하면 그 호출은 답 없이 끝남 |
| 파일 쓰기 | 못 함 | 못 함. 쓰기 모드(`AITF_WRITE`)에서는 프로젝트 폴더와 임시 폴더 | 못 함 |
| 명령 실행 | 못 함 | 실행함. Codex의 샌드박스 안에서: 파일 쓰기와 네트워크 불가. 시스템 폴더의 도구와 Codex에 딸린 도구만 실행됨. 그 밖의 도구(Homebrew 등)는 쓰기 모드나 `AITF_READ=all`에서만 실행됨 | 못 함 |
| 웹 | 검색과 페이지 열기 | 검색 | 검색만, 페이지는 열지 못함 |
| 내 MCP 서버 | 불러오지 않음 | 불러오지 않음 | 확인하지 못함 |

이 제한은 각 CLI의 권한 기능으로 걸었고, [REFERENCE](REFERENCE.ko.md)에 적은 버전에서 확인했습니다. 내 CLI 설정이 더 넓게 허용하면(예: Claude Code 설정의 읽기 허용 규칙) 피어도 그만큼 더 할 수 있습니다. Codex 피어는 `~/.codex/config.toml`을 읽지 않으므로, 모델을 적지 않은 `codex` 역할은 Codex의 기본 모델을 씁니다. Codex 피어의 읽기 제한은 Codex의 [권한 프로필](https://learn.chatgpt.com/docs/permissions)(Codex가 베타로 표시한 기능)을 쓰며, 이때 피어 안의 git은 내 전역 git 설정 없이 동작합니다. 내 시스템에서 Codex 피어가 시작되지 않거나 명령을 실행하지 못하면 `AITF_READ=all`로 설정하세요.

프로젝트 설정:
- `claude` 피어는 사용자 설정만 읽으므로(`--setting-sources user`) 프로젝트의 `.claude` 설정(훅, `env`), `CLAUDE.md`와 `.claude/rules`, 스킬·명령·서브에이전트가 이 피어에 닿지 않습니다.
- `codex` 피어는 Codex에서 신뢰한 프로젝트에서도 그 프로젝트의 `.codex` 설정을 불러오지 않고 MCP 서버도 띄우지 않습니다.
- Antigravity는 그 폴더를 Antigravity에서 신뢰하면 작업 공간의 훅(`.agents/hooks.json`)을 불러옵니다. `agy` 피어가 그 훅을 실행하는지는 확인하지 못했습니다.

피어에게 필요한 프로젝트 지침은 `@include`로 프롬프트에 넣으세요.

## 한계와 주의

- ChatGPT·Gemini·Claude 웹사이트의 심층 리서치는 CLI로 부를 수 없습니다. `web` 역할로 직접 실행하거나, 이미 받은 보고서를 `+file <경로>`로 넘기거나, 유료 API(`gdr`)를 씁니다. AiTF는 그 웹사이트를 브라우저로 조작하지 않습니다.
- 채팅 웹 화면을 브라우저 자동화로 조작해 결과를 가져오는 방식은 쓰지 않습니다. 공식 CLI만 호출합니다.
- 피어가 읽은 내용과 질문은 그 피어의 서비스로 전송되고, 질문과 답은 `.aitf/`에 그대로 저장됩니다. `aitf.sh`는 키 모양 문자열(API 키, 개인 키)이 든 질문을 보내지 않지만, 그 밖의 비밀이나 개인정보는 알아보지 못합니다. 민감한 자료가 있는 폴더에서는 쓰지 말고, 질문에 개인정보나 비밀 값을 넣지 마세요. 피어마다 닿는 범위는 설정과 제공자 항목의 표에 있습니다.
- Antigravity 피어는 웹 검색은 하지만 웹 페이지를 열지 못합니다. 페이지를 여는 데 셸 명령을 썼는데, 명령 실행을 막았기 때문입니다. 원문을 읽어야 하는 일은 Claude 역할에 맡기세요.
- 로그인 호출은 각 서비스의 약관과 사용량 한도 안에서 쓰세요. 호출할 때마다 각 구독의 사용량이 줄어듭니다.
- 호출마다 규칙 약 8,600\~9,900바이트가 앞에 붙습니다(기본 역할 기준). Claude Haiku로 판마다 한 번씩 호출해 재 보니, 리더가 받는 규칙의 입력 토큰은 한국어판보다 영어판이 1,177개 적고, 표시와 A.10을 더한 뒤에도 759개 적습니다. 다른 회사의 토크나이저로는 재지 않았습니다. Codex는 [REFERENCE](REFERENCE.ko.md)에 적은 실제 CLI 확인에서 호출 한 번에 4,292\~33,666토큰을 썼고(한국어 규칙일 때, 웹 검색을 끄면 줄어듦), 언어 확인에서는 호출당 2,633\~18,095토큰으로 기록했습니다(웹 검색 끔, effort low).
- 여러 AI를 쓰면 토큰이 많이 듭니다. Anthropic은 자사 다중 에이전트 시스템이 채팅의 약 15배 토큰을 쓴다고 밝혔습니다. 단순한 질문에는 쓰지 마세요.
- `gdr` 비용은 Google 문서 추정으로 작업당 약 $1-3입니다 (https://ai.google.dev/gemini-api/docs/deep-research).
- `cloud` 태그가 붙은 `ollama` 모델(예: `deepseek-v4-pro:cloud`)은 내 컴퓨터에서 실행되지 않습니다. 프롬프트가 ollama.com으로 가고, 사용량은 ollama.com 계정에 청구됩니다. `roles`는 이 모델을 `paid:`에 표시하고, `ping`은 호출하지 않으며, 호스트는 이 모델을 쓰는 실행 전에 묻습니다.
- 규칙 파일은 영어입니다(0.2.3까지는 한국어). 규칙은 요청한 사람의 언어로 답하고 표시는 영어로 두라고 지시합니다. 네 언어로 한 번씩 호출해 본 확인은 [REFERENCE](REFERENCE.ko.md)에 있습니다. 다른 언어의 규칙을 쓰려면 같은 이름의 파일을 `~/.config/aitf/rules/`에 두세요.
- 로그인 확인은 각 CLI의 상태 명령(`claude auth status`, `codex login status`, `agy models`)의 성공 여부로 합니다. 실제 연결은 `ping`으로 확인하세요.
- macOS에서 만들고 실제 AI 호출을 시험했습니다. Linux와 Windows(Git Bash)는 자동 시험(가짜 CLI)으로만 확인합니다. Git Bash에서는 AI가 Windows 형태(`C:\...`)로 적은 프로젝트 경로는 `./`로 바뀌지 않습니다.
- Health Icons는 Material Symbols보다 선이 가늘어서, 둘을 함께 쓴 그림에는 선 굵기가 두 가지로 보입니다.

## 부록

별도 페이지 [REFERENCE](REFERENCE.ko.md)에 있는 내용:

- [설계 근거](REFERENCE.ko.md#설계-근거)
- [보완한 규칙과 출처](REFERENCE.ko.md#보완한-규칙과-출처)
- [실제 CLI로 확인한 것](REFERENCE.ko.md#실제-cli로-확인한-것)

### 시험

```bash
bash tests/test.sh
```

오프라인 테스트는 모의 CLI로 실행합니다. 검증한 커밋과 통과·제외 항목은 아래 참고 문서에 기록했습니다.

실제 AI 호출은 macOS에서 시험했습니다. 무엇을 어떤 버전으로 실행해 어떤 결과가 나왔는지, 무엇을 확인하지 않았는지는 [REFERENCE](REFERENCE.ko.md)에 있습니다.

## 라이선스

MIT. [LICENSE](LICENSE)를 보세요. [skills/aitf/fig/icons.json](skills/aitf/fig/icons.json)의 아이콘은 각자의 라이선스를 따릅니다: Google의 Material Symbols는 Apache License 2.0([LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt)), Resolve to Save Lives의 Health Icons는 CC0 1.0([LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt)). AiTF가 경로 데이터로 바꿨습니다.
