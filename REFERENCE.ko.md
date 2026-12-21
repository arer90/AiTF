# AiTF 참고 자료

[English](REFERENCE.md) | **한국어** | [日本語](REFERENCE.ja.md) | [简体中文](REFERENCE.zh-CN.md)

[README](README.ko.md)의 출처와 실측 기록입니다.

## 다중 AI 심층 연구 · 현재 동작

[main · 8f703b3](https://github.com/arer90/AiTF/commit/8f703b3921e457b741979aba0e4c90049e047bb6) · [CI](https://github.com/arer90/AiTF/actions/runs/50798208251) · [Hyper Research](skills/aitf/modes/research.md) · [Frontier](skills/aitf/modes/frontier.md) · [init / model](skills/aitf/modes/controls.md)

로컬 macOS에서 444개가 통과했고 matplotlib이 없어 렌더링 41개를 제외했습니다. macOS·Ubuntu·Windows CI가 통과했습니다. 웹은 WAITING까지 확인했으며 실제 연구 품질과 청구 비용은 측정하지 않았습니다.

기존 라운드에서 전송 전 입력량을 확인하고 run 또는 ask에도 같은 상한을 지정하세요. 모든 작성자가 검토에 참여할 때만 ring을 사용하세요. 리더에게 모든 답이 전달되지만 독립 검토 횟수는 줄어드므로 중요한 판단에는 전체 검토를 유지하세요.

```bash
SH="/absolute/path/to/AiTF/skills/aitf/scripts/aitf.sh"
AITF_MAX_BYTES=40000 bash "$SH" preview .aitf/demo/r1
AITF_REVIEW=ring bash "$SH" pack .aitf/demo/r1
bash "$SH" reuse .aitf/demo/r1 reviewer
bash "$SH" cite source.txt "10.1234/example" "exact passage"
```

완료된 예시 라운드와 로컬 텍스트 파일이 필요한 예시입니다. pack은 검토 파일을 다시 생성합니다. reuse는 이전 입력을 재구성해 저장본과 대조하므로 현재 목표·모델·시점·근거는 따로 확인하세요. cite는 식별자와 구절이 있는지만 확인합니다. 원문과 주장의 관계를 확인할 수 없으면 보류하세요.

## 설계 근거

| 설계 | 근거 |
|---|---|
| 첫 라운드는 서로 보지 않고 답함 | 여러 모델의 독립 답과 토론이 사실성을 높임 (Du 2023, arXiv:2305.14325) |
| 평가할 때 이름을 지움, 자기 답은 빼고 받음 | LLM 평가자는 순서·길이·자기 답에 치우침 (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076). Karpathy의 llm-council도 같은 이유로 익명화 |
| 다수결이 아니라 리더가 원문으로 확인 | 토론 중 맞는 답이 다수·동조에 밀려 틀린 답으로 바뀜 (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| 추가 라운드는 최대 1회 | 토론이 다른 방법보다 안정적으로 낫지 않고 비용이 큼 (Smit 2023, arXiv:2311.17371) |

## 보완한 규칙과 출처

`core.md`의 A.0\~7, B-0, B는 작성자의 기준을 0.2.4에서 한국어에서 영어로 옮긴 것이고, 그 안의 표시는 README의 '답에 쓰는 표시'에 적은 대로 바뀌었습니다. 그중 B-0의 4원칙은 [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)(README에 MIT로 표기)의 네 원칙에서 왔습니다. 작성자가 우리말로 옮기고 보완한 것을 여기서 다시 영어로 옮겼습니다. 아래가 이 저장소에서 더한 부분입니다.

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

0.3.0에서 작성자의 리서치 키트에서 가져온 것: core A.12(결과 상태), A.13(근거를 붙인 신뢰 구간. 말로 밝힌 신뢰도는 높게 나오기 쉬움, Xiong 2023, arXiv:2306.13063), E.8과 E.9(영향 순으로 정리한 지적과, 지적마다 수정안·대안·가르는 검사·전환 조건), research 14~16(접근 수준, 독립 검증 질문, 멈출 조건), `experiment` 주제. 0.4.0에서는 0.2.4의 세 표시(APPROVE, REJECT, HOLD)가 0.3.0의 판정 동의·부정·보류로 바뀌어, 답의 언어로 쓰고 AI 이름 옆에 색 표시를 붙입니다.

## 실제 CLI로 확인한 것

날짜와 버전: 2026-12-11, macOS 27.2.1, bash 3.2.57, Claude Code 2.1.341, Codex CLI 0.175.0, Antigravity CLI 1.5.28, 0.2.2 줄부터는 1.5.29.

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

표의 처음 7줄은 0.2.0 초기 빌드에서 실행했고 그 뒤로 다시 실행하지 않았습니다. 이후 변경은 오프라인 테스트와 표의 그다음 줄들로 확인했습니다. 0.2.1에서는 그중 `install.sh`, `detect`, `ping`만, 0.2.2에서는 `ping`과 0.2.2 줄만, 0.2.3에서는 Codex `coder` 역할의 `ping`, 0.2.3 줄, `/deep_judge` 전체 실행 줄만, 0.2.4에서는 Codex `coder` 역할의 `ping`과 0.2.4 줄들만 다시 실행했습니다. 표의 명령 이름은 그 판의 이름입니다. 0.3.0에서 `/deep_research`는 `/hyper_research`로, `/deep_judge`는 `/aitf judge`로, `/deep_setup`과 `/model_change`는 `/aitf change`로 바뀌었습니다. 0.3.0과 0.4.0에서는 AI를 호출하지 않고 오프라인 테스트만 돌렸습니다.

확인하지 못한 것: `gdr`와 `cloud` 태그가 붙은 `ollama` 모델의 실제 호출, 로그아웃 상태에서 `detect`가 내는 표시(둘 다 가짜 CLI로만 검사), ChatGPT 데스크톱 앱, Linux와 Windows에서의 실제 AI 호출, 한국어가 아닌 언어로 한 전체 실행(위의 언어 확인은 AI·언어마다 호출 1회), Antigravity에 MCP 서버를 설정했을 때 Antigravity 피어가 그것을 쓸 수 있는지(시험한 컴퓨터에는 설정된 서버가 없었음), 다른 CLI 버전에서도 README의 피어 제한이 같은지, Linux와 Windows에서 Codex 피어의 읽기 제한이 동작하는지(macOS에서만 확인), 실제 사용 한도·요청 한도에서 codex와 claude가 내는 문구(가짜 CLI로만 검사, agy 문구는 실제 로그에서 가져옴). `fig`를 준 모드별 전체 실행(위의 확인은 AI마다 호출 1회)과, 각 호스트의 대화 창에서 그림이 어떻게 보이는지도 확인하지 못했습니다. 저널 그림에서는 Linux와 Windows의 글꼴(Arial, Helvetica, Liberation Sans, Arimo가 없으면 DejaVu Sans로 그림), Claude와 Gemini 피어가 `aitf-fig` 형식을 따르는지, `FAILED` 줄 뒤의 수정 호출도 확인하지 못했습니다.
