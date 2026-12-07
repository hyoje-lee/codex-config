#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEST_ROOT"' EXIT
# All commits use synthetic fixtures, never the real local/ or user identity.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid

fail() { echo "실패: $*" >&2; exit 1; }

git init --quiet "$TEST_ROOT/source"
mkdir "$TEST_ROOT/source/local"
cp "$REPO/local-git" "$TEST_ROOT/source/local-git"
printf '%s\n' 'local/*' '!local/*.example' > "$TEST_ROOT/source/.gitignore"
printf '%s\n' 'template' > "$TEST_ROOT/source/local/config.example"
git -C "$TEST_ROOT/source" add .
git -C "$TEST_ROOT/source" commit --quiet -m fixture
git init --quiet "$TEST_ROOT/parent"
git -C "$TEST_ROOT/parent" -c protocol.file.allow=always submodule add --quiet \
    "$TEST_ROOT/source" nested

for fixture in "$TEST_ROOT/source" "$TEST_ROOT/parent/nested"; do
    run() { (cd "$fixture" && ./local-git "$@"); }
    run init > /dev/null
    run init > /dev/null
    history="$(git -C "$fixture" rev-parse --absolute-git-dir)/local.git"
    [[ -d "$history" && ! -e "$fixture/local/.git" ]] || fail '기록 저장소 위치'
    [[ "$(run snapshot)" == '변경 없음' ]] || fail '초기 빈 snapshot'
    printf '%s\n' 'synthetic = 1' > "$fixture/local/config.override.toml"
    run snapshot 'fixture snapshot' > /dev/null
    [[ "$(run log -1 --format=%s)" == 'fixture snapshot' ]] || fail '지정 메시지'
    [[ "$(run ls-files)" == 'config.override.toml' ]] || fail '템플릿 제외'
    before="$(run rev-parse HEAD)"
    [[ "$(run snapshot)" == '변경 없음' ]] || fail '변경 없는 snapshot'
    [[ "$(run rev-parse HEAD)" == "$before" ]] || fail '불필요한 커밋'
    printf '%s\n' 'synthetic = 2' > "$fixture/local/config.override.toml"
    run snapshot > /dev/null
    [[ "$(run log -1 --format=%s)" =~ ^snapshot\ .*\ KST$ ]] || fail '기본 KST 메시지'
    run restore --source="$before" -- config.override.toml
    [[ "$(cat "$fixture/local/config.override.toml")" == 'synthetic = 1' ]] || fail '복구'
    for command in push remote fetch pull clone submodule clean stash; do
        if run "$command" > /dev/null 2>&1; then fail "차단 누락: $command"; fi
    done
    if "$history/hooks/pre-push" > /dev/null 2>&1; then fail 'push hook'; fi
    [[ -z "$(git --git-dir="$history" remote)" ]] || fail '원격이 생성됨'
    [[ -f "$fixture/local/config.example" ]] || fail '템플릿 보존'
    [[ -z "$(git -C "$fixture" status --short)" ]] || fail '바깥 저장소 변경'
done
echo 'local-git 검증을 통과했습니다 (일반 저장소·submodule).'
