#!/usr/bin/env bash
# 비고정석(공용) 머신에서 이 저장소를 작업할 때의 초기 세팅
#
# 사용법:
#   git clone https://github.com/jwyssey/codyssey-mission1.git
#   cd codyssey-mission1
#   bash scripts/setup-workstation.sh
#
# 교육장 PC 는 비고정석이고 초기화되므로 매번 같은 세팅을 반복해야 한다.
# 그 반복을 스크립트로 고정해 둔 것이다.
#
# [중요] 이 스크립트는 --global 설정을 건드리지 않는다. 공용 머신의 전역 설정을
# 바꾸면 다음 사용자에게 남기 때문에, 모든 설정을 이 저장소 범위로만 적용한다.

set -u

GIT_NAME="jwyssey"
GIT_EMAIL="jwkim.careers@gmail.com"
CACHE_TIMEOUT=28800   # 8시간. 세션 동안만 유지되고 디스크에는 저장되지 않는다.

info()  { printf '  %s\n' "$1"; }
ok()    { printf '  [OK] %s\n' "$1"; }
warn()  { printf '  [!]  %s\n' "$1"; }
head2() { printf '\n── %s\n' "$1"; }

if [ ! -d .git ]; then
  echo "[중단] 저장소 루트에서 실행하세요. (.git 디렉토리가 보이지 않습니다)"
  exit 1
fi

echo "============================================================"
echo "  Codyssey 미션1 — 워크스테이션 초기 세팅"
echo "============================================================"

head2 "1. 커밋 작성자 설정 (이 저장소 한정)"
git config user.name  "$GIT_NAME"
git config user.email "$GIT_EMAIL"
ok "user.name  = $(git config user.name)"
ok "user.email = $(git config user.email)"
info "--global 이 아니라 저장소 로컬 설정이므로 이 머신의 다른 작업에는 영향이 없다."

head2 "2. 기본 브랜치 설정"
git config init.defaultBranch main
ok "init.defaultBranch = $(git config init.defaultBranch)"

head2 "3. 자격증명 저장 방식 (공용 머신 보안)"
# macOS 의 git 은 시스템 설정에 credential.helper=osxkeychain 이 들어 있어,
# 그냥 push 하면 토큰이 그 머신의 키체인에 영구 저장된다. 공용 머신에서는 위험하다.
# 아래 설정은 헬퍼 체인을 비우고 메모리 캐시만 쓰게 한다.
git config --unset-all credential.helper 2>/dev/null || true
git config --add credential.helper ''
git config --add credential.helper "cache --timeout=${CACHE_TIMEOUT}"
ok "credential.helper = 메모리 캐시 ${CACHE_TIMEOUT}초 (디스크에 저장하지 않음)"
info "push 시 Username: ${GIT_NAME} / Password: <Personal Access Token> 을 입력한다."
info "토큰은 화면에 표시되지 않는 것이 정상이다."

head2 "4. 원격 저장소 확인"
if git remote get-url origin >/dev/null 2>&1; then
  ok "origin = $(git remote get-url origin)"
else
  warn "origin 이 설정되어 있지 않다."
fi

head2 "5. Docker 사용 가능 여부"
if ! command -v docker >/dev/null 2>&1; then
  warn "docker 명령을 찾을 수 없다. OrbStack 또는 Docker Desktop 을 실행하세요."
elif ! docker info >/dev/null 2>&1; then
  warn "docker CLI 는 있으나 데몬에 연결할 수 없다. OrbStack/Docker Desktop 앱을 실행하세요."
else
  ok "docker $(docker --version | awk '{print $3}' | tr -d ,) — 데몬 연결 정상"
fi

head2 "6. 실습 스크립트 실행 권한"
chmod 755 scripts/*.sh 2>/dev/null || true
ok "scripts/*.sh 실행 권한 설정 완료"

head2 "7. (선택) Claude Code CLI"
# 여기서는 감지와 안내만 한다. 설치는 09-claude-setup.sh 에서 명시적으로 실행한다.
#
# 이 스크립트의 나머지 항목은 전부 저장소 범위 안에서만 동작하는데, Claude Code 는
# $HOME 에 설치되고 로그인 토큰이 로그인 키체인에 영구 저장된다. 3번 항목에서
# git 자격증명을 일부러 디스크에 남기지 않게 해놓고 여기서 토큰을 남기면 앞뒤가 안 맞는다.
# 그래서 "초기 세팅에 자동으로 딸려오는 것" 이 아니라 별도 선택 항목으로 분리했다.
if command -v claude >/dev/null 2>&1 || [ -x "$HOME/.local/bin/claude" ]; then
  ok "claude 설치됨 — 상태 확인: bash scripts/09-claude-setup.sh status"
else
  info "미설치. 필요하면: bash scripts/09-claude-setup.sh"
  info "미션1 평가 항목은 아니다. 실행하지 않아도 01~08 재현에는 영향이 없다."
fi

cat <<EOF

============================================================
  세팅 완료
============================================================

  실습 실행 순서:
      bash scripts/04-docker-check.sh        2>&1 | tee logs/04-docker-check.log
      bash scripts/05-docker-containers.sh   2>&1 | tee logs/05-docker-containers.log
      bash scripts/06-docker-build-run.sh    2>&1 | tee logs/06-docker-build-run.log
      bash scripts/07-docker-mount-volume.sh 2>&1 | tee logs/07-docker-mount-volume.log
      bash scripts/08-docker-compose.sh      2>&1 | tee logs/08-docker-compose.log

  선택 (평가 항목 아님):
      bash scripts/09-claude-setup.sh        # Claude Code CLI 설치 / 인증

  ⚠️  퇴실 전 정리 (공용 머신이므로 반드시)
      git credential-cache exit                      # 메모리에 있는 토큰 파기
      docker rm -f \$(docker ps -aq --filter 'name=^m1-') 2>/dev/null
      docker compose -f docker/docker-compose.yml down 2>/dev/null
      bash scripts/09-claude-setup.sh cleanup --purge  # 09 를 실행했다면 (토큰·기록·설치본 제거)
      cd .. && rm -rf codyssey-mission1              # 작업 폴더 삭제
      security find-internet-password -s github.com  # (macOS) 키체인에 남은 것 확인

EOF
