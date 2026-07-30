#!/usr/bin/env bash
# 미션1 - 바인드 마운트(변경 반영) + 볼륨(데이터 영속성) 검증
#
# 사용법 (호스트에서 실행):
#   bash scripts/07-docker-mount-volume.sh 2>&1 | tee logs/07-docker-mount-volume.log
#
# 포트 변경:  PORT_M=9084 bash scripts/07-docker-mount-volume.sh

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

PORT_M="${PORT_M:-8084}"
SITE_DIR="$DOCKER_DIR/site"
BACKUP="$(mktemp)"

require_docker || exit 1
cleanup_m1

# 실습 중 index.html 을 수정하므로 원본을 백업하고, 스크립트가 어떻게 끝나든 되돌린다.
cp "$SITE_DIR/index.html" "$BACKUP"
restore_site() {
  cp "$BACKUP" "$SITE_DIR/index.html"
  rm -f "$BACKUP"
}
trap restore_site EXIT

#############################################################################
section "A. 바인드 마운트 — 호스트 디렉토리를 컨테이너에 연결"
#############################################################################

note "바인드 마운트는 호스트의 특정 디렉토리를 컨테이너 내부 경로에 그대로 연결한다."
note "이미지에 굽힌 파일 대신 호스트 파일이 보이게 되므로, 다시 빌드하지 않고도 변경이 반영된다."

run "docker run -d -p ${PORT_M}:8080 -v '$SITE_DIR':/usr/share/nginx/html --name m1-bind codyssey-web:1.0"
wait_for_http "http://localhost:${PORT_M}/healthz"

note "[변경 전] 호스트 파일의 내용과 웹 응답이 같은지 확인한다."
run "grep -o 'CONTENT VERSION [0-9]*' '$SITE_DIR/index.html'"
run "curl -s http://localhost:${PORT_M}/ | grep -o 'CONTENT VERSION [0-9]*'"
run "curl -s http://localhost:${PORT_M}/ | grep -o '<p class=\"marker\">[^<]*</p>'"

note "이제 컨테이너를 재시작하거나 다시 빌드하지 않고, 호스트 파일만 수정한다."
run "sed -i.bak 's/CONTENT VERSION 1/CONTENT VERSION 2/; s/이미지에 포함된 원본 콘텐츠/호스트에서 수정한 내용이 그대로 반영됨/' '$SITE_DIR/index.html' && rm -f '$SITE_DIR/index.html.bak'"

note "[변경 후] 같은 URL 에 다시 요청한다. 빌드도, 재시작도 하지 않았다."
run "grep -o 'CONTENT VERSION [0-9]*' '$SITE_DIR/index.html'"
run "curl -s http://localhost:${PORT_M}/ | grep -o 'CONTENT VERSION [0-9]*'"
run "curl -s http://localhost:${PORT_M}/ | grep -o '<p class=\"marker\">[^<]*</p>'"

note "컨테이너 내부에서 본 파일도 동일하다 — 복사가 아니라 같은 파일을 보고 있다."
run "docker exec m1-bind grep -o 'CONTENT VERSION [0-9]*' /usr/share/nginx/html/index.html"

note "마운트 정보 확인 — Type 이 bind 이고 Source 가 호스트 경로다."
run 'docker inspect m1-bind --format "{{json .Mounts}}"'

note "대조 실험: 바인드 마운트 없이 같은 이미지를 띄우면 이미지에 굽힌 원본이 나온다."
run "docker run -d -p $((PORT_M+1)):8080 --name m1-nobind codyssey-web:1.0"
wait_for_http "http://localhost:$((PORT_M+1))/healthz"
run "curl -s http://localhost:$((PORT_M+1))/ | grep -o 'CONTENT VERSION [0-9]*'"
note "→ 같은 이미지인데 응답이 다르다. 마운트는 '이미지 내용을 덮어쓰는 것'이 아니라"
note "  '실행 시점에 그 경로에 다른 것을 겹쳐 보여주는 것'임을 알 수 있다."

run "docker rm -f m1-bind m1-nobind"
note "호스트 파일은 스크립트 종료 시 원본으로 되돌린다(trap)."

#############################################################################
section "B. 볼륨 — 컨테이너를 지워도 데이터가 남는다"
#############################################################################

note "바인드 마운트는 호스트 경로에 의존한다. 볼륨은 Docker 가 관리하는 저장 공간이라"
note "호스트 디렉토리 구조와 무관하고, 컨테이너 생명주기와도 분리된다."

run 'docker volume rm -f m1-data 2>/dev/null; docker volume create m1-data'
run 'docker volume ls --filter "name=m1-data"'
run 'docker volume inspect m1-data --format "Driver: {{.Driver}} / Mountpoint: {{.Mountpoint}}"'

note "1) 볼륨을 연결한 컨테이너를 띄우고 데이터를 기록한다."
run 'docker run -d --name m1-vol-1 -v m1-data:/data ubuntu:22.04 sleep infinity'
run 'docker exec m1-vol-1 bash -c "echo \"영속성 테스트 데이터 - 첫 번째 컨테이너에서 작성\" > /data/hello.txt"'
run 'docker exec m1-vol-1 bash -c "date >> /data/hello.txt"'
run 'docker exec m1-vol-1 cat /data/hello.txt'

note "2) [삭제 전] 컨테이너 목록과 데이터 상태"
run 'docker ps --filter "name=m1-vol-1" --format "table {{.Names}}\t{{.Status}}"'
run 'docker exec m1-vol-1 ls -l /data'

note "3) 컨테이너를 완전히 삭제한다 (rm -f)."
run 'docker rm -f m1-vol-1'
run 'docker ps -a --filter "name=m1-vol-1"'
note "→ 컨테이너는 흔적도 없이 사라졌다. 하지만 볼륨은 남아 있다:"
run 'docker volume ls --filter "name=m1-data"'

note "4) [삭제 후] 완전히 새로운 컨테이너에 같은 볼륨을 연결한다."
run 'docker run -d --name m1-vol-2 -v m1-data:/data ubuntu:22.04 sleep infinity'
run 'docker exec m1-vol-2 cat /data/hello.txt'
note "→ 첫 번째 컨테이너에서 쓴 내용이 그대로 읽힌다. 데이터가 컨테이너와 분리되어 살아남았다."

note "5) 대조 실험: 볼륨 없이 컨테이너 내부에만 쓴 데이터는 사라진다."
run 'docker run -d --name m1-novol-1 ubuntu:22.04 sleep infinity'
run 'docker exec m1-novol-1 bash -c "echo \"컨테이너 내부에만 저장\" > /tmp/temp.txt && cat /tmp/temp.txt"'
run 'docker rm -f m1-novol-1'
run 'docker run -d --name m1-novol-2 ubuntu:22.04 sleep infinity'
run 'docker exec m1-novol-2 bash -c "cat /tmp/temp.txt 2>&1 || echo \"파일 없음 — 컨테이너와 함께 삭제됨\""'

section "C. 정리 및 요약"
run 'docker rm -f m1-vol-2 m1-novol-2'
run 'docker volume ls --filter "name=m1-data"'
note "볼륨은 컨테이너를 지워도 남으므로, 필요 없어졌을 때 명시적으로 지워야 한다:"
echo '    docker volume rm m1-data'
printf '\n'
cat <<'EOF'
  ── 정리 ──────────────────────────────────────────────────────────
  바인드 마운트 : 호스트의 특정 경로를 컨테이너에 연결한다.
                  경로가 호스트 구조에 의존하므로 다른 머신에서 깨질 수 있다.
                  개발 중 소스코드를 즉시 반영하는 용도에 적합하다.

  볼륨          : Docker 가 관리하는 저장 공간을 연결한다.
                  호스트 경로를 몰라도 되고 컨테이너 생명주기와 독립적이다.
                  DB 데이터처럼 반드시 남아야 하는 것에 적합하다.

  왜 필요한가   : 컨테이너의 파일시스템은 컨테이너와 함께 사라진다.
                  이미지는 '변하지 않는 설계도'로 두고, 변하는 데이터는
                  밖으로 빼내야 같은 이미지를 몇 번이든 다시 띄울 수 있다.
  ──────────────────────────────────────────────────────────────────
EOF
