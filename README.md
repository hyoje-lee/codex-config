# Codex 설정 관리 저장소

Codex를 더 편하게 사용하기 위한 커스텀 skill과 전역 지시문을 만들고 Codex가 읽는 홈 경로에 동기화하는 저장소. 전역 지시문·config는 `~/.codex/`, user skill은 `~/.agents/skills/`에 반영한다.

## 구조

- `home/` — 추적되는 sync 원본. `skills/`를 제외한 경로는 `~/.codex/` 레이아웃을 미러링하고, `config.toml`은 merge로 적용한다.
  - `home/AGENTS.md` — Codex의 기본 응답 언어와 공통 작업 규칙 (`~/.codex/AGENTS.md`로 sync). `~/.codex/rules/`는 지시문으로 로드되지 않는다. 이 파일은 sync payload이며, repo meta 문서가 아니다.
  - `home/config.toml` — 공통 Codex baseline과 한국어 문체용 `developer_instructions`. 단순 복사가 아니라 현재 `~/.codex/config.toml` 위에 merge된다(아래 참고).
  - `home/skills/` — 커스텀 skill 정의. sync 대상은 공식 user skill 경로인 `~/.agents/skills/`다. `$CODEX_HOME/skills`는 [공식 loader](https://github.com/openai/codex/blob/main/codex-rs/ext/skills/src/host_roots.rs)가 하위 호환용 deprecated 경로로만 유지한다.
- `local/` — **머신 종속 설정의 템플릿을 두는 곳 (sync 대상 아님).** 루트 `.gitignore`가 `local/*`를 무시하고 `*.example` 템플릿만 추적한다. 실제 머신 값 파일(`config.override.toml`·`codex-proxy-wrapper.sh` 등)은 커밋되지 않는다.
  - `local/config.override.toml.example` — 머신별 `config.toml` override 템플릿. 실제 값은 `local/config.override.toml`(gitignore됨)에 둔다.
  - `local/codex-proxy-wrapper.sh.example` — 프록시 환경 로그인용 `~/.bashrc` codex 래퍼 템플릿. 실제 값은 `local/codex-proxy-wrapper.sh`(gitignore됨)에 채우고, sync가 `~/.bashrc`에 설치한다(아래 참고).
- `skill-authoring.md` — skill 작성·이식 가이드
- `outdated/` — 퇴역한 skill·rule의 기록용 보관소. **sync 대상 아님.**
- `README.md`(이 문서) — 이 repo 설명. / `AGENTS.md`(= `CLAUDE.md`) — agent 작업 규칙. 둘 다 **sync 대상 아님.**
- `_backup/` — `~/.codex`와 이 repo가 관리하는 `~/.agents/skills` 동기화 전 백업. **수정 금지.**

## 스크립트

- `codex-sync-to-home` — `home/skills/`는 `~/.agents/skills/`, 나머지는 `~/.codex/`에 반영한다. `config.toml`은 현재 `~/.codex/config.toml` + `home/config.toml` + 선택적 `local/config.override.toml`을 merge해서 쓴다. 또한 `local/codex-proxy-wrapper.sh`(실제 값)가 있고 `~/.bashrc`에 래퍼가 아직 없으면 한 번 설치한다(아래 참고). **사용자가 명시적으로 지시했을 때만 실행한다.**
- `codex-diff-with-home` — `home/`과 두 실제 대상(`~/.codex/`, `~/.agents/skills/`)의 차이 확인. `config.toml`은 실제 sync 때 만들어질 merge 결과와 비교하고, codex 래퍼는 설치/보존 여부를 안내한다. 실체는 `codex-sync-to-home --dry-run`의 얇은 래퍼라, 무엇이 바뀌는지 계산하는 로직(래퍼 판정·legacy/retired skill 탐지 포함)은 `codex-sync-to-home` 한 곳에만 있다.
- `codex-merge-config` — `config.toml` merge helper. `codex-sync-to-home`/`codex-diff-with-home`에서 호출하며, 줄바꿈이 있는 문자열은 읽기 쉬운 TOML multiline basic string으로 정규화한다.
- `local-git` — git-ignored인 `local/`의 변경 이력을 이 클론 안에만 기록한다. 사용법은 아래를 참고한다.
- `tests/local-git.sh` — 임시 일반 저장소와 submodule에서 로컬 기록·snapshot·명령 차단을 검증한다. 실제 머신 설정은 읽거나 기록하지 않는다.
- `tests/config-merge.sh` — current + baseline + override의 보존·우선순위와 multiline 문자열 round-trip을 임시 파일에서 검증한다.
- `tests/inspect-session.py` — `python3 -B tests/inspect-session.py`로 세션 검색·rollout 파싱·마스킹·읽기 전용 동작을 임시 기록에서 검증한다. `inspect-session`은 홈 적용 후 `$inspect-session <thread ID 또는 제목 또는 rollout 경로>`로 호출한다.
- `tests/session-dashboard-core.py`와 `tests/session-dashboard-ui.py` — `python3 -B tests/session-dashboard-core.py`, `python3 -B tests/session-dashboard-ui.py`로 임시 기록에서 대시보드의 수집·요약 근거·서버·내보내기와 화면 데이터 계약을 검증한다. UI 계약 검사는 실제 브라우저 조작 검증을 대신하지 않는다.
- `tests/run-loop.py` — `python3 -B tests/run-loop.py`로 임시 Git 저장소에서 변경·인덱스·실행 권한·검증 자료의 변조 감지와 Codex 로그 표시를 검증한다.
- `tests/sync-home.sh` — 임시 HOME과 repo 사본에서 diff/sync를 실행해, dry-run이 아무것도 쓰지 않는지·dry-run이 보고한 항목(config merge·`developer_instructions` 전달·래퍼 판정·skill 경로·공유 디렉터리 보호·고아/legacy/retired skill 포함)이 sync에서 그대로 적용되는지·sync 직후 재실행이 멱등한지 검증한다. 실제 `~/.codex`·`~/.agents`·`~/.bashrc`는 건드리지 않는다.

## 작업 흐름

1. 공통 설정은 `home/`(`AGENTS.md`·`config.toml`·`skills/`)에서, 머신 종속 값은 `local/config.override.toml`·`~/.codex/config.toml`에서 수정한다. skill 원본은 계속 `home/skills/`에서 관리한다.
2. `./codex-diff-with-home`으로 차이를 확인한다.
3. 필요할 때 `./codex-sync-to-home`으로 `~/.codex/`에 반영한다.
4. `git commit`으로 변경 이력을 남긴다(`local/`의 실제 머신 값은 커밋되지 않는다).

## `local/` 변경 이력

`./local-git`은 `local/`을 작업 트리로 사용하는 클론 전용 bare 저장소를 `<git-dir>/local.git`에 만든다. 일반 클론에서는 `.git/local.git`, submodule에서는 부모의 `.git/modules/codex-config/local.git`에 기록된다. `local/` 안에는 `.git`을 만들지 않아 바깥 저장소가 추적하는 템플릿과 분리한다. `*.example`은 로컬 기록에서 제외한다.

Codex의 `local/`은 TOML override와 런타임 래퍼의 재료이며, 일반 파일을 홈으로 복사하는 디렉터리가 아니다. 로컬 이력 기록은 기존 merge·래퍼 설치 동작을 바꾸지 않는다.

```bash
./local-git init
./local-git status
./local-git snapshot             # 기본 메시지: snapshot <KST 시각>
./local-git snapshot "설명"
./local-git log --oneline
./local-git restore --source=<커밋> -- <파일>
```

- `snapshot`은 `add -A`와 `commit`을 실행한다. 변경이 없으면 `변경 없음`을 출력하고 정상 종료한다. 에이전트가 실행할 때는 일반 커밋과 마찬가지로 메시지를 먼저 제안하고 승인을 받아야 한다.
- 이력은 이 클론에만 남기며 원격을 추가하거나 push하지 않는다. 래퍼는 `push`·`remote`·`fetch`·`pull`·`clone`·`submodule`을 차단하고, 초기화할 때 설치하는 `pre-push` hook도 push를 막는다.
- `clean`은 기록되지 않은 파일과 `-x` 사용 시 템플릿까지 삭제할 수 있어 차단한다. `stash`도 사용하지 않고 `snapshot`으로 기록한다. `restore`·`checkout`·`reset`은 복구용으로 허용하지만 미커밋 변경을 덮어쓸 수 있다.
- 래퍼는 첫 인자만 검사하므로 전역 옵션을 앞에 붙이면 명령 검사를 우회할 수 있다. 명령 차단은 실수 방지 장치이며, push hook도 강제로 우회할 수 있다.
- 클론을 삭제하면 이력도 사라진다. 새 클론에는 기록이 따라오지 않는다.

## 외부 skill

외부 skill은 필요한 파일만 특정 커밋에서 받아 `home/skills/`에 보관한다. 받은 파일을 직접 수정하지 않고 원본 커밋을 갱신한다.

| skill | 원본 저장소 | 원본 경로 | 고정 커밋 |
|---|---|---|---|
| `herdr-core` | [herdrdev/herdr-core](https://github.com/herdrdev/herdr-core) | `skills/herdr-core/SKILL.md` | `d21484342a1431b018f41e753b328ad049983649` (`v0.1.23`) |

`herdr-core`는 CLI `hc`의 진입점이다. 실제 사용법은 설치된 바이너리의 `hc --skill`과 `herdr-app --skill`에서 읽는다. 예전 `herdr` 명령용 skill과는 다르며, 자동 호출을 허용하는 원본 정책을 유지한다.

갱신할 때는 `git ls-remote --tags https://github.com/herdrdev/herdr-core.git`으로 버전을 확인하고, 정한 커밋의 파일을 받은 뒤 diff와 위 표를 갱신한다.

```bash
COMMIT=<커밋 해시>
curl -fsSL -o home/skills/herdr-core/SKILL.md \
  "https://raw.githubusercontent.com/herdrdev/herdr-core/$COMMIT/skills/herdr-core/SKILL.md"
```

## session-dashboard

홈 적용 후 `$session-dashboard 이 프로젝트의 세션 현황을 보여 줘`로 호출하면 목표·완료한 일·현재 작업·남은 일·확인 필요 사항·주요 결정을 한국어 대시보드로 확인할 수 있다. 호출한 에이전트가 제한된 기록 발췌를 읽고 근거를 연결한 요약을 작성한다. 기본 범위는 현재 Git 프로젝트의 최근 24시간, 최대 20개 세션이며, 식별 가능한 관찰자 세션과 서브에이전트는 제외한다. 다른 프로젝트나 특정 세션도 지정할 수 있다.

`$session-dashboard 요약을 갱신해 줘`, `$session-dashboard 서버를 중지해 줘`, `$session-dashboard 오프라인 HTML로 내보내 줘`로 관리한다. 브라우저의 새로고침은 기록만 확인하고 요약을 다시 생성하지 않는다. 이전 기록을 바탕으로 한 요약과 근거가 무효인 요약을 구분하며, 현재 실행 여부가 확인되지 않으면 불명으로 표시한다.

Python 표준 라이브러리와 같은 skills 폴더의 `inspect-session` 파서를 사용한다. API 키·외부 글꼴·CDN은 필요하지 않다. 서버를 열 수 없는 환경에서는 같은 요약을 단일 HTML로 내보내며, 파일을 직접 열어 검색과 근거 확인을 할 수 있다. 민감 정보는 가능한 범위에서 가리지만, 일부 민감한 내용이 남아 있을 수 있다. 화면과 파일에는 선택한 기록의 발췌가 포함되므로 공유 전에 내용을 확인해야 한다. 설치는 기존 홈 동기화 절차를 따르며, 실행 절차와 요약 형식은 [SKILL.md](./home/skills/session-dashboard/SKILL.md)와 [usage.md](./home/skills/session-dashboard/references/usage.md)를 참고한다.

## run-loop

홈 적용 후 `$run-loop <목표>`로 호출하면 스펙·계획을 독립 검토한 뒤 사용자 승인을 받고, 구현·검사·리뷰·수정을 반복하여 최종 판단을 요청한다. `$run-loop --auto <목표>`는 기존 맥락 파일, 실행 가능한 검사, 서로 다른 구현·검토 모델 등의 조건을 충족할 때 스펙 승인 이후 최종 보고까지 진행한다. `$run-loop resume [slug]`로 `.loop/`에 저장한 작업을 재개한다.

기본 실행 방식은 Codex 서브에이전트다. 호출할 때나 스펙 승인 단계에서 “검증자는 별도 CLI 프로세스로 실행해”처럼 말로 요청하면 해당 역할을 `codex exec`로 실행하도록 설정한다. 최종 검증 역할 이름은 `verifier`이며, 모델·reasoning effort·실행 방식은 사용자 지정 값이나 기본값을 따른다. 호출 옵션과 조건은 [SKILL.md](./home/skills/run-loop/SKILL.md), 실행 도구·권한·로그의 차이는 [runners.md](./home/skills/run-loop/references/runners.md)를 참고한다.

## config.toml merge

Codex의 `config.toml`은 공통으로 맞추고 싶은 값과 머신마다 다른 값이 섞여 있고, Codex가 project trust 같은 항목을 계속 추가할 수 있다. 그래서 이 repo는 `home/config.toml`을 공통 baseline으로 두되, 파일 전체를 단순 복사하지 않고 sync 시점에 merge한다.

merge 순서:

1. 현재 `~/.codex/config.toml` (없으면 빈 TOML)
2. `home/config.toml` (공통 baseline, 커밋)
3. `local/config.override.toml` (선택, gitignore됨)

동작:

- 테이블은 재귀적으로 병합한다.
- 스칼라/배열은 뒤 레이어가 이긴다. 즉 같은 키가 이미 있으면 `home/config.toml` 또는 `local/config.override.toml` 값으로 교체하고, 없으면 추가한다.
- repo가 모르는 기존 머신별 값(project trust, Codex가 자동으로 추가한 값 등)은 보존한다.
- merge 결과는 정규화된 TOML로 다시 쓰므로 기존 `~/.codex/config.toml`의 주석/서식은 보존하지 않는다. 줄바꿈이 있는 문자열은 escaped `\n`이 이어지는 한 줄 대신 multiline TOML로 출력하되, parse한 값은 정확히 유지한다.

머신별 override가 필요하면:

```bash
cp local/config.override.toml.example local/config.override.toml
```

그 뒤 실제 model·reasoning effort·project trust 등을 `local/config.override.toml`에 넣는다. 이 파일은 `.gitignore`로 커밋되지 않는다.

## developer_instructions와 AGENTS.md의 역할

`home/config.toml`의 `developer_instructions`는 Codex가 실제 `developer` role 메시지에 추가하는 범용 지침이다. Codex의 named output style이나 선택 가능한 style metadata가 아니다. 이 저장소에서는 역할을 다음과 같이 나눈다.

- `home/AGENTS.md`는 기본 응답 언어를 선택하고 파일 편집·도구 사용·커밋과 같은 작업 규칙을 정의한다.
- `developer_instructions`는 한국어로 작성하기로 선택된 자연어 문장의 문체 품질만 규정한다. 두 위치에 같은 문체 규칙을 반복하지 않는다.

`developer_instructions`는 하나의 scalar string이다. project config나 `local/config.override.toml`에서 같은 키를 정의하면 공통 본문과 합쳐지지 않고 문자열 전체가 교체된다. 머신별로 문체 지침을 의도적으로 끄거나 대체할 때만 override한다.

설정을 바꾼 뒤에는 새 Codex 세션에서 확인하고, 설치된 CLI가 지원하면 `codex debug prompt-input`으로 초기 prompt의 role과 주입 횟수를 점검한다. 이 검증은 초기 prompt 구성만 확인하며, compaction 뒤 지침이 다시 주입된다고 보장하지 않는다.

문체 본문은 한국어 형태론과 대조 예시의 정밀도를 유지하기 위해 이 저장소의 agent instruction 영어 기본 원칙에 대한 예외로 한국어를 사용한다. 본문의 원본은 Claude `home/output-styles/fluent-korean-concise.md`의 "한국어 문장" 절이다. 같은 스타일의 "응답 구성" 절은 Claude Code의 답변 형식을 전제로 하고, 대부분 Codex 모델 기본 프롬프트에 이미 있어 옮기지 않는다. 원본이 바뀌면 Codex 전용 부분은 보존하고 본문의 차이만 수동으로 대조하여 반영한다. Codex 전용 부분은 다음 세 가지다.

- 맨 앞의 범위 설명 문단은 출력 언어를 고르지 않는다는 점을 밝힌다.
- "어조" 절은 모델 기본 프롬프트의 사용자 어조 맞추기(`gpt-6.1-sol`의 Writing style)를 한국어 문장에서 어떻게 적용할지 정한다. 원본에서는 "응답 구성" 절에 있던 조항이다.
- "답변 전 점검"의 첫 문장 기준은 최종 답변에만 적용하도록 범위를 좁혔다.

## 머신 종속 설정 (프록시·CA 로그인 래퍼)

프록시 환경(기업 프록시, TLS 검사 방화벽 등)에서는 `codex login`이 토큰 교환 단계에서 실패할 수 있다. 프록시가 TLS를 가로채 자체 CA로 재서명하는데, codex 본체(로그인/OAuth/API)가 그 CA를 신뢰하지 못하기 때문이다. 이 프록시·CA 설정은 `config.toml`이 아니라 codex **실행 시점의 env**(`HTTPS_PROXY`·`CODEX_CA_CERTIFICATE` 등)로만 잡히므로 `~/.bashrc`의 `codex()` 래퍼로 주입한다. config.toml과 달리 실제 값이 `~/.bashrc`에 들어가야 하므로, **실제 값 파일을 `local/`에 두고 sync가 `~/.bashrc`에 append**한다.

- **셋업**: `local/codex-proxy-wrapper.sh.example` → `local/codex-proxy-wrapper.sh`로 복사(루트 `.gitignore`로 추적 안 됨) → placeholder(프록시 주소·CA 경로 등)를 이 환경의 실제 값으로 채움 → `./codex-sync-to-home` → `source ~/.bashrc`.
- **동작**: `~/.bashrc`에 래퍼 마커가 이미 있으면 보존 / 실제 파일이 없으면 아무것도 안 함(`.example`만으론 설치 안 함) / placeholder가 남아 있으면 설치 보류. `codex-diff-with-home`이 이 판정을 미리 안내한다.

## 동기화 위치

`home/`의 대상은 다음과 같이 나뉜다.

- `home/AGENTS.md` -> `~/.codex/AGENTS.md`
- `home/config.toml` -> `~/.codex/config.toml`에 merge
- `home/skills/` -> `~/.agents/skills/`

`~/.codex/rules/default.rules`는 Codex 승인 규칙 파일이므로 이 저장소가 덮어쓰지 않는다.

`~/.agents/skills/`는 다른 도구나 수동 설치 skill도 함께 쓸 수 있는 공유 경로다. 따라서 sync는 이 repo에 존재하는 skill 이름만 추가·갱신하고, 고아 검사도 그 디렉터리 내부로 한정한다. 다른 이름의 skill은 건드리지 않는다.

> **이전 `~/.codex/skills/` 사용자**: sync는 이 repo가 관리하는 것과 같은 이름의 legacy skill만 찾아 백업한 뒤 삭제 여부를 묻는다. Codex 소유의 `~/.codex/skills/.system/`과 다른 사용자 skill은 건드리지 않는다. 중복 로딩을 피하려면 새 경로 반영 후 legacy 사본을 정리하는 편이 좋다.

> **2026-06-23 이전에 sync한 머신**: 당시 함께 sync됐던 `~/.codex/rules/dev-tools/`가 잔류할 수 있다. Codex가 지시문으로 읽지 않아 무해하지만, `rm -rf ~/.codex/rules/dev-tools/`로 정리하면 깔끔하다.
