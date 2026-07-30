#!/usr/bin/env bash
# 공용 헬퍼 — 다른 스크립트들이 source 해서 쓴다.
# 단독 실행용이 아니다.

# 명령 입력과 출력을 함께 남긴다.
# 과제 요구사항: "캡처/로그에는 명령어 입력과 출력 결과가 함께 포함되어야 한다"
run() {
  printf '$ %s\n' "$*"
  eval "$@"
  local rc=$?
  [ "$rc" -ne 0 ] && printf '(exit code: %d)\n' "$rc"
  printf '\n'
  return 0
}

section() {
  printf '\n===============================================================\n'
  printf '  %s\n' "$1"
  printf '===============================================================\n\n'
}

note() {
  printf '── %s\n\n' "$1"
}

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKER_DIR="$REPO_ROOT/docker"

# ── OS 차이 흡수 ────────────────────────────────────────────────────────
# 이 스크립트들은 Linux 와 macOS 양쪽에서 동작해야 한다.
# macOS 는 BSD 계열 도구를 쓰므로 옵션이 다른 것들이 있다.
case "$(uname -s)" in
  Darwin) IS_MACOS=1 ;;
  *)      IS_MACOS=0 ;;
esac

# 파일/디렉토리의 권한을 "숫자표기 기호표기 경로" 형식으로 출력한다.
#   GNU coreutils : stat -c "%a %A %n"
#   macOS (BSD)   : stat -f "%OLp %Sp %N"
# 같은 정보를 보여주지만 옵션 문자가 완전히 다르다.
perm() {
  if [ "$IS_MACOS" -eq 1 ]; then
    stat -f "%OLp %Sp %N" "$@"
  else
    stat -c "%a %A %n" "$@"
  fi
}

# Docker 가 실제로 쓸 수 있는 상태인지 먼저 확인한다.
# CLI 가 있어도 데몬이 안 떠 있으면 아무것도 못 하므로 둘을 나눠서 본다.
require_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    echo "[중단] docker 명령을 찾을 수 없습니다."
    echo "       macOS: OrbStack 또는 Docker Desktop 을 실행한 뒤 다시 시도하세요."
    return 1
  fi
  if ! docker info >/dev/null 2>&1; then
    echo "[중단] docker CLI 는 있지만 데몬에 연결할 수 없습니다."
    echo "       CLI 는 데몬에 명령을 전달하는 역할이라, 데몬이 없으면 동작하지 않습니다."
    echo "       OrbStack / Docker Desktop 앱이 실행 중인지 확인하세요."
    return 1
  fi
  return 0
}

# 실습용 컨테이너/볼륨을 지운다. 재실행 시 이름 충돌을 막기 위해 각 스크립트 시작에서 호출한다.
# 이름이 m1- 으로 시작하는 것만 건드리므로 다른 작업물에는 영향이 없다.
cleanup_m1() {
  local ids
  ids="$(docker ps -aq --filter 'name=^m1-' 2>/dev/null)"
  [ -n "$ids" ] && docker rm -f $ids >/dev/null 2>&1
  return 0
}

# 컨테이너가 실제로 응답할 때까지 기다린다.
# sleep 고정값은 느린 머신에서 깨지므로 조건 대기로 처리한다.
wait_for_http() {
  local url="$1" tries="${2:-30}" i
  for i in $(seq 1 "$tries"); do
    if curl -fsS "$url" >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "[경고] $url 이 ${tries}초 안에 응답하지 않았습니다."
  return 1
}

# docker compose (v2, 플러그인) / docker-compose (v1, 별도 바이너리) 자동 판별
compose_cmd() {
  if docker compose version >/dev/null 2>&1; then
    echo "docker compose"
  elif command -v docker-compose >/dev/null 2>&1; then
    echo "docker-compose"
  else
    echo ""
  fi
}
