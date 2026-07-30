#!/usr/bin/env bash
# 미션1 (선택) — Claude Code CLI 설치 / 인증 / 퇴실 정리
#
# 사용법:
#   bash scripts/09-claude-setup.sh                  # 설치 + 인증 상태 확인
#   bash scripts/09-claude-setup.sh status           # 상태만 확인 (아무것도 바꾸지 않음)
#   bash scripts/09-claude-setup.sh cleanup          # 퇴실 정리: 로그아웃 + 설정/대화기록 삭제
#   bash scripts/09-claude-setup.sh cleanup --purge  # 위 + 설치본까지 제거
#   (--yes 를 붙이면 확인 질문을 건너뛴다. 비대화형 실행용)
#
# ── 과제 범위 안내 ──────────────────────────────────────────────────────
# 미션1 요구사항(터미널 / 권한 / Git / Docker)에 포함된 항목이 아니다.
# 개발 보조 도구 세팅이므로 평가 대상 스크립트(01~08)와 분리해 두었다.
# 이 스크립트를 실행하지 않아도 미션 재현에는 아무 영향이 없다.
#
# ── 다른 스크립트와 다른 점 (반드시 읽을 것) ────────────────────────────
# 01~08 과 setup-workstation.sh 는 "저장소 범위 밖을 건드리지 않는다" 는 원칙으로 만들었다.
# 이 스크립트만 예외다. Claude Code 는 성격상 그 원칙을 지킬 수 없다:
#
#   1. 설치 위치가 $HOME/.local 이다. 저장소 안으로 가둘 수 없다.
#   2. 로그인 토큰이 macOS 로그인 키체인("Claude Code-credentials")에 영구 저장된다.
#      git 의 credential.helper=osxkeychain 을 일부러 꺼둔 것과 정확히 같은 문제다.
#   3. 대화 기록과 설정이 ~/.claude 에 남는다.
#
# 즉 공용 머신에 흔적이 남는다. 그래서 (1) 변경 전에 확인을 받고
# (2) cleanup 하위 명령을 같은 스크립트 안에 함께 제공한다.

set -u

# 네이티브 설치본이 놓이는 경로. 설치 직후에는 아직 PATH 에 없을 수 있어서 미리 넣어둔다.
# 원래 PATH 는 따로 보관한다 — 새 터미널에서도 claude 가 잡히는지 판단하려면
# 이 스크립트가 임시로 추가한 값이 아니라 들어올 때의 값을 봐야 한다.
LOCAL_BIN="$HOME/.local/bin"
ORIG_PATH="$PATH"
case ":$PATH:" in
  *":$LOCAL_BIN:"*) ;;
  *) PATH="$LOCAL_BIN:$PATH" ;;
esac

# 화면/로그 출력용 축약 경로. 홈 디렉토리 절대경로에는 계정명이 들어가는데
# 이 저장소는 Public 이므로 출력에는 항상 ~ 로 줄인 값을 쓴다.
LOCAL_BIN_DISP="${LOCAL_BIN/#$HOME/~}"

INSTALL_URL="https://claude.ai/install.sh"
KEYCHAIN_SERVICE="Claude Code-credentials"

info()  { printf '  %s\n' "$1"; }
ok()    { printf '  [OK] %s\n' "$1"; }
warn()  { printf '  [!]  %s\n' "$1"; }
head2() { printf '\n── %s\n' "$1"; }

# ── 인자 파싱 ───────────────────────────────────────────────────────────
ACTION="install"
ASSUME_YES=0
PURGE=0

for arg in "$@"; do
  case "$arg" in
    install|status|cleanup) ACTION="$arg" ;;
    --yes|-y)               ASSUME_YES=1 ;;
    --purge)                PURGE=1 ;;
    -h|--help)
      sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *)
      echo "[중단] 알 수 없는 인자: $arg  (install | status | cleanup [--purge] [--yes])"
      exit 1 ;;
  esac
done

# 확인 질문. 기본값은 항상 "아니오" 다 — 공용 머신에서 엔터 연타로 실행되면 안 되기 때문이다.
confirm() {
  local prompt="$1"
  [ "$ASSUME_YES" -eq 1 ] && { info "(--yes 지정됨: $prompt → 진행)"; return 0; }
  if [ ! -t 0 ]; then
    warn "대화형 터미널이 아니다. 확인을 받을 수 없으므로 중단한다. (--yes 로 강제 가능)"
    return 1
  fi
  local reply
  printf '  %s [y/N] ' "$prompt"
  read -r reply
  case "$reply" in [yY]|[yY][eE][sS]) return 0 ;; *) return 1 ;; esac
}

# `claude auth status --json` 은 이메일 / orgId / orgName 을 그대로 출력한다.
# 이 저장소는 Public 이고 실행 결과가 로그로 남을 수 있으므로,
# 03-git-config.sh 의 mask() 와 같은 방침으로 계정 식별 정보를 치환한 뒤 보여준다.
# 확인하려는 것은 "로그인 됐는가 / 어떤 방식인가" 이지 계정 자체가 아니다.
mask_auth() {
  sed -E \
    -e 's/("email"[[:space:]]*:[[:space:]]*")[^"]*"/\1<masked>"/' \
    -e 's/("orgId"[[:space:]]*:[[:space:]]*")[^"]*"/\1<masked>"/' \
    -e 's/("orgName"[[:space:]]*:[[:space:]]*")[^"]*"/\1<masked>"/' \
    -e 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/<masked-email>/g'
}

claude_installed() { command -v claude >/dev/null 2>&1; }

# 로그인 여부는 종료 코드가 아니라 출력 내용으로 판단한다.
# `claude auth status` 가 로그아웃 상태에서 어떤 종료 코드를 주는지에 의존하면
# CLI 버전이 바뀔 때 조용히 틀린 판정을 하게 된다. loggedIn 필드가 사실상의 계약이다.
claude_logged_in() {
  claude auth status --json 2>/dev/null | grep -q '"loggedIn"[[:space:]]*:[[:space:]]*true'
}

show_status() {
  head2 "설치 상태"
  if claude_installed; then
    local bin_path; bin_path="$(command -v claude)"
    ok "claude $(claude --version 2>/dev/null | awk '{print $1}') — ${bin_path/#$HOME/~}"
    # 네이티브 설치본은 심볼릭 링크라 실제 버전 디렉토리를 같이 보여준다.
    if [ -L "$LOCAL_BIN/claude" ]; then
      local real_path; real_path="$(readlink "$LOCAL_BIN/claude")"
      info "실제 경로: ${real_path/#$HOME/~}"
    fi

    head2 "인증 상태 (계정 식별 정보는 마스킹)"
    # 파이프라인의 종료 코드는 마지막 명령(sed)의 것이라 claude 의 실패를 잡지 못한다.
    # 그래서 먼저 받아두고 종료 코드와 내용을 따로 확인한다.
    local auth_json auth_rc
    auth_json="$(claude auth status --json 2>/dev/null)"
    auth_rc=$?
    if [ "$auth_rc" -eq 0 ] && [ -n "$auth_json" ]; then
      printf '%s\n' "$auth_json" | mask_auth
    else
      warn "인증 상태를 읽지 못했다. (로그아웃 상태이거나 실행에 실패했다)"
    fi
  else
    # 미설치여도 아래 잔여물 점검은 계속한다 — 이전 사용자가 남긴 것이 있을 수 있다.
    warn "claude 명령을 찾을 수 없다. (미설치이거나 PATH 에 $LOCAL_BIN_DISP 이 없다)"
  fi

  head2 "이 머신에 남는 것들"
  local found_any=0
  for p in "$HOME/.claude" "$HOME/.claude.json" "$HOME/.local/share/claude" "$LOCAL_BIN/claude"; do
    if [ -e "$p" ]; then
      info "존재: ${p/#$HOME/~}"
      found_any=1
    fi
  done
  if [ "$(uname -s)" = "Darwin" ]; then
    if security find-generic-password -s "$KEYCHAIN_SERVICE" >/dev/null 2>&1; then
      info "존재: 로그인 키체인 항목 \"$KEYCHAIN_SERVICE\""
      found_any=1
    fi
  fi
  [ "$found_any" -eq 0 ] && info "없음 — 이 머신에 남은 흔적이 없다."
  return 0
}

do_install() {
  echo "============================================================"
  echo "  Claude Code 설치 (선택 항목 · \$HOME 을 변경한다)"
  echo "============================================================"

  if claude_installed; then
    head2 "이미 설치되어 있음"
    local found; found="$(command -v claude)"
    ok "claude $(claude --version 2>/dev/null | awk '{print $1}') — ${found/#$HOME/~}"
    info "업데이트가 필요하면: claude update"
  else
    head2 "설치 전 확인"
    info "설치 위치 : $LOCAL_BIN_DISP/claude  →  ~/.local/share/claude/versions/<버전>"
    info "설치 방식 : $INSTALL_URL 을 내려받아 실행 (네이티브 빌드, node/npm 불필요)"
    warn "공용 머신이라면 퇴실 전에 반드시 정리해야 한다:"
    warn "  bash scripts/09-claude-setup.sh cleanup --purge"
    if ! confirm "설치를 진행할까?"; then
      echo
      info "설치를 건너뛴다."
      return 0
    fi

    if ! command -v curl >/dev/null 2>&1; then
      echo "[중단] curl 이 없어서 설치 스크립트를 받을 수 없다."
      return 1
    fi

    head2 "설치 진행"
    # `curl ... | bash` 로 바로 넘기지 않는다. 파이프라인의 종료 코드는 마지막 명령(bash)의
    # 것이라서, curl 이 실패해 빈 입력이 흘러가도 bash 는 0 으로 끝난다 — 설치가 안 됐는데
    # 성공으로 보인다. 파일로 받아서 내려받기 성공 여부와 내용 유무를 먼저 확인한다.
    local tmp
    tmp="$(mktemp "${TMPDIR:-/tmp}/claude-install.XXXXXX")" || {
      echo "[중단] 임시 파일을 만들 수 없다."
      return 1
    }
    if ! curl -fsSL "$INSTALL_URL" -o "$tmp"; then
      rm -f "$tmp"
      echo "[중단] 설치 스크립트를 내려받지 못했다. (네트워크 또는 URL 확인)"
      return 1
    fi
    if [ ! -s "$tmp" ]; then
      rm -f "$tmp"
      echo "[중단] 내려받은 설치 스크립트가 비어 있다."
      return 1
    fi
    bash "$tmp"
    local install_rc=$?
    rm -f "$tmp"
    if [ "$install_rc" -ne 0 ]; then
      echo "[중단] 설치 스크립트가 실패했다. (exit code: $install_rc)"
      return 1
    fi

    if claude_installed; then
      local installed_at; installed_at="$(command -v claude)"
      ok "설치 완료 — ${installed_at/#$HOME/~}"
    else
      warn "설치는 끝났지만 claude 를 찾을 수 없다. PATH 문제일 가능성이 높다."
      warn "다음 줄을 셸 설정(~/.zshrc 등)에 추가하고 새 터미널을 열어라:"
      warn "  export PATH=\"\$HOME/.local/bin:\$PATH\""
      return 1
    fi
  fi

  # 이 스크립트는 실행 중에만 PATH 에 ~/.local/bin 을 넣는다. 새 터미널에는 적용되지 않으므로,
  # 들어올 때의 PATH 에 없었다면 셸 설정에 추가하라고 안내한다.
  case ":$ORIG_PATH:" in
    *":$LOCAL_BIN:"*) ;;
    *)
      head2 "PATH 설정 필요"
      warn "새 터미널에서는 claude 를 못 찾는다. 셸 설정(~/.zshrc)에 아래 줄을 추가하라:"
      warn "  export PATH=\"\$HOME/.local/bin:\$PATH\""
      info "공용 머신이라면 셸 설정을 바꾸는 대신, 그 줄을 터미널에 그때그때 붙여 써도 된다."
      ;;
  esac

  head2 "인증"
  if claude_logged_in; then
    ok "이미 로그인되어 있다."
  else
    # 로그인은 브라우저 OAuth 라 비대화형으로 자동화할 수 없다.
    # 스크립트가 대신 처리할 수 없는 유일한 단계다.
    warn "로그인이 필요하다. 다음 명령을 직접 실행하라 (브라우저가 열린다):"
    warn "  claude auth login"
    info "구독 계정 대신 API 사용량 과금으로 쓰려면: claude auth login --console"
  fi

  show_status

  cat <<'EOF'

============================================================
  참고
============================================================

  실행:
      claude                 # 대화형 세션
      claude -p "질문"        # 1회성 실행 (출력만)
      claude doctor          # 설치 상태 점검

  ⚠️  공용 머신이라면 퇴실 전에:
      bash scripts/09-claude-setup.sh cleanup --purge   # Claude Code 만 정리
      bash scripts/exit.sh                             # 이것까지 포함한 퇴실 정리 전체

EOF
}

do_cleanup() {
  echo "============================================================"
  echo "  Claude Code 정리"
  echo "============================================================"

  head2 "삭제 대상"
  # macOS 기본 bash 는 3.2 라서 set -u 아래에서 빈 배열 전개가 에러가 난다.
  # 경로에 공백이 없는 것이 확실하므로 개행 구분 문자열로 다룬다.
  local targets=""
  [ -d "$HOME/.claude" ]      && targets="$targets$HOME/.claude"$'\n'
  [ -f "$HOME/.claude.json" ] && targets="$targets$HOME/.claude.json"$'\n'
  if [ "$PURGE" -eq 1 ]; then
    [ -e "$HOME/.local/share/claude" ] && targets="$targets$HOME/.local/share/claude"$'\n'
    [ -e "$LOCAL_BIN/claude" ]         && targets="$targets$LOCAL_BIN/claude"$'\n'
  fi

  info "로그아웃    : claude auth logout (키체인의 토큰 파기)"
  if [ -z "$targets" ]; then
    info "삭제할 파일 : 없음"
  else
    printf '%s' "$targets" | while IFS= read -r t; do
      info "삭제        : ${t/#$HOME/~}"
    done
  fi
  [ "$PURGE" -eq 0 ] && info "설치본(~/.local/share/claude)은 남는다. 함께 지우려면 --purge"

  echo
  warn "~/.claude 에는 이 머신에서 한 모든 대화 기록과 설정이 들어 있다."
  warn "개인 머신에서 실행하면 그것까지 사라진다. 공용 머신 퇴실용 명령이다."
  if ! confirm "정말 정리할까?"; then
    echo
    info "취소했다. 아무것도 바꾸지 않았다."
    return 0
  fi

  head2 "정리 진행"
  if claude_installed; then
    if claude auth logout >/dev/null 2>&1; then
      ok "로그아웃 완료"
    else
      warn "로그아웃 실패 또는 이미 로그아웃 상태"
    fi
  else
    warn "claude 명령이 없어 로그아웃을 건너뛴다."
  fi

  if [ -n "$targets" ]; then
    printf '%s' "$targets" | while IFS= read -r t; do
      [ -z "$t" ] && continue
      rm -rf "$t" && ok "삭제됨: ${t/#$HOME/~}"
    done
  fi

  head2 "잔여 확인"
  if [ "$(uname -s)" = "Darwin" ]; then
    if security find-generic-password -s "$KEYCHAIN_SERVICE" >/dev/null 2>&1; then
      warn "키체인에 \"$KEYCHAIN_SERVICE\" 항목이 아직 남아 있다. 수동으로 지워라:"
      warn "  security delete-generic-password -s \"$KEYCHAIN_SERVICE\""
    else
      ok "키체인에 남은 자격증명 없음"
    fi
  fi
  for p in "$HOME/.claude" "$HOME/.claude.json" "$HOME/.local/share/claude" "$LOCAL_BIN/claude"; do
    [ -e "$p" ] && info "남아 있음: ${p/#$HOME/~}"
  done
  ok "정리 완료"
}

case "$ACTION" in
  install) do_install ;;
  status)  show_status ;;
  cleanup) do_cleanup ;;
esac
