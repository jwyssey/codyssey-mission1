#!/usr/bin/env bash
# 미션1 - 1단계: 파일/디렉토리 권한 실습 (변경 전/후 비교)
#
# 사용법:
#   bash scripts/02-permissions.sh 2>&1 | tee logs/02-permissions.log
#
# [실행 주체가 중요하다]
#   일반 사용자로 실행하면 본인 계정으로 그대로 검증한다. 소유자에게도 권한 비트가
#   적용되므로, 내가 만든 파일이라도 x 를 빼면 실행할 수 없다.
#   root 로 실행 중이면 권한 검사가 통과해버린다(CAP_DAC_OVERRIDE). 그 경우
#   실습용 일반 사용자를 만들어 그 사용자 자격으로 접근을 시도한다.
#
# 샌드박스로 /tmp 를 쓰는 이유: 홈 디렉토리는 보통 700 이라 다른 사용자가 아예
# 진입할 수 없어서, 정작 실험하려는 파일 자체의 권한 차이가 가려진다.
#
# Linux / macOS 양쪽에서 동작한다. stat 옵션 차이는 _common.sh 의 perm() 이 흡수한다.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

PERM_DIR="/tmp/codyssey/permission-practice"
TEST_USER="codyssey_test"

# 일반 사용자 자격으로 명령을 실행한다.
runu() {
  printf '$ [%s 사용자] %s\n' "$RUN_AS_LABEL" "$*"
  if [ "$NEED_SWITCH" = "yes" ]; then
    runuser -u "$TEST_USER" -- bash -c "$*"
  else
    eval "$@"
  fi
  local rc=$?
  [ "$rc" -ne 0 ] && printf '(exit code: %d)\n' "$rc"
  printf '\n'
  return 0
}

section "0. 실행 주체 확인 — 권한 실습의 전제"
run 'id'
run 'uname -srm'
if [ "$(id -u)" -eq 0 ]; then
  NEED_SWITCH="yes"
  RUN_AS_LABEL="$TEST_USER"
  echo "root 로 실행 중이다. root 는 파일 권한 검사를 우회하므로(CAP_DAC_OVERRIDE)"
  echo "'권한이 없어서 실패하는' 장면을 재현할 수 없다."
  echo "따라서 실습용 일반 사용자 '$TEST_USER' 를 만들어 그 사용자로 접근을 시도한다."
  echo
  run 'id "$TEST_USER" 2>/dev/null || useradd -m -s /bin/bash "$TEST_USER"'
  run 'id "$TEST_USER"'
else
  NEED_SWITCH="no"
  RUN_AS_LABEL="$(id -un)"
  echo "일반 사용자로 실행 중이므로 별도 사용자 전환 없이 본인 계정으로 검증한다."
  echo "소유자에게도 권한 비트가 그대로 적용되기 때문에, 내가 만든 파일이라도"
  echo "x 를 빼면 실행할 수 없고 r 을 빼면 읽을 수 없다."
fi

section "1. 권한 표기 읽는 법 (r/w/x 와 숫자 표기)"
cat <<'EOF'
  ls -l 출력의 첫 10글자:  - rwx r-x r-x
                           │  │   │   └── others(그 외 사용자)
                           │  │   └────── group(그룹)
                           │  └────────── user(소유자)
                           └───────────── 파일 종류 (- 파일, d 디렉토리, l 심볼릭링크)

  각 자리의 값:  r(읽기)=4, w(쓰기)=2, x(실행)=1  → 세 자리를 더해 한 숫자로 표기

  755 = 7(4+2+1)=rwx / 5(4+0+1)=r-x / 5(4+0+1)=r-x  → 소유자만 수정, 나머지는 읽기+실행
  644 = 6(4+2+0)=rw- / 4(4+0+0)=r-- / 4(4+0+0)=r--  → 소유자만 수정, 나머지는 읽기만

  적용 순서: 접근하는 사용자가 소유자면 user 자리만 본다. 소유자가 아니고 그룹이
  일치하면 group 자리만, 둘 다 아니면 others 자리만 본다. 앞 자리에서 결정되면
  뒤 자리는 보지 않는다 — 그래서 소유자여도 user 자리에 x 가 없으면 실행할 수 없다.

  파일과 디렉토리에서 x 의 의미가 다르다는 점이 핵심이다.
    파일의 x  = 실행할 수 있다
    디렉토리의 x = 그 안으로 들어갈 수 있다(경로를 통과할 수 있다)
EOF
printf '\n'

section "2. 실습용 파일/디렉토리 준비"
run 'rm -rf "$PERM_DIR"'
run 'mkdir -p "$PERM_DIR/secret_dir"'
run 'printf "#!/usr/bin/env bash\necho \"스크립트 실행 성공\"\n" > "$PERM_DIR/hello.sh"'
run 'printf "디렉토리 안의 파일입니다\n" > "$PERM_DIR/secret_dir/inside.txt"'
run 'chmod 755 "$PERM_DIR"'   # 실습 디렉토리까지는 진입할 수 있게
run 'ls -la "$PERM_DIR"'

section "3-A. 파일 권한 실험 — [변경 전] 644 (rw-r--r--)"
run 'chmod 644 "$PERM_DIR/hello.sh"'
run 'perm "$PERM_DIR/hello.sh"'
echo '→ x 가 없다. 읽을 수는 있지만 실행할 수는 없어야 한다.'
printf '\n'
runu 'cat '"$PERM_DIR"'/hello.sh'          # 읽기(r)는 되어야 한다
runu "$PERM_DIR"'/hello.sh'                # 실행(x)은 실패해야 한다

section "3-B. 파일 권한 실험 — [변경 후] 755 (rwxr-xr-x)"
run 'chmod 755 "$PERM_DIR/hello.sh"'
run 'perm "$PERM_DIR/hello.sh"'
echo '→ x 가 생겼다. 파일 내용은 그대로인데 같은 명령이 이제 성공한다.'
printf '\n'
runu "$PERM_DIR"'/hello.sh'

section "3-C. 읽기 권한까지 제거 — 000"
run 'chmod 000 "$PERM_DIR/hello.sh"'
run 'perm "$PERM_DIR/hello.sh"'
runu 'cat '"$PERM_DIR"'/hello.sh'          # 이제 읽기도 실패한다
run 'chmod 755 "$PERM_DIR/hello.sh"'       # 원복
run 'perm "$PERM_DIR/hello.sh"'

section "4-A. 디렉토리 권한 실험 — [변경 전] 755 (rwxr-xr-x)"
run 'chmod 755 "$PERM_DIR/secret_dir"'
run 'perm "$PERM_DIR/secret_dir"'
runu 'ls '"$PERM_DIR"'/secret_dir'
runu 'cat '"$PERM_DIR"'/secret_dir/inside.txt'
runu 'cd '"$PERM_DIR"'/secret_dir && pwd'

section "4-B. 디렉토리 권한 실험 — [변경 후] 644 (rw-r--r--), x 만 제거"
run 'chmod 644 "$PERM_DIR/secret_dir"'
run 'perm "$PERM_DIR/secret_dir"'
echo '→ r 은 남아 있어서 "이름 목록"은 읽을 수 있지만, x 가 없어 경로를 통과하지 못한다.'
echo '  그래서 ls 는 이름만 나오고(상세 정보는 못 읽고), cd 와 파일 접근은 실패한다.'
printf '\n'
runu 'ls '"$PERM_DIR"'/secret_dir'
runu 'ls -l '"$PERM_DIR"'/secret_dir'
runu 'cat '"$PERM_DIR"'/secret_dir/inside.txt'
runu 'cd '"$PERM_DIR"'/secret_dir && pwd'

section "4-C. 디렉토리 권한 실험 — [변경 후] 000 (----------), 모든 권한 제거"
run 'chmod 000 "$PERM_DIR/secret_dir"'
run 'perm "$PERM_DIR/secret_dir"'
echo '→ r 도 x 도 없다. 이름 목록 조회조차 되지 않는다.'
printf '\n'
runu 'ls '"$PERM_DIR"'/secret_dir'

if [ "$NEED_SWITCH" = "yes" ]; then
  echo '반면 실행 주체인 root 는 동일한 명령이 성공한다 — 권한 검사를 우회하기 때문이다:'
  printf '\n'
  run 'ls -l "$PERM_DIR/secret_dir"'
  echo '→ 같은 디렉토리, 같은 권한(000), 다른 사용자. 결과가 갈린다.'
  echo '  권한은 "파일에 적힌 값"만으로 결정되지 않고 "누가 접근하는가"가 함께 작용한다.'
else
  echo '→ 이 디렉토리의 소유자는 나 자신이지만, 소유자 자리에 아무 권한도 없으므로 막혔다.'
  echo '  소유권과 권한은 별개다. 소유자는 chmod 로 권한을 되돌릴 수 있을 뿐이다.'
  echo '  참고: root 로 실행하면 권한 검사를 우회하므로 이 명령이 성공한다.'
fi
printf '\n'

section "5. 원복 및 최종 상태 비교"
run 'chmod 755 "$PERM_DIR/secret_dir"'
run 'perm "$PERM_DIR" "$PERM_DIR/hello.sh" "$PERM_DIR/secret_dir"'
run 'ls -la "$PERM_DIR"'
echo "실습 종료 — 샌드박스 위치: $PERM_DIR"
