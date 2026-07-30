#!/usr/bin/env bash
# 미션1 - Git 설정 확인 (민감/개인 정보 마스킹 포함)
#
# 사용법:
#   bash scripts/03-git-config.sh 2>&1 | tee logs/03-git-config.log
#
# 과제 요구사항상 `git config --list` 결과를 문서에 남겨야 하지만, 이 저장소는
# Public 이므로 그대로 붙이면 안 되는 값들이 섞여 있다. 아래 mask() 는
#   (1) 이 미션과 무관한 다른 계정의 이메일
#   (2) 자격증명 헬퍼가 물고 있는 로컬 절대경로
#   (3) 토큰 형태로 보이는 문자열
# 을 치환한다. 단, 이 저장소의 커밋 작성자 이메일은 어차피 모든 커밋 메타데이터에
# 남는 값이라 그대로 노출한다(가려봐야 git log 로 보인다).

set -u

# 노출을 유지할 이메일 = 이 저장소가 쓰는 커밋 작성자 이메일
KEEP_EMAIL="$(git config user.email 2>/dev/null || echo '')"
KEEP_EMAIL_ESC="${KEEP_EMAIL//./\\.}"

# 전역 설정에 이 미션과 다른 계정이 있으면 그 이름도 가린다.
KEEP_NAME="$(git config user.name 2>/dev/null || echo '')"
OTHER_NAME="$(git config --global user.name 2>/dev/null || echo '')"
[ "$OTHER_NAME" = "$KEEP_NAME" ] && OTHER_NAME=''

run() {
  printf '$ %s\n' "$*"
  eval "$@"
  printf '\n'
  return 0
}

mask() {
  sed -E \
    -e "s#${KEEP_EMAIL_ESC}#__KEEP_EMAIL__#g" \
    -e 's#git@github\.com#__SSH_USER__#g' \
    ${OTHER_NAME:+-e "s#${OTHER_NAME}#<MASKED_OTHER_ACCOUNT>#g"} \
    -e 's#(vscode-remote-containers-)[0-9a-f-]+#\1<MASKED>#g' \
    -e 's#(\.vscode-server/bin/)[0-9a-f]+#\1<MASKED>#g' \
    -e 's#/Users/[^/[:space:]]+#/Users/<MASKED_USER>#g' \
    -e 's#/home/[^/[:space:]]+#/home/<MASKED_USER>#g' \
    -e 's#(gh[pousr]_)[A-Za-z0-9]+#\1<MASKED_TOKEN>#g' \
    -e 's#github_pat_[A-Za-z0-9_]+#github_pat_<MASKED_TOKEN>#g' \
    -e 's#[a-zA-Z0-9._%+-]+@([a-zA-Z0-9.-]+\.[a-zA-Z]{2,})#<MASKED_EMAIL>@\1#g' \
    -e "s#__KEEP_EMAIL__#${KEEP_EMAIL}#g" \
    -e 's#__SSH_USER__#git@github.com#g'
}

echo "=== Git 버전 ==="
run 'git --version'

echo "=== 이 저장소에 실제로 적용된 설정 (git config --list) ==="
echo '$ git config --list'
git config --list | mask
printf '\n'

echo "=== 커밋 작성자 / 기본 브랜치 ==="
run 'git config user.name'
run 'git config user.email'
run 'git config init.defaultBranch'
run 'git branch --show-current'

echo "=== 원격 저장소 연결 ==="
run 'git remote -v'

echo "=== 설정 출처 — 어떤 파일이 어떤 값을 넣었는지 ==="
echo '$ git config --show-origin --get-regexp "^(user|init|core\.sshcommand|url)\."'
git config --show-origin --get-regexp '^(user|init|core\.sshcommand|url)\.' | mask
printf '\n'
