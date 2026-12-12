# AiTF

[English](README.md) | **한국어** | [日本語](README.ja.md) | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF(AI Task Force)는 여러 AI에 역할을 나눠 동시에 일을 시키고, 서로의 답을 이름 없이 평가하게 한 뒤, 리더가 판정하는 스킬이자 플러그인입니다. Claude Code, Codex(ChatGPT), Antigravity(Gemini) 어느 쪽에서 시작해도 됩니다.
핵심 경로는 각 회사 공식 CLI의 **로그인(구독)** 호출입니다. 로컬 모델과 유료 API는 선택 사항입니다.

| 명령 (Claude Code) | 하는 일 |
|---|---|
| `/deep_research <주제>` | 심층 조사: 조사 → 교차 평가 → 리더 판정 → 발표자 보고서. `/심층`, `/심층분석`도 같습니다 |
| `/deep_judge <대상>` | 가진 AI들과 토의·판정: 각자 의견 → 서로 평가·반박 → 리더 판정. 대상은 질문, 주장, 계획, 설계, 코드, 문서 |
| `/aitf task <작업>` | 역할을 나눠 만들기: 계획 → 구현·조사 → 검토 → 요약 |
| `/deep_setup` | 첫 설정: 연결된 AI 확인 → 역할별 AI·모델·effort 선택 → 연결 시험. 처음 쓸 때는 자동으로 먼저 진행합니다 |
| `/model_change [역할=제공자:모델:effort ...]` | 역할별 AI·모델·effort만 바꾸기. 인자 없이 쓰면 표를 보여 주고 묻습니다 |

호출 형식은 어느 호스트에서나 같습니다: `aitf <모드> <요청>`. `<모드>`는 `research`, `judge`, `task`, `setup` 중 하나입니다. 스킬을 부르는 방법만 다릅니다.

| 호스트 | 부르는 방법 | 확인 |
|---|---|---|
| Claude Code | `/aitf <모드> <요청>`, 또는 위의 명령 | 실행함(`/aitf` 뒤에 요청을 말로 적은 경우와 위의 명령) |
| Codex CLI·IDE 확장 | `$aitf <모드> <요청>`, 또는 `/skills`에서 `aitf` 선택 | [Codex 문서](https://developers.openai.com/codex/skills) 기준, 실행하지 않음 |
| ChatGPT 데스크톱 앱의 Codex | `@`를 입력하고 `aitf` 선택 | 같은 문서 기준, 실행하지 않음 |
| Antigravity | `/aitf <모드> <요청>` | [Antigravity 문서](https://antigravity.google/docs/skills) 기준, 실행하지 않음 |

아래 시험에서 Codex와 Antigravity는 스킬 이름을 말로 불렀고, 이 방법도 됩니다: `aitf 스킬로 deep_judge: <대상>`, `aitf setup`, `aitf model_change leader=claude:sonnet`.

## 역할

| 역할 | 기본 AI | 하는 일 | 받는 규칙 |
|---|---|---|---|
| `leader` 리더 | Claude Opus (`claude opus`) | 계획, 독립 검토, 최종 판정 | core + plan + design |
| `coder` 코딩 | Codex (`codex gpt-6.2-astra high`) | 구현, 계산, 재현 | core + coding + design |
| `researcher` 조사 | Gemini (`agy gemini-4-neon-high`) | 자료 조사 | core + research |
| `presenter` 발표 | Codex (`codex gpt-6.2-astra medium`) | 판정문으로 보고서 작성 | core + present |

지금 쓰고 있는 AI가 **호스트**입니다. 호스트는 제공자와 모델이 모두 자기와 같은 역할만 직접 하고, 나머지는 `aitf.sh`로 부릅니다.
리더가 호스트가 아니면 호스트는 진행만 맡고 판정은 리더 호출로 받습니다.

예: Claude Code 세션이 Opus면 그 세션이 리더입니다. 다른 모델이면 리더는 `claude -p --model opus` 호출이 됩니다.
세션 자체를 리더로 쓰려면 `/model opus`로 바꾸거나, 모델을 가리지 않게 `leader = claude`로 설정하세요. 세션이 리더일 때만 그 세션의 커넥터(PubMed 등)를 리더가 쓸 수 있습니다.

### 역할 바꾸기

- **이번 한 번**: 말로 하거나(`코딩은 claude sonnet으로`) 인자로 줍니다: `/deep_judge <대상> coder=claude:sonnet:high -agy`
- **계속**: `/model_change coder=codex:gpt-6.2-astra:high`처럼 바로 바꾸거나, `/deep_setup`으로 처음부터 다시 고르거나, 터미널에서 바꾸거나(`aitf.sh set coder codex gpt-6.2-astra high`), 파일에 바꿀 줄만 적습니다: `~/.config/aitf/roles.conf`(모든 프로젝트), `./.aitf/roles.conf`(이 프로젝트).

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

`/model_change`가 바꾸는 것은 **역할을 맡는 AI**입니다(판정하는 리더 포함). 지금 대화하고 있는 호스트 자체의 모델은 그 앱의 모델 선택 메뉴에서 바꿉니다.

## 진행 순서

| 단계 | `/deep_research` | `/deep_judge` |
|---|---|---|
| 1 | 리더가 질문·범위·기준일을 고정하고 하위 질문으로 나눔 | 판정 기준 3\~5개를 정함 |
| 2 | 조사·계산·리더의 독립 검토를 동시에, 서로 보지 않고 | 각 AI가 서로 보지 않고 의견 |
| 3 | 답을 A, B, C로 익명화해 서로 평가 (`quick`이면 생략) | 익명화한 의견을 서로 평가하고 입장 유지·변경 |
| 4 | 리더 판정 `verdict.md`: 쟁점은 원문 확인으로 정리 | 리더 판정 `verdict.md`: 소수 의견 보존 |
| 5 | 발표자 보고서 `report.md`, 리더가 판정문과 대조 | |

결과는 실행한 폴더의 `.aitf/<날짜-시각>-<주제>/`에 남습니다. 보낸 질문(`*.sent.md`), 받은 답(`*.answer.md`), 누가 어느 라벨인지(`pack/labels.tsv`)를 모두 볼 수 있습니다. 한 실행 안에서는 라운드가 바뀌어도 같은 AI가 같은 라벨을 받습니다. 답에 프로젝트 폴더의 절대 경로가 있으면, 호출한 AI의 답 파일과 다른 AI에게 넘기는 파일에는 그 자리에 `./`가 들어갑니다.
이 기록에는 질문과 답이 그대로 들어 있어서, `aitf.sh`가 `.aitf/.gitignore`를 만들어 git에 올라가지 않게 합니다(이미 있으면 그대로 둡니다). 프로젝트 설정인 `.aitf/roles.conf`와 `.aitf/rules/*.md`는 커밋할 수 있습니다.

설계 근거:

| 설계 | 근거 |
|---|---|
| 첫 라운드는 서로 보지 않고 답함 | 여러 모델의 독립 답과 토론이 사실성을 높임 (Du 2023, arXiv:2305.14325) |
| 평가할 때 이름을 지움, 자기 답은 빼고 받음 | LLM 평가자는 순서·길이·자기 답에 치우침 (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076). Karpathy의 llm-council도 같은 이유로 익명화 |
| 다수결이 아니라 리더가 원문으로 확인 | 토론 중 맞는 답이 다수·동조에 밀려 틀린 답으로 바뀜 (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| 추가 라운드는 최대 1회 | 토론이 다른 방법보다 안정적으로 낫지 않고 비용이 큼 (Smit 2023, arXiv:2311.17371) |

### 그림

그림은 기본으로 꺼져 있습니다. 요청에 `fig`라는 낱말을 넣으면 그 실행에서만 켜집니다. 예: `/deep_judge fig <대상>`.

- **결과물 안의 그림**: 실행의 마지막 문서(판정 모드의 판정문, 조사 모드의 보고서, 작업 모드의 요약)에 그림이 2개까지, 그림마다 한 줄 설명과 함께 들어갑니다. 그림은 본문에 적힌 것만 보여 줍니다. 이것은 문서를 쓰는 AI에게 주는 지시이므로, 모델이 그림을 빼거나 그려지지 않는 그림을 쓸 수 있습니다. 이 컴퓨터에서 두 가지 중 어느 그림이 되는지는 `aitf.sh detect`의 마지막 줄에 나옵니다:
  - **저널 그림**: Python 3에 matplotlib이 있을 때입니다(`python3 -m pip install matplotlib`, 다른 Python은 `AITF_PYTHON`으로 지정). AI는 좌표, 크기, 스타일 없이 짧은 `aitf-fig` 블록(아래 예)을 쓰고, `aitf.sh render <문서>`가 이 컴퓨터에서 문서 옆 `figures/`에 PDF와 SVG(벡터, 글자는 글자로 남음), PNG(300 dpi)로 그립니다. 크기는 Nature의 그림 지침([Nature](https://www.nature.com/nature/for-authors/final-submission))을 따릅니다: 한 단 89 mm 또는 페이지 너비 183 mm, Arial 또는 Helvetica, 글자 5\~7 pt(수식의 아래첨자와 위첨자는 더 작음), 패널 문자 8 pt 굵게. 글자는 줄어들지 않으므로, 너비에 들어가지 않는 그림은 실패하고 필요한 너비를 알려 줍니다. `render`는 본문에 없는 숫자, 부품을 가로지르는 화살표, 어느 글꼴에도 없는 글자도 알려 주고, 작성자가 블록을 한 번 고칩니다. 카드와 상자에는 평범한 영어 명사로 이름을 붙인 아이콘을 넣을 수 있습니다(`icon=microphone`): Material Symbols와 Health Icons의 아이콘 300개를 [fig/icons.json](skills/aitf/fig/icons.json)에서 벡터 경로로 그리며, 없는 이름은 `render`가 알려 주고 비슷한 이름이 있으면 함께 보여 줍니다. 이모지는 그릴 수 없으므로, 판정 표시는 초록, 빨강, 주황 부품 위에 낱말로 씁니다.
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

## 기본 규칙

`aitf.sh`가 모든 호출 앞에 규칙을 붙입니다. `core`는 항상, 나머지는 역할에 따라 붙습니다.

| 파일 (`skills/aitf/rules/`) | 내용 |
|---|---|
| `core.md` | A 응답 원칙, B-0 추론·엔지니어링 4원칙, B 워크플로우, E 평가·판정(판정 표시 포함), S 안전 |
| `plan.md` | 목표·비목표·완료 조건, 사전 부검, 되돌릴 수 있는 결정, 규모 맞추기 |
| `design.md` | 짧은 설계 문서, 대안 비교, ADR, 경계 먼저, 실패 설계, UI·연구 설계 |
| `coding.md` | 읽고 쓰기, 검사 먼저, 작은 변경, 패키지 실재 확인, 테스트 조작 금지, 가설-검증 디버깅 |
| `research.md` | 질문 고정, 1차 출처, 교차 확인, 반대 증거, 통계 보고, 검색 기록 |
| `present.md` | 판정문 밖 내용 금지, 결론 먼저, 태그·출처 유지 |

바꾸려면 같은 이름의 파일을 `~/.config/aitf/rules/`(사용자) 또는 `./.aitf/rules/`(프로젝트)에 둡니다. 역할별 주제는 `roles.conf`의 `rules.<역할>` 줄로 정합니다.

규칙은 프롬프트로 전달되는 지시라서 모델이 어길 수 있습니다. 예외 없이 지켜야 하는 것은 각 도구의 권한 설정이나 훅으로 막으세요 ([Claude Code 문서](https://code.claude.com/docs/en/best-practices)의 구분을 따랐습니다).

### 답에 쓰는 표시

모든 답은 같은 표시를 쓰고, 표시는 답의 언어와 상관없이 영어로 적습니다. 영어가 아닌 답에는 그 언어로 된 한 줄 범례가 붙습니다. 표시는 낱말이라 색이 없어도 읽힙니다. 호스트는 사용자에게 하는 보고에서 판정 표시와 각 AI의 상태를 줄이나 표 행의 맨 앞에 대괄호로 쓰고, 그런 줄이 여럿이면 표로 묶어 터미널에서처럼 뒤의 글이 나란히 맞게 합니다: `[APPROVE]`, `[REJECT]`, `[HOLD]`, `[SUCCESS]`, `[FAIL]`. Claude 데스크톱 앱과 claude.ai에서는 고정폭 글꼴로 쓰고 색을 입히며(APPROVE와 SUCCESS 초록, REJECT와 FAIL 빨강, HOLD 파랑), 그 밖의 곳에서는 대괄호를 두른 낱말을 인라인 코드로 씁니다. `core.md`는 칭찬, 아부, 답 안의 근거가 받쳐 주지 않는 강조어도 쓰지 않게 합니다(A.10).

| 표시 | 한국어 | 日本語 | 简体中文 | 뜻 |
|---|---|---|---|---|
| `APPROVE` | 긍정 | 肯定 | 肯定 | 근거가 주장을 뒷받침함 |
| `REJECT` | 부정 | 否定 | 否定 | 근거가 주장과 어긋남 |
| `HOLD` | 보류 | 保留 | 待定 | 판정하지 않음. 이유를 붙임: `no evidence`(근거 없음), `cannot check`(확인 불가), `disputed`(다툼 있음) |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | 직접 확인함: 코드를 실행했거나 원전·데이터를 읽음 |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | 논리로 도출함 |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | 검증하지 않은 가설, 검증 방법과 함께. 이것만으로는 APPROVE·REJECT를 붙일 수 없음 |
| `fixed:` | 수정함 | 修正済み | 已修正 | 판정이 아님: 작성자가 자기 초안을 고친 것 |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | 판정이 아님: 사용자가 결정할 것, 답 맨 위에 둠 |

APPROVE와 REJECT에는 `[MEASURED]`나 `[INFERRED]`가 함께 붙습니다. 판정문에서 주장은 APPROVE, REJECT, HOLD 순으로 늘어놓습니다. 표의 일본어·중국어 낱말은 원어민 검토를 거치지 않았습니다. 색은 규칙이 아니라 `SKILL.md` 4절에서 정합니다. `~/.config/aitf/rules/`나 `./.aitf/rules/`에 둔 규칙 파일은 기본 파일을 대신하므로, 예전에 둔 파일에는 이전 표시와 낱말(`[+ AFFIRM]`, `확인 필요:`, `[측정됨]`)이 그대로 있습니다.

### 스크립트가 강제하는 것과 지시일 뿐인 것

- **`aitf.sh`와 각 CLI의 권한 설정이 강제하는 것**: 호출당 시간 제한(`AITF_TIMEOUT`), 웹 끄기(`AITF_SEARCH=0`), 피어는 파일을 쓰지 못하고 프로젝트 폴더만 읽음(스크립트 절의 표), `claude`·`codex` 피어에 MCP 도구 없음, 키 모양 문자열이 든 프롬프트는 보내지 않음, 파일 수정은 `AITF_WRITE`를 줄 때만.
- **지시일 뿐이라 모델이 어길 수 있는 것**: 짧은 답(core A.0, A.2, A.11), 프롬프트의 OUTPUT 줄에 적는 최대 길이, 라운드 수 제한(판정 모드의 추가 라운드 1회, 작업 모드의 수정 라운드 2회), `quick`, 표시와 그 색, 칭찬 금지(A.10), `fig`로 요청하는 결과물 안의 그림.
- **없는 것**: 프롬프트와 답을 자동으로 줄이거나 요약하는 기능, 바이트·토큰 상한. 답은 통째로 넘깁니다. 스킬은 호스트에게 답을 프롬프트에 다시 쓰거나 요약해 넣지 말라고 지시합니다. `aitf.sh run`은 역할별로 보낸 바이트와 받은 바이트를 보여 주고, 토큰은 세지 않습니다.

### 보완한 규칙과 출처

`core.md`의 A.0\~7, B-0, B는 작성자의 기준을 0.2.4에서 한국어에서 영어로 옮긴 것이고, 그 안의 표시는 위에 적은 대로 바뀌었습니다. 그중 B-0의 4원칙은 [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)(README에 MIT로 표기)의 네 원칙에서 왔습니다. 작성자가 우리말로 옮기고 보완한 것을 여기서 다시 영어로 옮겼습니다. 아래가 이 저장소에서 더한 부분입니다.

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
0.2.4에서 작성자의 요청으로, 이 스킬로 자기 규칙을 판정한 뒤 더한 것: core A.10(칭찬과 근거 없는 강조어 금지), E.2의 판정 표시 세 가지(FEVER의 Supported, Refuted, NotEnoughInfo처럼 세 값. Thorne 2018, arXiv:1803.05355)와 호스트 보고에서 쓰는 그 색, `fixed:`, `Decision needed:`. core A.11(호스트와 다음 라운드가 읽는 답은 짧은 말투로. 호스트의 보고는 제외)은 작성자의 요청으로 caveman 프로젝트(github.com/JuliusBrussee/caveman, Apache-2.0. 문구는 AiTF가 새로 씀)와 CAVEWOMAN 연구(Adeyemi 외 2026, arXiv:2606.24083)를 바탕으로 더했습니다. 이 연구에서 답을 줄이면 대부분의 모델에서 비용이 줄었고, 프롬프트를 줄이면 비용이 늘고 정확도가 떨어졌습니다. 그래서 AiTF는 규칙과 프롬프트를 줄이지 않습니다.

## 설치와 첫 설정

필요한 것: bash(macOS, Linux; Windows는 WSL이나 Git Bash)와, 쓰려는 AI의 공식 CLI 두 개 이상(`claude`, `codex`, `agy`).

### 1. 설치

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh`는 이 컴퓨터에서 찾은 CLI마다 스킬을 넣고, 연결 상태와 역할표를 보여 줍니다. 아무것도 지우지 않으며, 다시 실행하면 갱신됩니다.

| 어디서 쓰나 | 스킬로 (`install.sh`가 하는 일) | 플러그인으로 |
|---|---|---|
| Claude Code (터미널, 데스크톱 앱의 Code 탭) | `~/.claude/skills/aitf`, `~/.claude/commands/`에 복사. `/deep_research`처럼 짧게 실행 | 터미널에서 `claude plugin install aitf --marketplace arer90/AiTF`. 명령 이름은 `/aitf:deep_research` 형태 |
| Codex CLI | `~/.codex/skills/aitf`에 복사 | `codex plugin marketplace add arer90/AiTF` 다음 `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | 플러그인으로만 설치됩니다 | `agy plugin install <받은 폴더>` |

- 한 호스트에는 스킬과 플러그인 중 하나만 설치하세요. 둘 다 있으면 같은 스킬이 두 번 보입니다. `install.sh`는 Codex에 aitf 플러그인이 있으면 스킬을 복사하지 않습니다. 전에 복사해 둔 것은 직접 지울 때까지 남습니다.
- ChatGPT 데스크톱 앱의 Codex는 같은 `~/.codex`를 쓰므로 동작할 것으로 보이지만 시험하지 않았습니다.
- ChatGPT, Claude, Gemini의 **채팅 앱(웹, 모바일)** 에서는 쓸 수 없습니다. 이 스킬은 내 컴퓨터의 CLI와 그 로그인을 쓰는데, 채팅 앱은 내 컴퓨터에서 명령을 실행하지 못합니다.
- 호스트가 샌드박스 안에서 명령을 실행한다면 `aitf.sh run`은 샌드박스 밖에서 실행하도록 승인해야 합니다. 피어가 네트워크와 각자의 로그인 정보를 써야 하기 때문입니다.

### 2. 첫 설정

처음 `/deep_research`나 `/deep_judge`를 쓰면 설정부터 진행합니다. 따로 하려면 `/deep_setup`(Codex, Antigravity에서는 `aitf setup`).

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
aitf.sh ping --quiz [역할 ...]         정답이 정해진 문제 10개를 설정마다 보내 코드로 채점
aitf.sh rules <역할> [폴더]             그 역할이 받는 규칙
aitf.sh ask <역할> <질문 파일> <답 파일>  한 번 호출
aitf.sh run <폴더>                     폴더의 <역할>.prompt.md를 동시에 호출
aitf.sh pack <폴더> [제목]              답을 A, B, C로 익명화해 묶음
aitf.sh fig <실행 폴더>                 실행 과정을 기록에서 Mermaid 그림으로 그림
aitf.sh figbrief                      실행의 마지막 문서에 넣을 그림 지시: 저널 그림 또는 Mermaid
aitf.sh render <문서>             문서의 aitf-fig 블록을 PDF, SVG, PNG로 그림
```

`run`은 역할마다 한 줄을 냅니다: `ok` 또는 `FAILED`, 제공자·모델·effort, 보낸 바이트와 받은 바이트. 실패하면 CLI 로그에서 error, limit, denied, timed out이 들어 있는 마지막 줄(없으면 마지막 줄)과 로그 경로를 보여 줍니다.

`ping --quiz`는 설정 하나의 최저선 시험입니다. 정답이 정해진 문제 10개를 규칙 없이, 검색을 끄고, 호출마다 따로 둔 빈 폴더에서 한 번의 호출로 보냅니다. 답의 줄마다 통째로 코드가 채점하고(맞음, 틀림, 빠짐, 형식 오류: 맞는 값에 따옴표·굵은 글씨·다른 대소문자·문제 순서와 다른 자리), 개수를 시스템·CLI 버전·설정·제한 시간과 함께 보여 줍니다. 10개가 모두 맞고 다른 줄이 없을 때만 `ok`입니다. 개수는 그 컴퓨터와 그 설정에서만 맞고, 순위를 매기지 않습니다. 다른 명령은 퀴즈 파일을 읽지 않고, 유료 설정은 건너뜁니다.

새 모델이나 CLI 새 버전이 나오면 쓰기 전에 확인합니다. 최저선은 `aitf.sh ping --quiz <역할>`, 옛 모델에 맞춰 쓴 규칙 문구는 Claude Code의 `/doctor prompt-audit ~/.claude/skills/aitf`, 규칙을 바꾸면 바꾼 규칙마다 판정 모드 실행 한 번입니다. 퀴즈는 규칙을 시험하지 않기 때문입니다.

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
| `ollama` | 로컬. `cloud` 태그가 붙은 모델은 ollama.com에서 실행되며 유료 | `ollama run <모델>`. 줄바꿈 제어 코드 없이, Ollama 0.9.0 이상에서는 생각(thinking) 글도 없이 |
| `gdr` | 유료 API | Gemini Deep Research (`gemini-api`) |

`aitf.sh`가 부른 피어가 내 컴퓨터에서 할 수 있는 일:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| 파일 읽기 | 프로젝트 폴더 안만 | 프로젝트 폴더와 도구에 필요한 시스템 폴더만. 쓰기 모드(`AITF_WRITE`)나 `AITF_READ=all`에서는 그 밖도 읽음(홈 폴더 등) | 프로젝트 폴더 안만. 그 밖을 읽으려 하면 그 호출은 답 없이 끝남 |
| 파일 쓰기 | 못 함 | 못 함. 쓰기 모드(`AITF_WRITE`)에서는 프로젝트 폴더와 임시 폴더 | 못 함 |
| 명령 실행 | 못 함 | 실행함. Codex의 샌드박스 안에서: 파일 쓰기와 네트워크 불가. 시스템 폴더의 도구와 Codex에 딸린 도구만 실행됨. 그 밖의 도구(Homebrew 등)는 쓰기 모드나 `AITF_READ=all`에서만 실행됨 | 못 함 |
| 웹 | 검색과 페이지 열기 | 검색 | 검색만, 페이지는 열지 못함 |
| 내 MCP 서버 | 불러오지 않음 | 불러오지 않음 | 확인하지 못함 |

이 제한은 각 CLI의 권한 기능으로 걸었고, 시험 항목에 적은 버전에서 확인했습니다. 내 CLI 설정이 더 넓게 허용하면(예: Claude Code 설정의 읽기 허용 규칙) 피어도 그만큼 더 할 수 있습니다. Codex 피어는 `~/.codex/config.toml`을 읽지 않으므로, 모델을 적지 않은 `codex` 역할은 Codex의 기본 모델을 씁니다. Codex 피어의 읽기 제한은 Codex의 [권한 프로필](https://learn.chatgpt.com/docs/permissions)(Codex가 베타로 표시한 기능)을 쓰며, 이때 피어 안의 git은 내 전역 git 설정 없이 동작합니다. 내 시스템에서 Codex 피어가 시작되지 않거나 명령을 실행하지 못하면 `AITF_READ=all`로 설정하세요.

프로젝트 설정: `claude` 피어는 사용자 설정만 읽으므로(`--setting-sources user`) 프로젝트의 `.claude` 설정(훅, `env`), `CLAUDE.md`와 `.claude/rules`, 스킬·명령·서브에이전트가 이 피어에 닿지 않습니다. 피어에게 필요한 프로젝트 지침은 `@include`로 프롬프트에 넣으세요. `codex` 피어는 Codex에서 신뢰한 프로젝트에서도 그 프로젝트의 `.codex` 설정을 불러오지 않고 MCP 서버도 띄우지 않습니다. Antigravity는 그 폴더를 Antigravity에서 신뢰하면 작업 공간의 훅(`.agents/hooks.json`)을 불러옵니다. `agy` 피어가 그 훅을 실행하는지는 확인하지 못했습니다.

## 시험

```bash
bash tests/test.sh
```

가짜 CLI로 `aitf.sh`와 `install.sh`를 검사합니다(375개 항목, AI를 호출하지 않음. matplotlib이 필요한 41개 항목은 Python 3에 matplotlib이 있을 때만 실행되며, GitHub Actions 워크플로는 matplotlib을 설치하지 않음). 배포 파일에 이메일 주소, 홈 폴더 경로, UUID, API 키 형태의 문자열이 없는지도 검사합니다. GitHub Actions가 push와 PR마다 macOS, Linux, Windows(Git Bash)에서 이 테스트를, Linux에서 shellcheck를 실행합니다.

실제 CLI로 확인한 것 (2026-12-11, macOS 27.2.1, bash 3.2.57, Claude Code 2.1.341, Codex CLI 0.175.0, Antigravity CLI 1.5.28, 0.2.2 줄부터는 1.5.29):

| 시험 | 결과 |
|---|---|
| `/deep_judge`, Claude Opus 세션이 리더 | 의견 → 익명 평가 → 판정, 138초. 계산 문제의 판정(양성예측도 26.9%)이 검산과 일치 |
| `/deep_judge`, 리더를 피어로 호출 (세션은 Sonnet) | Opus 호출 3회(의견, 평가, 판정), 195초 |
| `/deep_research`, 교차 평가 생략(`quick`) | 조사 → 판정 → 보고서, 216초 |
| `/deep_research`, 교차 평가 포함 | 493초. 도중에 Codex가 사용량 한도로 실패하자 호스트가 그 역할을 Claude 피어로 넘기고 그 사실을 보고 |
| Codex가 호스트 | 1라운드만: Claude, Gemini 피어가 응답 |
| Antigravity가 호스트 | 1라운드만: Claude, Codex 피어가 응답 |
| 쓰기 모드 (`AITF_WRITE=coder`) | 임시 git 저장소에서 Codex가 한 줄 버그를 고쳤고 테스트 통과 |
| `install.sh`, `detect`, `ping` | 세 CLI에 설치, 로그인 상태 표시, 실패한 호출의 이유(Codex 한도) 표시 |
| `/deep_setup`, `/model_change` | 새 Claude Code 세션에서 연결 표 → 역할 질문 → 저장 → 연결 시험 순으로 진행. `/model_change`는 지정한 역할만 저장. Antigravity에서는 `aitf setup`이 연결 표와 역할표를 표시(저장은 시험하지 않음) |
| 플러그인 설치 | Claude Code와 Codex: 이 GitHub 저장소에서 설치해 스킬 파일이 저장소와 같은지 확인한 뒤 제거. Antigravity: `agy plugin install`로 설치 |
| 피어가 닿는 범위 (0.2.2) | 표식 파일을 둔 시험 폴더에서: Claude 피어는 폴더 안 파일을 읽었고, 폴더 밖 파일(임시 폴더 경로, 홈 폴더 아래 경로, 심볼릭 링크, 파일 찾기)은 거부당했으며, 웹 페이지를 열었음. Antigravity 피어는 폴더 안 파일을 읽었고, 폴더 밖(같은 경로와 링크)을 읽으려 한 호출은 답 없이 끝났으며, 파일 만들기 시도 4가지(파일 도구와 셸, 폴더 안과 밖)와 셸 명령은 거부당했고, 웹 검색은 동작. Codex 피어는 폴더 안 파일과 폴더 밖 파일(임시 폴더, 홈 폴더)을 읽었고, 파일 만들기 시도(폴더 안과 밖)와 셸에서의 네트워크 요청은 거부당했으며, 웹 검색은 동작했고, MCP 도구는 하나도 나열하지 않았음(`--ignore-user-config`만 썼을 때는 플러그인과 앱의 MCP 도구가 남아 있었음). 쓰기 모드도 다시 확인 |
| Codex 피어가 읽는 범위 (0.2.3) | 홈 폴더 아래에 둔 시험 프로젝트에서: Codex 피어는 프로젝트 안 파일을 읽고 `git log`를 실행했으며, 프로젝트 밖 파일, 그 파일을 가리키는 심볼릭 링크, 홈 폴더 목록, 임시 폴더의 파일, 프로젝트 밖 이미지(이미지 보기 도구)는 거부당했고, 파일 만들기(셸과 패치 도구)와 셸에서의 네트워크 요청도 거부당했으며, 웹 검색은 동작. Homebrew로 설치한 도구는 같은 제한에서 실행되지 않았음(AI 호출 없이 Codex 샌드박스로 확인). 쓰기 모드에서는 Codex가 파일을 고쳤고 프로젝트 밖 파일도 읽었음 |
| 기본 역할로 `/deep_judge` 전체 실행 (0.2.3) | 짧은 Python 함수에 대한 주장을 판정, Claude Opus를 피어 리더로 호출: AI 3개, 호출 7회 모두 응답, 229초 (의견 → 익명 평가 → 판정). 판정문의 주장은 호스트가 Python 3.9와 3.14에서 직접 실행해 모두 확인했고, 점수 표는 재계산과 일치. 0.2.3 제한 아래에서 Codex 피어는 파일을 읽고 Python을 실행하고 웹 검색을 함 |
| 라벨, 경로, coder의 effort (0.2.4) | 위 실행의 기록을 `aitf.sh pack`으로 다시 묶음: 이전에는 두 라운드에서 넘긴 파일에 프로젝트 절대 경로가 18번, 15번 있었고 같은 AI의 라벨이 라운드마다 달랐으나, 이후에는 0번이고 두 라운드의 라벨이 같음. Codex `coder` 역할의 `ping`: Codex 기록에 effort `high`가 남음 (위 실행의 Codex 호출 2회에는 effort가 없었음) |
| 표시와 언어 (0.2.4) | 같은 주장 세 개(참 하나, 거짓 하나, 확인할 수 없는 것 하나)를 영어, 한국어, 일본어, 중국어로 써서 Claude Sonnet, Codex(effort low), Antigravity에 각각 보냄. core 규칙만, 웹 검색 끔: 12회 호출 모두 응답, 언어당 20\~22초. 12개 답 모두 표시 세 가지가 영어였고 색 점이 붙었으며 순서는 AFFIRM, REJECT, HOLD였음. AFFIRM과 REJECT에는 `[INFERRED]`가, HOLD에는 이유가 붙었고, 답은 요청한 언어였음. 영어가 아닌 답 9개에는 모두 범례 줄이 있었고, 그 낱말은 AI마다 달랐음. 보낸 양 98,913 B, 받은 양 5,343 B. 이전 표시(색 점이 붙은 `[+ AFFIRM]`, `[- REJECT]`, `[? HOLD]`)로 잰 것이며, 낱말 APPROVE, REJECT, HOLD로는 다시 재지 않았음 |
| 그림 (0.2.4) | 위의 주장 세 개를 한국어 요청 하나로 쓰고 `fig`가 더하는 `FIGURES` 줄을 넣어 Claude Opus, Codex(effort low), Antigravity에 보냄. 웹 검색 끔: 3회 호출 모두 응답, 10초·12초·44초. 답마다 Mermaid 그림 1개와 그 아래 설명 한 줄이 있었고, 라벨은 모두 큰따옴표 안에 있었으며, 그림 안의 표시 세 가지에 색 점이 붙어 있었음. 그림 3개와, 그 실행의 기록으로 `aitf.sh fig`가 만든 `process.md`를 Mermaid 렌더러(mermaid.ink)가 모두 그렸음(HTTP 200. 일부러 깨뜨린 그림은 400). 보낸 양 32,883 B, 받은 양 3,547 B. 위 행처럼 이전 표시로 잰 것임 |
| 저널 그림 (0.2.4) | macOS, Python 3.14.4, matplotlib 3.10.8에서 `render`가 테스트 그림(너비 120 mm의 패널 하나, 글리프 9종이 모두 든 너비 183 mm의 패널 셋)을 글꼴이 들어 있고 래스터 이미지가 없는 PDF, 글자 5\~8 pt의 SVG, PNG로 그렸고, `width`를 넘는 그림은 필요한 너비를 알리며 거부했음. matplotlib을 숨기면 `detect`와 `figbrief`는 Mermaid 쪽이 되었고, `render`는 설치할 것을 알렸으며, matplotlib이 필요한 41개 항목을 건너뛰고 테스트가 통과했음. 2026-12-12에 지어낸 한국어 요청 하나를 `figbrief` 출력과 함께 Codex(effort low)에 보냄. 웹 검색 끔: 1회 호출로 응답, 14초, 보낸 양 11,688 B, 받은 양 1,423 B. 그 `aitf-fig` 블록은 처음에 바로 그려졌고(89 x 65 mm, `check` 줄 없음), 다섯 단계마다 카드가 하나씩 숫자, 단위와 함께 있었음. 굵은 카드 제목 안의 한글은 보통 굵기로 그려졌음: matplotlib이 Apple SD Gothic Neo의 보통 굵기만 찾음 |
| 아이콘 (0.2.4) | 아이콘 300개가 모두 자기 보기 상자 안에 그려졌고(테스트), 전부를 모아 그린 시트에서 구멍이 있는 것까지 원래 세트처럼 보였음(눈으로 확인). 없는 이름은 비슷한 이름과 함께 `check` 줄이 되었음. 2026-12-12에 같은 지어낸 요청을 새 지시와 함께 Codex(effort low, 웹 검색 끔)에 다시 보냄: 1회 호출로 응답, 16초, 보낸 양 11,892 B(204 B 늘어남), 받은 양 1,486 B. 그 블록은 다섯 단계에 `badge=1`부터 `badge=5`까지 붙여 한 줄에 놓고 `width 183`을 썼으며 처음에 바로 그려졌지만(183 x 21 mm, `check` 줄 없음), 아이콘은 쓰지 않았음. 지시에서 아이콘을 따로 된 한 줄로 바꾼 뒤의 두 번째 호출(같은 요청, 16초, 보낸 양 11,958 B, 받은 양 1,524 B)은 다섯 단계 카드마다 아이콘을 하나씩 달았고(microphone, filter, waveform, folder, document), 이름은 모두 찾았으며 블록은 처음에 바로 그려졌음(183 x 33 mm, `check` 줄 없음). 그 줄을 단계 자체에서 고른 평범한 영어 명사를 쓰라고 바꾸고 예에 `icon=intent`와 `icon=reply`를 넣은 뒤의 세 번째 호출(같은 요청, 17초, 보낸 양 12,218 B, 받은 양 1,512 B)은 의도 분류와 응답 생성 단계에 folder와 document 대신 이 두 이름을 썼지만, 3단계에는 세트에 없는 `encoder`를 써서 아이콘 4개와 `check` 줄 1개가 나왔음(183 x 33 mm). 두 예가 시험 요청의 단계를 가리키므로, 이 호출은 다른 주제에서 그 줄이 어떻게 작동하는지 보여 주지 않음 |
| 프로젝트 설정과 `ollama` 출력 (0.2.4) | 2026-12-12. 표식 파일을 쓰는 훅 두 개를 `.claude/settings.json`에 둔 시험 프로젝트에서, `claude` 역할의 `ping`(Claude Haiku, 보냄 31 B, 받음 3 B)은 이 변경 전에는 두 훅을 모두 실행했고 변경 후에는 하나도 실행하지 않았습니다. Codex 피어처럼 `--ignore-user-config`를 붙여 실행한 `codex exec`(AI 호출 없음: 모델 공급자를 쓰지 않는 로컬 포트로 지정)는 프로젝트를 신뢰한 상태로 표시해도 그 프로젝트의 `.codex/config.toml`을 불러오지 않았고 MCP 서버도 띄우지 않았습니다. `--ignore-user-config` 없이는 둘 다 했습니다. 로컬 `deepseek-r1:1.5b`(Ollama 0.21.0)에 같은 7,890 B 프롬프트를 보내자, 변경 전에는 생각(thinking) 글과 커서 제어 코드 10줄이 든 60줄, 변경 후에는 둘 다 없는 18줄이 나왔습니다(442 B, 6초, 정답) |
| 퀴즈와 Codex 검색 끄기 (0.2.4) | 2026-12-12, macOS arm64. `ping --quiz`에서 codex gpt-6.2-astra(Codex 0.175.0)와 claude opus(Claude Code 2.1.341)가 `correct 10`이었고, agy는 사용 한도 오류로 멈췄습니다. Codex 문서에 따르면 `--search`가 없어도 Codex는 캐시 웹 검색을 쓰므로, 이제 `AITF_SEARCH=0`은 `web_search="disabled"`도 보냅니다. Codex 0.175.0은 이 설정을 받았고(위 퀴즈 호출이 이 설정으로 실행됨), 그때 도구가 빠진다는 점은 문서에 근거합니다. |

표의 처음 7줄은 0.2.0 초기 빌드에서 실행했고 그 뒤로 다시 실행하지 않았습니다. 이후 변경은 오프라인 테스트와 표의 그다음 줄들로 확인했습니다. 0.2.1에서는 그중 `install.sh`, `detect`, `ping`만, 0.2.2에서는 `ping`과 0.2.2 줄만, 0.2.3에서는 Codex `coder` 역할의 `ping`, 0.2.3 줄, `/deep_judge` 전체 실행 줄만, 0.2.4에서는 Codex `coder` 역할의 `ping`과 0.2.4 줄들만 다시 실행했습니다.

확인하지 못한 것: `gdr`와 `cloud` 태그가 붙은 `ollama` 모델의 실제 호출, 로그아웃 상태에서 `detect`가 내는 표시(둘 다 가짜 CLI로만 검사), ChatGPT 데스크톱 앱, Linux와 Windows에서의 실제 AI 호출, 한국어가 아닌 언어로 한 전체 실행(위의 언어 확인은 AI·언어마다 호출 1회), Antigravity에 MCP 서버를 설정했을 때 Antigravity 피어가 그것을 쓸 수 있는지(시험한 컴퓨터에는 설정된 서버가 없었음), 다른 CLI 버전에서도 위 제한이 같은지, Linux와 Windows에서 Codex 피어의 읽기 제한이 동작하는지(macOS에서만 확인). `fig`를 준 모드별 전체 실행(위의 확인은 AI마다 호출 1회)과, 각 호스트의 대화 창에서 그림이 어떻게 보이는지도 확인하지 못했습니다. 저널 그림에서는 Linux와 Windows의 글꼴(Arial, Helvetica, Liberation Sans, Arimo가 없으면 DejaVu Sans로 그림), Claude와 Gemini 피어가 `aitf-fig` 형식을 따르는지, `FAILED` 줄 뒤의 수정 호출도 확인하지 못했습니다.

## 한계와 주의

- ChatGPT 앱과 Gemini 앱의 Deep research 기능은 CLI로 부를 수 없습니다. 앱에서 받은 보고서를 `+file <경로>`로 넘기거나 유료 API(`gdr`)를 씁니다.
- 채팅 웹 화면을 브라우저 자동화로 조작해 결과를 가져오는 방식은 쓰지 않습니다. 공식 CLI만 호출합니다.
- 피어가 읽은 내용과 질문은 그 피어의 서비스로 전송되고, 질문과 답은 `.aitf/`에 그대로 저장됩니다. `aitf.sh`는 키 모양 문자열(API 키, 개인 키)이 든 질문을 보내지 않지만, 그 밖의 비밀이나 개인정보는 알아보지 못합니다. 민감한 자료가 있는 폴더에서는 쓰지 말고, 질문에 개인정보나 비밀 값을 넣지 마세요. 피어마다 닿는 범위는 스크립트 항목의 표에 있습니다.
- Antigravity 피어는 웹 검색은 하지만 웹 페이지를 열지 못합니다. 페이지를 여는 데 셸 명령을 썼는데, 명령 실행을 막았기 때문입니다. 원문을 읽어야 하는 일은 Claude 역할에 맡기세요.
- 로그인 호출은 각 서비스의 약관과 사용량 한도 안에서 쓰세요. 호출할 때마다 각 구독의 사용량이 줄어듭니다.
- 호출마다 규칙 약 9,100\~10,700바이트가 앞에 붙습니다(기본 역할 기준). Claude Haiku로 판마다 한 번씩 호출해 재 보니, 리더가 받는 규칙의 입력 토큰은 한국어판보다 영어판이 1,177개 적고, 표시와 A.10을 더한 뒤에도 759개 적습니다. 다른 회사의 토크나이저로는 재지 않았습니다. Codex는 호출 한 번에 4,292\~33,666토큰을 썼고(위 시험의 측정값, 한국어 규칙일 때. 웹 검색을 끄면 줄어듭니다), 언어 확인에서는 호출당 2,633\~18,095토큰으로 기록했습니다(웹 검색 끔, effort low).
- 여러 AI를 쓰면 토큰이 많이 듭니다. Anthropic은 자사 다중 에이전트 시스템이 채팅의 약 15배 토큰을 쓴다고 밝혔습니다. 단순한 질문에는 쓰지 마세요.
- `gdr` 비용은 Google 문서 추정으로 작업당 약 $1-3입니다 (https://ai.google.dev/gemini-api/docs/deep-research).
- `cloud` 태그가 붙은 `ollama` 모델(예: `deepseek-v4-pro:cloud`)은 내 컴퓨터에서 실행되지 않습니다. 프롬프트가 ollama.com으로 가고, 사용량은 ollama.com 계정에 청구됩니다. `roles`는 이 모델을 `paid:`에 표시하고, `ping`은 호출하지 않으며, 호스트는 이 모델을 쓰는 실행 전에 묻습니다.
- 규칙 파일은 영어입니다(0.2.3까지는 한국어). 규칙은 요청한 사람의 언어로 답하고 표시는 영어로 두라고 지시합니다. 네 언어로 한 번씩 호출해 본 확인은 시험 표에 있습니다. 다른 언어의 규칙을 쓰려면 같은 이름의 파일을 `~/.config/aitf/rules/`에 두세요.
- 로그인 확인은 각 CLI의 상태 명령(`claude auth status`, `codex login status`, `agy models`)의 성공 여부로 합니다. 실제 연결은 `ping`으로 확인하세요.
- macOS에서 만들고 실제 AI 호출을 시험했습니다. Linux와 Windows(Git Bash)는 자동 시험(가짜 CLI)으로만 확인합니다. Git Bash에서는 AI가 Windows 형태(`C:\...`)로 적은 프로젝트 경로는 `./`로 바뀌지 않습니다.
- Health Icons는 Material Symbols보다 선이 가늘어서, 둘을 함께 쓴 그림에는 선 굵기가 두 가지로 보입니다.

## 라이선스

MIT. [LICENSE](LICENSE)를 보세요. [skills/aitf/fig/icons.json](skills/aitf/fig/icons.json)의 아이콘은 각자의 라이선스를 따릅니다: Google의 Material Symbols는 Apache License 2.0([LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt)), Resolve to Save Lives의 Health Icons는 CC0 1.0([LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt)). AiTF가 경로 데이터로 바꿨습니다.
