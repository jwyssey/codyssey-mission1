#!/usr/bin/env bash
# 미션1 - 1단계: 터미널 기본 조작 실습
#
# 사용법:
#   bash scripts/01-terminal-basics.sh 2>&1 | tee logs/01-terminal-basics.log
#
# 이 스크립트는 실습용 샌드박스($HOME/codyssey/practice)에서만 동작하며
# 저장소 파일이나 시스템 파일을 건드리지 않습니다. 실행할 때마다 샌드박스를
# 새로 만들기 때문에 몇 번을 돌려도 같은 결과가 나옵니다(재현성).

set -u

PRACTICE="$HOME/codyssey/practice"

# 명령 입력과 출력을 함께 남기기 위한 헬퍼.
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

section "0. 실행 환경"
run 'date'
run 'uname -srm'
run 'echo "$SHELL"'
run 'bash --version | head -1'
run 'id'

section "1. 현재 위치 확인 (pwd) / 절대경로 vs 상대경로"
# 절대경로: / 로 시작. 어디서 실행하든 항상 같은 곳을 가리킨다.
# 상대경로: 현재 위치를 기준으로 해석. 같은 명령이어도 위치에 따라 결과가 달라진다.
run 'pwd'
run 'cd /workspace/Codyssey'            # 절대경로 이동
run 'pwd'
run 'cd codyssey-mission1'              # 상대경로 이동 (현재 위치 기준)
run 'pwd'
run 'cd ..'                             # .. = 부모 디렉토리 (상대경로)
run 'pwd'
run 'cd "$HOME"'                        # $HOME 도 절대경로로 확장된다
run 'pwd'

section "2. 디렉토리 생성 (mkdir) 및 이동 (cd)"
run 'rm -rf "$HOME/codyssey/practice"'  # 재실행 시 깨끗한 상태에서 시작
run 'mkdir -p "$PRACTICE/src" "$PRACTICE/backup"'   # -p: 중간 경로까지 한 번에
run 'cd "$PRACTICE"'
run 'pwd'

section "3. 목록 확인 (ls) — 숨김 파일 포함"
run 'touch "$PRACTICE/.hidden_config"'  # . 으로 시작하면 숨김 파일
run 'ls'                                # 숨김 파일이 보이지 않는다
run 'ls -a'                             # -a: 숨김 파일까지 (. 과 .. 도 함께)
run 'ls -la'                            # -l: 권한/소유자/크기/시간까지 상세히

section "4. 빈 파일 생성 (touch) / 내용 있는 파일 생성"
run 'touch "$PRACTICE/src/empty.txt"'
run 'printf "hello codyssey\nmission 1: dev workstation\n" > "$PRACTICE/src/notes.txt"'
run 'ls -l "$PRACTICE/src"'

section "5. 파일 내용 확인 (cat / head / wc)"
run 'cat "$PRACTICE/src/notes.txt"'
run 'head -1 "$PRACTICE/src/notes.txt"'
run 'wc -l "$PRACTICE/src/notes.txt"'
run 'cat "$PRACTICE/src/empty.txt"'     # 빈 파일이라 출력이 없다
run 'echo "(위 cat 은 빈 파일이라 출력이 없는 것이 정상)"'

section "6. 복사 (cp)"
run 'cp "$PRACTICE/src/notes.txt" "$PRACTICE/backup/notes_copy.txt"'
run 'cp -r "$PRACTICE/src" "$PRACTICE/src_backup"'   # -r: 디렉토리 통째로
run 'ls -R "$PRACTICE"'

section "7. 이동 / 이름 변경 (mv)"
# mv 는 "옮기기"와 "이름 바꾸기"가 같은 명령이다.
run 'mv "$PRACTICE/backup/notes_copy.txt" "$PRACTICE/backup/notes_renamed.txt"'  # 이름 변경
run 'ls -l "$PRACTICE/backup"'
run 'mv "$PRACTICE/src/empty.txt" "$PRACTICE/backup/"'                           # 위치 이동
run 'ls -l "$PRACTICE/src" "$PRACTICE/backup"'

section "8. 삭제 (rm)"
run 'rm "$PRACTICE/backup/empty.txt"'          # 파일 삭제
run 'ls -l "$PRACTICE/backup"'
run 'rm -r "$PRACTICE/src_backup"'             # -r: 디렉토리 삭제
run 'ls -l "$PRACTICE"'

section "9. 최종 상태"
run 'find "$PRACTICE" | sort'
run 'echo "실습 종료 — 샌드박스 위치: $PRACTICE"'
