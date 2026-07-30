#!/usr/bin/env bash
# 미션1 — 퇴실 정리 (setup-workstation.sh 의 반대 동작)
#
# 사용법:
#   bash scripts/exit.sh                 # 정리 계획을 보여주고 확인받은 뒤 실행
#   bash scripts/exit.sh status          # 이 머신에 남아 있는 것만 점검 (아무것도 바꾸지 않음)
#   bash scripts/exit.sh --dry-run       # 실행할 명령만 출력 (아무것도 바꾸지 않음)
#   bash scripts/exit.sh --yes           # 확인 질문 없이 진행 (비대화형)
#   bash scripts/exit.sh --all --yes     # 작업 폴더·베이스 이미지까지 전부 제거
#
# 세부 옵션:
#   --remove-repo    작업 폴더까지 삭제 (커밋·푸시가 끝났을 때만 동작한다)
#   --purge-images   실습에 쓴 베이스 이미지(hello-world/ubuntu/nginx/redis)까지 삭제
#   --keep-claude    Claude Code 정리를 건너뛴다
#   --keep-ssh-key   미션용 SSH 개인키 삭제를 건너뛴다
#   --all            = --remove-repo --purge-images
#
# ── 왜 스크립트로 만드는가 ──────────────────────────────────────────────
# 교육장 PC 는 비고정석이다. 다음 사용자가 같은 계정으로 그 머신을 쓰기 때문에,
# 내가 남긴 것이 그대로 넘어간다. 특히 넘어가면 안 되는 것:
#
#   1. Git 자격증명(PAT)      — 메모리 캐시라도 8시간은 살아 있다. 그 사이에 내 계정으로 push 가 된다.
#   2. Claude Code 로그인 토큰 — macOS 로그인 키체인에 "영구" 저장된다. 재부팅해도 남는다.
#   3. SSH 개인키             — 파일로 남으면 그 자체가 내 GitHub 계정 접근 권한이다.
#   4. 대화 기록 / 실습 파일 / 컨테이너 / 이미지.
#
# 퇴실 절차를 기억에 의존하면 반드시 하나씩 빠뜨린다. 그래서 항목과 순서를 스크립트에 박아둔다.
# setup-workstation.sh 가 "들어올 때" 를 고정한 것이라면, 이 스크립트는 "나갈 때" 를 고정한다.
#
# ── 순서에 의미가 있다 ──────────────────────────────────────────────────
# git 상태 점검을 가장 먼저 한다. 미푸시 커밋이 남아 있는데 자격증명부터 파기하면,
# push 하려고 토큰을 다시 꺼내 입력해야 한다. 그래서 자격증명 파기는 뒤로 미룬다.
# 작업 폴더 삭제는 되돌릴 수 없으므로 언제나 마지막이다.
#
# ── 삭제 대상을 고르는 기준 ─────────────────────────────────────────────
# "이 저장소의 스크립트가 만든 것" 만 지운다. 같은 머신에서 돌고 있을 수 있는 다른 작업물
# (m1- 접두어가 아닌 컨테이너, 다른 계정의 키체인 항목 등)은 건드리지 않는다.
# 우리가 만들지 않았을 수 있는 것(github.com 키체인 항목, ~/.git-credentials)은
# 계정명이 일치할 때만 지우고, 그 외에는 삭제 명령만 안내한다.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# REPO_ROOT / DOCKER_DIR / IS_MACOS / compose_cmd 를 재사용한다.
source "$SCRIPT_DIR/_common.sh"

# setup-workstation.sh / 02-permissions.sh 와 같은 값을 써야 한다.
# 여기서만 바꾸면 정리 대상이 어긋나므로 주석으로 출처를 남긴다.
GIT_NAME="jwyssey"                       # setup-workstation.sh 의 GIT_NAME
TEST_USER="codyssey_test"                # 02-permissions.sh 의 TEST_USER (root 실행 시 생성)
SSH_KEY="$HOME/.ssh/id_ed25519_jwyssey"  # README 보너스 항목에서 만든 미션 전용 키
BUILT_IMAGE="codyssey-web"               # 06 에서 build 한 이미지
BASE_IMAGES="hello-world:latest ubuntu:22.04 nginx:1.27-alpine redis:7-alpine"

info()  { printf '  %s\n' "$1"; }
ok()    { printf '  [OK] %s\n' "$1"; }
warn()  { printf '  [!]  %s\n' "$1"; }
head2() { printf '\n── %s\n' "$1"; }

# ── 인자 파싱 ───────────────────────────────────────────────────────────
ACTION="cleanup"
ASSUME_YES=0
DRY_RUN=0
REMOVE_REPO=0
PURGE_IMAGES=0
KEEP_CLAUDE=0
KEEP_SSH_KEY=0

for arg in "$@"; do
  case "$arg" in
    status)          ACTION="status" ;;
    --yes|-y)        ASSUME_YES=1 ;;
    --dry-run|-n)    DRY_RUN=1 ;;
    --remove-repo)   REMOVE_REPO=1 ;;
    --purge-images)  PURGE_IMAGES=1 ;;
    --keep-claude)   KEEP_CLAUDE=1 ;;
    --keep-ssh-key)  KEEP_SSH_KEY=1 ;;
    --all)           REMOVE_REPO=1; PURGE_IMAGES=1 ;;
    -h|--help)
      sed -n '4,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *)
      echo "[중단] 알 수 없는 인자: $arg"
      echo "       사용법은 bash scripts/exit.sh --help"
      exit 1 ;;
  esac
done

# 실제 변경은 전부 이 함수를 통해서만 한다.
# --dry-run 이 정말 아무것도 바꾸지 않는다는 것을 함수 하나로 보장하기 위한 것이다.
# 군데군데 if DRY_RUN 을 흩뿌리면 나중에 한 곳을 빠뜨린다.
apply() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '  [dry-run] %s\n' "$*"
    return 0
  fi
  eval "$@"
}

# 변경을 실행한 뒤의 결과 보고. --dry-run 에서는 실제로 하지 않았으므로 표기를 구분한다.
# [OK] 로 통일해 버리면 dry-run 출력이 "이미 지웠다" 처럼 읽힌다.
applied() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '  [예정] %s\n' "$1"
  else
    printf '  [OK] %s\n' "$1"
  fi
}

# 확인 질문. 기본값은 항상 "아니오" 다 — 되돌릴 수 없는 삭제를 엔터 연타로 실행시키면 안 된다.
confirm() {
  local prompt="$1" reply
  [ "$ASSUME_YES" -eq 1 ] && { info "(--yes 지정됨: $prompt → 진행)"; return 0; }
  if [ ! -t 0 ]; then
    warn "대화형 터미널이 아니라 확인을 받을 수 없다. 중단한다. (--yes 로 강제 가능)"
    return 1
  fi
  printf '  %s [y/N] ' "$prompt"
  read -r reply
  case "$reply" in [yY]|[yY][eE][sS]) return 0 ;; *) return 1 ;; esac
}

docker_available() {
  command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1
}

claude_traces_exist() {
  local p
  for p in "$HOME/.claude" "$HOME/.claude.json" "$HOME/.local/share/claude" "$HOME/.local/bin/claude"; do
    [ -e "$p" ] && return 0
  done
  if [ "$IS_MACOS" -eq 1 ] && security find-generic-password -s "Claude Code-credentials" >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

# ── 0. git 상태 점검 ────────────────────────────────────────────────────
# 정리보다 먼저 한다. 아직 원격에 없는 작업물이 있으면 그것부터 살려야 한다.
# 결과를 GIT_UNSAFE 에 남겨서, 작업 폴더 삭제 여부를 판단할 때 다시 쓴다.
GIT_UNSAFE=0
check_git_state() {
  head2 "0. 작업물 점검 (지우기 전에 원격에 올라갔는지 먼저 본다)"

  if [ ! -d "$REPO_ROOT/.git" ]; then
    warn "git 저장소가 아니다. 작업물 점검을 할 수 없다: $REPO_ROOT"
    GIT_UNSAFE=1
    return 0
  fi

  # 이 스크립트 자신의 로그(logs/exit.log)는 예외로 둔다.
  # `bash scripts/exit.sh 2>&1 | tee logs/exit.log` 가 정상 사용법인데,
  # tee 가 파일을 만드는 순간 저장소가 dirty 가 되어 매번 자기 자신 때문에 막히게 된다.
  local dirty ahead upstream stashes
  dirty="$(git -C "$REPO_ROOT" status --porcelain 2>/dev/null | grep -v ' logs/exit\.log$')"
  if [ -n "$dirty" ]; then
    warn "커밋되지 않은 변경이 있다:"
    printf '%s\n' "$dirty" | sed 's/^/       /'
    GIT_UNSAFE=1
  else
    ok "커밋되지 않은 변경 없음"
  fi

  upstream="$(git -C "$REPO_ROOT" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
  if [ -n "$upstream" ]; then
    ahead="$(git -C "$REPO_ROOT" rev-list --count "$upstream..HEAD" 2>/dev/null || echo 0)"
    if [ "$ahead" -gt 0 ]; then
      warn "원격($upstream)에 아직 없는 커밋 ${ahead}개가 있다:"
      git -C "$REPO_ROOT" log --oneline "$upstream..HEAD" 2>/dev/null | sed 's/^/       /'
      GIT_UNSAFE=1
    else
      ok "원격($upstream)과 동일 — 푸시 완료"
    fi
  else
    warn "원격 추적 브랜치가 없어 푸시 여부를 확인할 수 없다."
    GIT_UNSAFE=1
  fi

  # stash 는 push 대상이 아니라서 폴더를 지우면 그대로 사라진다. 눈에 잘 안 띄므로 따로 본다.
  stashes="$(git -C "$REPO_ROOT" stash list 2>/dev/null)"
  if [ -n "$stashes" ]; then
    warn "stash 가 남아 있다 (폴더를 지우면 함께 사라진다):"
    printf '%s\n' "$stashes" | sed 's/^/       /'
    GIT_UNSAFE=1
  fi

  if [ "$GIT_UNSAFE" -eq 1 ]; then
    echo
    warn "→ 작업 폴더 삭제(--remove-repo)는 이 상태에서 실행되지 않는다."
    warn "   먼저 정리하라:  git add -A && git commit -m \"...\" && git push"
    warn "   나머지 정리 항목(컨테이너·토큰·기록)은 그대로 진행할 수 있다."
  fi
  return 0
}

# ── 현재 남아 있는 것 ───────────────────────────────────────────────────
# 정리 전(계획)과 정리 후(잔여 확인)에 같은 함수를 쓴다.
# 같은 기준으로 두 번 찍어야 "정말 지워졌는지" 를 눈으로 비교할 수 있다.
show_leftovers() {
  local found_any=0 v

  head2 "Docker 실습 자원"
  if docker_available; then
    for v in "컨테이너|$(docker ps -a --filter 'name=^m1-' --format '{{.Names}} ({{.Status}})' 2>/dev/null)" \
             "볼륨|$(docker volume ls --filter 'name=m1-' --format '{{.Name}}' 2>/dev/null)" \
             "빌드 이미지|$(docker images "$BUILT_IMAGE" --format '{{.Repository}}:{{.Tag}}' 2>/dev/null)" \
             "네트워크|$(docker network ls --filter 'name=docker_default' --format '{{.Name}}' 2>/dev/null)"; do
      local label="${v%%|*}" value="${v#*|}"
      if [ -n "$value" ]; then
        printf '%s\n' "$value" | sed "s/^/       ${label}: /"
        found_any=1
      fi
    done
    [ "$found_any" -eq 0 ] && info "없음"
  else
    info "docker 를 쓸 수 없어 점검을 건너뛴다 (미설치이거나 데몬이 꺼져 있다)."
  fi

  head2 "이 머신에 남는 파일"
  local file_found=0
  for v in "$HOME/codyssey/practice" "/tmp/codyssey/permission-practice" "$SSH_KEY" "$SSH_KEY.pub" \
           "$HOME/.claude" "$HOME/.claude.json" "$HOME/.local/share/claude" "$HOME/.local/bin/claude" \
           "$HOME/.git-credentials"; do
    if [ -e "$v" ]; then
      info "존재: ${v/#$HOME/~}"
      file_found=1
    fi
  done
  [ "$file_found" -eq 0 ] && info "없음"

  head2 "자격증명"
  local cred_found=0
  # 메모리 캐시 데몬이 살아 있으면 소켓 파일이 남아 있다. 소켓이 있으면 토큰도 아직 메모리에 있다.
  if [ -S "${XDG_CACHE_HOME:-$HOME/.cache}/git/credential/socket" ]; then
    info "존재: git credential-cache 데몬 (토큰이 아직 메모리에 있다)"
    cred_found=1
  fi
  if [ "$IS_MACOS" -eq 1 ]; then
    if security find-internet-password -s github.com >/dev/null 2>&1; then
      info "존재: 로그인 키체인의 github.com 항목"
      cred_found=1
    fi
    if security find-generic-password -s "Claude Code-credentials" >/dev/null 2>&1; then
      info "존재: 로그인 키체인의 \"Claude Code-credentials\" 항목"
      cred_found=1
    fi
  fi
  [ "$cred_found" -eq 0 ] && info "없음"

  if [ "$IS_MACOS" -eq 0 ] && id "$TEST_USER" >/dev/null 2>&1; then
    head2 "실습용 사용자"
    info "존재: $TEST_USER (02-permissions.sh 를 root 로 실행하면 생성된다)"
  fi
  return 0
}

# ── 1. Docker ───────────────────────────────────────────────────────────
step_docker() {
  head2 "1. Docker 실습 자원 정리"
  if ! docker_available; then
    info "docker 를 쓸 수 없다 (미설치이거나 데몬이 꺼져 있다). 이 단계를 건너뛴다."
    info "데몬이 꺼져 있으면 컨테이너도 돌지 않으므로 즉각적인 노출은 없다."
    info "다음에 데몬을 켠 뒤 이 스크립트를 다시 실행하면 정리된다."
    return 0
  fi

  # compose 부터 내린다. compose 서비스에는 restart: unless-stopped 가 걸려 있어서,
  # 개별 컨테이너만 stop 하면 데몬이 재시작될 때 되살아난다. down 은 컨테이너와
  # 함께 compose 가 만든 네트워크까지 정리한다.
  local dc; dc="$(compose_cmd)"
  if [ -n "$dc" ] && [ -f "$DOCKER_DIR/docker-compose.yml" ]; then
    # 08 은 docker/ 안에서 실행하므로 프로젝트 이름이 "docker" 다.
    # 같은 위치에서 내려야 같은 프로젝트를 찾는다.
    apply "(cd '$DOCKER_DIR' && $dc down --remove-orphans) >/dev/null 2>&1"
    applied "compose 서비스 down (m1-compose-web / m1-compose-cache / docker_default 네트워크)"
  fi

  local ids
  ids="$(docker ps -aq --filter 'name=^m1-' 2>/dev/null)"
  if [ -n "$ids" ]; then
    # 이름이 m1- 로 시작하는 것만 지운다. 같은 머신에서 돌고 있는 다른 작업물은 건드리지 않는다.
    apply "docker rm -f $(echo $ids | tr '\n' ' ') >/dev/null 2>&1"
    applied "m1- 컨테이너 삭제 ($(printf '%s\n' "$ids" | wc -l | tr -d ' ')개)"
  else
    info "삭제할 m1- 컨테이너 없음"
  fi

  local vols
  vols="$(docker volume ls -q --filter 'name=m1-' 2>/dev/null)"
  if [ -n "$vols" ]; then
    apply "docker volume rm -f $(echo $vols | tr '\n' ' ') >/dev/null 2>&1"
    applied "m1- 볼륨 삭제 ($(printf '%s\n' "$vols" | tr '\n' ' '))"
    info "볼륨은 컨테이너를 지워도 남는다 — 그게 볼륨의 존재 이유이므로 따로 지워야 한다."
  else
    info "삭제할 m1- 볼륨 없음"
  fi

  if [ -n "$(docker images -q "$BUILT_IMAGE" 2>/dev/null)" ]; then
    apply "docker rmi -f \$(docker images -q '$BUILT_IMAGE') >/dev/null 2>&1"
    applied "빌드 이미지 삭제 ($BUILT_IMAGE)"
  else
    info "삭제할 빌드 이미지 없음"
  fi

  # 베이스 이미지는 기본적으로 남긴다. 우리가 만든 것이 아니고, 같은 머신의 다른 사람이
  # 쓰고 있을 수 있다. 반대로 교육장 PC 를 깨끗이 비우려면 --purge-images 를 준다.
  if [ "$PURGE_IMAGES" -eq 1 ]; then
    local img
    for img in $BASE_IMAGES; do
      if [ -n "$(docker images -q "$img" 2>/dev/null)" ]; then
        # 다른 컨테이너가 쓰고 있으면 docker 가 알아서 거부한다. 실패해도 정리를 계속한다.
        if apply "docker rmi '$img' >/dev/null 2>&1"; then
          applied "베이스 이미지 삭제: $img"
        else
          warn "베이스 이미지 삭제 실패(사용 중일 수 있다): $img"
        fi
      fi
    done
  else
    info "베이스 이미지(hello-world/ubuntu/nginx/redis)는 남긴다. 함께 지우려면 --purge-images"
  fi
  return 0
}

# ── 2. 실습 샌드박스 ────────────────────────────────────────────────────
step_sandbox() {
  head2 "2. 실습 파일 정리"
  # 01 이 만드는 $HOME/codyssey/practice, 02 가 만드는 /tmp/codyssey/permission-practice 만 지운다.
  #
  # [주의] 부모 디렉토리($HOME/codyssey)를 통째로 지우면 안 된다.
  # macOS 기본 파일시스템(APFS)은 대소문자를 구분하지 않아서, 저장소를 ~/Codyssey/ 아래에
  # 클론해 두면 $HOME/codyssey 가 그 디렉토리로 해석된다. 즉 rm -rf "$HOME/codyssey" 는
  # 실습 샌드박스가 아니라 저장소가 들어 있는 폴더를 지운다.
  # 그래서 스크립트가 실제로 만든 하위 디렉토리만 정확히 지정하고,
  # 부모는 비어 있을 때만 rmdir 로 정리한다. (아래 두 번째 루프)
  local d removed=0
  for d in "$HOME/codyssey/practice" "/tmp/codyssey/permission-practice"; do
    if [ -e "$d" ]; then
      apply "rm -rf '$d'"
      applied "삭제: ${d/#$HOME/~}"
      removed=1
    fi
  done
  [ "$removed" -eq 0 ] && info "삭제할 실습 파일 없음"

  # 실습용으로 만든 부모 디렉토리가 비었으면 함께 정리한다.
  # rmdir 의 실패에 기대지 않고 비었는지 직접 확인한다 — 그래야 --dry-run 출력도 사실과 맞는다.
  for d in "$HOME/codyssey" "/tmp/codyssey"; do
    [ -d "$d" ] || continue
    if [ -z "$(ls -A "$d" 2>/dev/null)" ]; then
      apply "rmdir '$d'"
      applied "빈 디렉토리 삭제: ${d/#$HOME/~}"
    else
      info "남김: ${d/#$HOME/~} (비어 있지 않다 — 실습 외의 파일이 들어 있다)"
    fi
  done
  return 0
}

# ── 3. Claude Code ──────────────────────────────────────────────────────
step_claude() {
  head2 "3. Claude Code 정리"
  if [ "$KEEP_CLAUDE" -eq 1 ]; then
    info "--keep-claude 지정됨: 건너뛴다."
    return 0
  fi
  if ! claude_traces_exist; then
    info "정리할 것이 없다 (설치·로그인 흔적 없음)."
    return 0
  fi
  if [ ! -f "$SCRIPT_DIR/09-claude-setup.sh" ]; then
    warn "09-claude-setup.sh 가 없어 정리할 수 없다. 수동으로:"
    warn "  claude auth logout && rm -rf ~/.claude ~/.claude.json ~/.local/share/claude ~/.local/bin/claude"
    return 1
  fi
  # 정리 로직을 여기에 다시 쓰지 않는다. 09 가 로그아웃·키체인 확인까지 이미 담당하므로
  # 그쪽에 위임한다. 두 곳에 같은 삭제 경로가 생기면 한쪽만 고쳐놓고 잊게 된다.
  # --yes: 이 스크립트가 앞에서 이미 확인을 받았으므로 같은 질문을 두 번 하지 않는다.
  info "09-claude-setup.sh cleanup --purge 에 위임한다 (로그아웃 + 기록/설정/설치본 제거)"
  echo
  apply "bash '$SCRIPT_DIR/09-claude-setup.sh' cleanup --purge --yes"
  return 0
}

# ── 4. SSH 키 ───────────────────────────────────────────────────────────
step_ssh() {
  head2 "4. SSH 개인키 정리"
  if [ "$KEEP_SSH_KEY" -eq 1 ]; then
    info "--keep-ssh-key 지정됨: 건너뛴다."
    return 0
  fi
  if [ ! -e "$SSH_KEY" ] && [ ! -e "$SSH_KEY.pub" ]; then
    info "미션 전용 키가 없다 (HTTPS+토큰으로만 작업했거나 이미 지웠다)."
    return 0
  fi

  # 이 키는 README 보너스 항목에서 이 미션 전용으로 만든 것이다(이름에 용도가 박혀 있다).
  # 공용 머신에 개인키를 남기는 것은 토큰을 남기는 것보다 나쁘다 — 만료가 없기 때문이다.
  local f
  for f in "$SSH_KEY" "$SSH_KEY.pub"; do
    if [ -e "$f" ]; then
      apply "rm -f '$f'"
      applied "삭제: ${f/#$HOME/~}"
    fi
  done

  # known_hosts 에 남은 github.com 항목도 접속 이력이다. 해당 줄만 지운다.
  # ssh-keygen -R 은 원본을 known_hosts.old 로 백업하므로 그 백업까지 지워야 의미가 있다.
  if [ -f "$HOME/.ssh/known_hosts" ] && ssh-keygen -F github.com >/dev/null 2>&1; then
    apply "ssh-keygen -R github.com >/dev/null 2>&1"
    apply "rm -f '$HOME/.ssh/known_hosts.old'"
    applied "known_hosts 의 github.com 항목 제거"
  fi

  warn "GitHub 에 등록된 공개키는 웹에서 직접 지워야 한다 (스크립트로는 불가):"
  warn "  https://github.com/settings/keys → 해당 키 Delete"
  info "개인키를 지웠으므로 그 항목은 이미 쓸 수 없는 상태다. 그래도 목록에서 지우는 것이 맞다."
  return 0
}

# ── 5. Git 자격증명 ─────────────────────────────────────────────────────
# 이 단계가 뒤에 있는 이유: 앞 단계에서 push 가 필요할 수 있기 때문이다.
step_git_credentials() {
  head2 "5. Git 자격증명 파기"

  # setup-workstation.sh 가 설정한 메모리 캐시 데몬을 종료한다.
  # 8시간 타임아웃이라 그냥 두면 다음 사용자의 세션에서도 내 토큰이 살아 있을 수 있다.
  apply "git -C '$REPO_ROOT' credential-cache exit >/dev/null 2>&1 || true"
  applied "credential-cache 데몬 종료 (메모리에 있던 토큰 파기)"

  # 평문 저장 파일. 우리는 만들지 않지만, helper=store 로 한 번 push 했으면 남는다.
  # 내 계정이 들어 있을 때만 지운다 — 다른 사용자의 것을 지울 근거는 없다.
  if [ -f "$HOME/.git-credentials" ]; then
    if grep -q "$GIT_NAME" "$HOME/.git-credentials" 2>/dev/null; then
      apply "rm -f '$HOME/.git-credentials'"
      applied "삭제: ~/.git-credentials (내 계정 토큰이 평문으로 들어 있었다)"
    else
      warn "~/.git-credentials 가 있지만 내 계정이 아니다. 건드리지 않는다."
      warn "  내용 확인 후 필요하면: rm -f ~/.git-credentials"
    fi
  else
    info "~/.git-credentials 없음 (평문 저장된 토큰 없음)"
  fi

  if [ "$IS_MACOS" -eq 1 ]; then
    # macOS git 은 시스템 설정에 credential.helper=osxkeychain 이 들어 있다.
    # setup 전에 push 한 적이 있으면 그때 토큰이 키체인에 들어갔을 수 있다.
    if security find-internet-password -s github.com -a "$GIT_NAME" >/dev/null 2>&1; then
      apply "security delete-internet-password -s github.com -a '$GIT_NAME' >/dev/null 2>&1"
      applied "키체인에서 github.com / $GIT_NAME 항목 삭제"
    elif security find-internet-password -s github.com >/dev/null 2>&1; then
      warn "키체인에 github.com 항목이 있지만 내 계정($GIT_NAME)이 아니다. 건드리지 않는다."
      warn "  확인: security find-internet-password -s github.com"
    else
      info "키체인에 github.com 항목 없음"
    fi
  fi

  warn "토큰(PAT) 자체는 GitHub 서버에 남아 있다. 유출이 의심되면 폐기하라:"
  warn "  https://github.com/settings/tokens → Delete"
  return 0
}

# ── 6. 실습용 사용자 (Linux + root) ─────────────────────────────────────
step_test_user() {
  # 02-permissions.sh 를 root 로 실행했을 때만 만들어진다. macOS 에선 해당 없음.
  [ "$IS_MACOS" -eq 1 ] && return 0
  id "$TEST_USER" >/dev/null 2>&1 || return 0

  head2 "6. 실습용 사용자 정리"
  if [ "$(id -u)" -ne 0 ]; then
    warn "$TEST_USER 가 남아 있지만 root 가 아니라 지울 수 없다."
    warn "  sudo userdel -r $TEST_USER"
    return 0
  fi
  apply "userdel -r '$TEST_USER' >/dev/null 2>&1"
  applied "사용자 삭제: $TEST_USER (홈 디렉토리 포함)"
  return 0
}

# ── 7. 작업 폴더 삭제 ───────────────────────────────────────────────────
# 반드시 마지막이다. 이 스크립트 자신이 들어 있는 디렉토리를 지우기 때문이다.
step_remove_repo() {
  head2 "7. 작업 폴더 삭제"
  if [ "$REMOVE_REPO" -eq 0 ]; then
    info "남긴다. 함께 지우려면 --remove-repo (또는 --all)"
    info "수동: cd .. && rm -rf $(basename "$REPO_ROOT")"
    return 0
  fi
  if [ "$GIT_UNSAFE" -eq 1 ]; then
    warn "0번 점검에서 원격에 없는 작업물이 발견되어 삭제하지 않는다."
    warn "push 를 끝낸 뒤 다시 실행하라. (정리의 다른 항목은 이미 끝났다)"
    return 1
  fi
  # 대상이 정말 이 저장소인지 확인한다. rm -rf 앞에서는 과할 정도로 확인하는 게 맞다.
  if [ ! -d "$REPO_ROOT/.git" ] || [ ! -f "$REPO_ROOT/scripts/exit.sh" ]; then
    warn "이 저장소로 보이지 않아 삭제하지 않는다: $REPO_ROOT"
    return 1
  fi
  case "$REPO_ROOT" in
    "$HOME"|/|""|/Users|/home) warn "삭제하면 안 되는 경로다: $REPO_ROOT"; return 1 ;;
  esac

  info "삭제 대상: $REPO_ROOT"
  if ! confirm "작업 폴더를 삭제할까? (되돌릴 수 없다)"; then
    info "작업 폴더는 남긴다."
    return 0
  fi

  # 지워질 디렉토리 안에서 지우지 않도록 먼저 빠져나온다.
  cd "$HOME" || { warn "홈으로 이동하지 못해 삭제를 중단한다."; return 1; }
  echo
  echo "  작업 폴더를 삭제한다. 현재 셸의 위치가 사라지므로,"
  echo "  이 스크립트가 끝나면 'cd ~' 를 실행하거나 새 터미널을 열어라."
  echo
  apply "rm -rf '$REPO_ROOT'"
  applied "삭제 완료: $REPO_ROOT"
  # 클론을 담기 위해 만든 상위 폴더가 비었을 수 있다. 우리가 만든 것인지 알 수 없으므로
  # 지우지 않고 알려만 준다.
  local parent; parent="$(dirname "$REPO_ROOT")"
  if [ -d "$parent" ] && [ -z "$(ls -A "$parent" 2>/dev/null)" ]; then
    info "상위 폴더가 비었다. 필요하면 직접: rmdir '$parent'"
  fi
  return 0
}

# ── 사람이 직접 해야 하는 것 ────────────────────────────────────────────
# 스크립트가 할 수 없는 항목을 마지막에 모아 보여준다.
# "스크립트를 돌렸으니 끝났다" 고 착각하는 것이 가장 위험하다.
show_manual_todo() {
  cat <<'EOF'

============================================================
  스크립트가 할 수 없는 것 — 직접 확인하라
============================================================

  1. 브라우저 세션
       GitHub / Claude 웹 로그인이 남아 있다. 각각 로그아웃하거나 브라우저 프로필을 삭제하라.
       (다음부터는 공용 PC 에서 시크릿 창을 쓰는 편이 낫다)

  2. GitHub 에 등록한 자격증명
       SSH 공개키:  https://github.com/settings/keys
       PAT:         https://github.com/settings/tokens
       로컬에서 지워도 서버 쪽 등록은 그대로 남는다.

  3. Docker Desktop / OrbStack 로그인
       Docker Hub 계정으로 로그인했다면: docker logout

  4. 다운로드 폴더 / 휴지통
       설치 파일이나 캡처 이미지가 남아 있을 수 있다.

EOF
}

# ── 실행 ────────────────────────────────────────────────────────────────
if [ "$ACTION" = "status" ]; then
  echo "============================================================"
  echo "  퇴실 점검 — 이 머신에 남아 있는 것 (아무것도 바꾸지 않는다)"
  echo "============================================================"
  check_git_state
  show_leftovers
  echo
  info "정리하려면: bash scripts/exit.sh          (확인 후 실행)"
  info "미리 보려면: bash scripts/exit.sh --dry-run"
  exit 0
fi

echo "============================================================"
echo "  Codyssey 미션1 — 퇴실 정리"
[ "$DRY_RUN" -eq 1 ] && echo "  [dry-run] 실행할 명령만 출력한다. 아무것도 바꾸지 않는다."
echo "============================================================"

check_git_state

echo
echo "── 정리 계획"
info "1. Docker  : m1- 컨테이너/볼륨, compose 서비스, 빌드 이미지($BUILT_IMAGE)"
[ "$PURGE_IMAGES" -eq 1 ] && info "             + 베이스 이미지($BASE_IMAGES)"
info "2. 실습파일: ~/codyssey/practice, /tmp/codyssey/permission-practice"
if [ "$KEEP_CLAUDE" -eq 1 ]; then
  info "3. Claude  : 건너뜀 (--keep-claude)"
else
  info "3. Claude  : 로그아웃 + ~/.claude, ~/.claude.json, 설치본 삭제"
  warn "             ~/.claude 에는 이 머신의 모든 대화 기록과 설정이 들어 있다."
  warn "             개인 머신에서 실행하면 그것까지 사라진다 (--keep-claude 로 제외 가능)."
fi
if [ "$KEEP_SSH_KEY" -eq 1 ]; then
  info "4. SSH     : 건너뜀 (--keep-ssh-key)"
else
  info "4. SSH     : ${SSH_KEY/#$HOME/~} 개인키/공개키, known_hosts 의 github.com 항목"
fi
info "5. 자격증명: credential-cache 종료, 평문/키체인 토큰(내 계정 항목만)"
if [ "$IS_MACOS" -eq 0 ] && id "$TEST_USER" >/dev/null 2>&1; then
  info "6. 사용자  : $TEST_USER 삭제 (02 를 root 로 실행했을 때 생긴 실습용 계정)"
fi
if [ "$REMOVE_REPO" -eq 1 ]; then
  info "7. 작업폴더: $REPO_ROOT 삭제"
else
  info "7. 작업폴더: 남김 (--remove-repo 로 삭제)"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  echo
  if ! confirm "위 항목을 정리할까?"; then
    echo
    info "취소했다. 아무것도 바꾸지 않았다."
    info "무엇이 남아 있는지만 보려면: bash scripts/exit.sh status"
    exit 0
  fi
fi

step_docker
step_sandbox
step_claude
step_ssh
step_git_credentials
step_test_user

echo
echo "============================================================"
echo "  정리 후 잔여 확인"
echo "============================================================"
show_leftovers

show_manual_todo

# 작업 폴더 삭제는 이 스크립트 자신을 지우는 동작이므로 항상 맨 마지막에 둔다.
step_remove_repo
REPO_RC=$?

echo
if [ "$REMOVE_REPO" -eq 1 ] && [ "$REPO_RC" -ne 0 ]; then
  # "완료" 라고 찍어놓고 실제로는 폴더가 남아 있으면 그게 가장 나쁜 결과다.
  warn "퇴실 정리 완료 — 단, 작업 폴더는 남아 있다 (위 7번 사유 참고)"
else
  ok "퇴실 정리 완료"
fi
