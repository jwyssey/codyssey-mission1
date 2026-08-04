#!/usr/bin/env bash
# 공용 헬퍼 — 다른 스크립트들이 source 해서 쓴다.
# 단독 실행용이 아니다.

# 로그에 남는 절대경로에서 신원이 드러나는 부분을 지운다.
#
# macOS 홈 경로에는 OS 계정명이 들어간다(/Users/<계정명>). 이 저장소는 Public 이고,
# docker 는 바인드 마운트 경로·빌드 컨텍스트·compose config 를 전부 절대경로로 출력하므로
# 그냥 두면 계정명이 로그 곳곳에 박힌다. 03-git-config.sh 의 mask() 와 같은 방침이다.
# 실습이 어느 디렉토리를 대상으로 했는지는 ~ 로 줄여도 그대로 드러나므로 정보 손실이 없다.
#
# 저장소를 홈 밖에 클론하면 $HOME 치환만으로는 부족하다. 클론 위치는 사람마다 다르고
# 마운트 이름에 실명이 들어가는 경우도 있으므로(예: /data/<이름>-Mount/...),
# 홈 밖이면 저장소 경로를 <repo> 로 치환한다. 홈 안이면 ~ 치환만으로 이미 가려지므로
# 그대로 두어 기존 로그와 표기를 맞춘다.
mask_home() {
  if [ "${REPO_ROOT#$HOME/}" != "$REPO_ROOT" ]; then
    sed -e "s#$HOME#~#g"
  else
    sed -e "s#${REPO_ROOT}#<repo>#g" -e "s#$HOME#~#g"
  fi
}

# 명령 입력과 출력을 함께 남긴다.
# 과제 요구사항: "캡처/로그에는 명령어 입력과 출력 결과가 함께 포함되어야 한다"
run() {
  printf '$ %s\n' "$*" | mask_home
  # stderr 까지 합쳐서 마스킹한다. 에러 메시지에도 경로가 들어오기 때문이다.
  # 종료 코드는 파이프라인의 마지막(sed)이 아니라 실제 명령의 것을 봐야 하므로 PIPESTATUS 를 쓴다.
  eval "$@" 2>&1 | mask_home
  local rc=${PIPESTATUS[0]}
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

# 실습 컨테이너의 리소스 사용량만 출력한다.
#
# `docker stats` 에는 --filter 옵션이 없다. `docker ps` 에는 있어서 같을 것이라 생각하기 쉽지만,
# stats 는 대상 컨테이너를 인자로 직접 받는다 (docker 28.5 확인: unknown flag: --filter, exit 125).
# 게다가 인자를 주지 않으면 "실행 중인 전체"를 보여주므로, 같은 머신의 다른 프로젝트 컨테이너
# 이름이 그대로 로그에 남는다 — 이 저장소는 Public 이라 그것을 피해야 한다.
# 그래서 docker ps 로 대상을 먼저 추린 뒤 인자로 넘긴다.
#   $1: 컨테이너 이름 필터 (기본 '^m1-')
stats_m1() {
  local filter="${1:-^m1-}" ids
  ids="$(docker ps -q --filter "name=$filter" 2>/dev/null | tr '\n' ' ')"
  if [ -z "$ids" ]; then
    note "실행 중인 컨테이너($filter)가 없어 stats 를 건너뛴다."
    return 0
  fi
  run "docker stats --no-stream $ids"
}

# 컨테이너의 HEALTHCHECK 가 통과할 때까지 기다린다.
#
# Dockerfile 의 HEALTHCHECK 는 start-period(5초) 뒤 interval(10초) 마다 검사한다.
# 그래서 컨테이너를 띄운 직후에 조회하면 거의 항상 "starting" 이고, 로그에는
# 헬스체크가 동작한다는 증거가 남지 않는다. 조건 대기로 healthy 를 확인한 뒤 조회한다.
# (고정 sleep 을 쓰면 느린 머신에서 깨진다 — wait_for_http 와 같은 이유다)
wait_for_health() {
  local name="$1" tries="${2:-40}" i status=""
  for i in $(seq 1 "$tries"); do
    status="$(docker inspect "$name" --format '{{.State.Health.Status}}' 2>/dev/null)"
    case "$status" in
      healthy)   return 0 ;;
      unhealthy) echo "[경고] $name 이 unhealthy 상태다."; return 1 ;;
    esac
    sleep 1
  done
  echo "[경고] $name 이 ${tries}초 안에 healthy 가 되지 않았다. (마지막 상태: ${status:-확인 불가})"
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
