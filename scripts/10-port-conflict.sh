#!/usr/bin/env bash
# 미션1 - 호스트 포트 충돌 재현 및 진단 순서 검증
#
# 사용법 (호스트에서 실행):
#   bash scripts/10-port-conflict.sh 2>&1 | tee logs/10-port-conflict.log
#
# 포트를 바꾸려면:
#   PORT_X=9090 PORT_ALT=9091 bash scripts/10-port-conflict.sh
#
# 왜 이 스크립트를 따로 두는가:
#   "호스트 포트가 이미 사용 중" 은 실습에서 가장 자주 만나는 실패다.
#   우연히 만나서 포트를 바꿔 넘어가는 대신, 의도적으로 재현해서
#   "어떤 순서로 원인을 좁히는가" 를 로그로 남긴다.
#   나머지 스크립트가 성공 경로를 증명한다면, 이 스크립트는 실패 경로를 증명한다.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

PORT_X="${PORT_X:-8080}"                    # 일부러 충돌시킬 호스트 포트
PORT_ALT="${PORT_ALT:-8090}"                # 충돌을 피해 다시 띄울 호스트 포트
PORT_LOCAL="${PORT_LOCAL:-$((PORT_ALT+1))}" # 127.0.0.1 바인드 예시에 쓸 포트

require_docker || exit 1
cleanup_m1

# 호스트에서 특정 포트를 누가 LISTEN 하고 있는지 확인하는 명령을 만든다.
# macOS(BSD)는 lsof, Linux 는 ss 를 쓴다 — _common.sh 의 perm() 과 같은 이유로 OS 차이를 흡수한다.
port_listener_cmd() {
  local p="$1"
  if [ "$IS_MACOS" -eq 1 ]; then
    echo "lsof -nP -iTCP:${p} -sTCP:LISTEN"
  elif command -v ss >/dev/null 2>&1; then
    echo "ss -ltnp 'sport = :${p}'"
  else
    echo "netstat -an | grep -E '[:.]${p}[[:space:]].*LISTEN'"
  fi
}

section "0. 준비 — 실습 이미지 확보"
note "06 스크립트에서 만든 codyssey-web:1.0 을 쓴다. 없으면 여기서 빌드한다."
if ! docker image inspect codyssey-web:1.0 >/dev/null 2>&1; then
  run "cd '$DOCKER_DIR' && docker build -t codyssey-web:1.0 ."
else
  note "이미 존재하므로 빌드를 건너뛴다."
fi
run 'docker images codyssey-web'

section "1. 정상 기동 — 호스트 ${PORT_X} 를 점유시킨다"
run "docker run -d -p ${PORT_X}:8080 --name m1-web-hold codyssey-web:1.0"
wait_for_http "http://localhost:${PORT_X}/healthz"
run "curl -s http://localhost:${PORT_X}/healthz"

section "2. 실패 재현 — 같은 호스트 포트로 두 번째 컨테이너를 띄운다"
note "컨테이너 내부 포트(8080)는 아무 문제가 없다. 문제는 호스트 쪽 ${PORT_X} 하나뿐이다."
run "docker run -d -p ${PORT_X}:8080 --name m1-web-conflict codyssey-web:1.0"
note "실패해도 컨테이너 객체는 Created 상태로 남는다. 이름 충돌을 막으려면 지워야 한다."
run 'docker ps -a --filter "name=m1-web-conflict" --format "table {{.Names}}\t{{.Status}}"'

section "3. 진단 1단계 — 도커가 쓰고 있는가 (가장 흔한 원인부터)"
note "publish 필터는 '그 포트를 호스트로 공개한 컨테이너' 를 직접 찾아준다."
run "docker ps -a --filter publish=${PORT_X} --format \"table {{.Names}}\t{{.Status}}\t{{.Ports}}\""
note "위에서 이름이 나오면 원인은 도커 안에 있다. 내가 띄운 것인지 이름으로 판단한다."

section "4. 진단 2단계 — 도커 밖의 호스트 프로세스인가"
note "3단계에서 아무것도 안 나오면 도커가 아닌 다른 프로세스가 잡고 있는 것이다."
note "OS 마다 확인 명령이 다르다. 여기서는 실행 중인 OS 에 맞는 명령을 쓴다."
run "$(port_listener_cmd "$PORT_X")"
note "도커가 공개한 포트는 이 목록에 docker-proxy 또는 OrbStack 헬퍼로 나타난다."
note "그 외 이름(node, nginx, java 등)이면 도커와 무관한 프로세스다."
note "단, 프로세스 이름은 소켓 소유자만 볼 수 있다. docker-proxy 는 root 소유라 일반 사용자로"
note "실행하면 Process 칸이 비어 나온다 — '아무도 안 쓴다' 가 아니라 '못 본다' 는 뜻이다."
note "이름까지 보려면 sudo 가 필요하다. 그래서 3단계(docker ps --filter publish)를 먼저 본 것이다."

section "5. 진단 3단계 — 바인드 주소까지 본다 (0.0.0.0 vs 127.0.0.1)"
note "같은 포트 번호라도 어느 주소에 바인드했는지에 따라 충돌 여부가 갈린다."
run "docker port m1-web-hold"
run 'docker ps --filter "name=m1-web-hold" --format "table {{.Names}}\t{{.Ports}}"'

section "6. 조치 A — 호스트 포트만 바꿔 재시도 (컨테이너 포트는 그대로)"
note "-p 는 매핑이므로 왼쪽(호스트)만 바꾸면 된다. 이미지도 설정도 건드릴 필요가 없다."
run "docker rm -f m1-web-conflict"
run "docker run -d -p ${PORT_ALT}:8080 --name m1-web-alt codyssey-web:1.0"
wait_for_http "http://localhost:${PORT_ALT}/healthz"
run "curl -s http://localhost:${PORT_ALT}/healthz"
note "컨테이너 내부 포트가 둘 다 8080 인데도 공존한다 — 충돌한 것은 호스트 포트뿐이었다."
run 'docker ps --filter "name=^m1-web" --format "table {{.Names}}\t{{.Ports}}"'

section "7. 조치 B — 원래 포트를 비우고 다시 쓴다"
note "선점한 쪽이 내가 만든 것이고 더 이상 필요 없다면 이쪽이 맞다."
run "docker rm -f m1-web-hold"
run "$(port_listener_cmd "$PORT_X")"
note "위 출력이 비었다면 포트가 풀린 것이다. 이제 같은 포트로 다시 띄울 수 있다."
run "docker run -d -p ${PORT_X}:8080 --name m1-web-retry codyssey-web:1.0"
wait_for_http "http://localhost:${PORT_X}/healthz"
run "curl -s http://localhost:${PORT_X}/healthz"

section "8. 예방 1 — 공개 범위를 좁힌다 (127.0.0.1 바인드)"
note "-p 8080:8080 은 0.0.0.0 에 바인드해 같은 네트워크의 다른 기기에서도 접근된다."
note "호스트 주소를 명시하면 로컬에서만 열리므로, 교육장 같은 공용 네트워크에서 안전하다."
run "docker run -d -p 127.0.0.1:${PORT_LOCAL}:8080 --name m1-web-localonly codyssey-web:1.0"
run "docker port m1-web-localonly"

section "9. 예방 2 — 포트를 도커가 고르게 한다 (-P)"
note "충돌 자체를 피하려면 호스트 포트를 사람이 정하지 않는 방법도 있다."
note "-P 는 EXPOSE 된 포트를 비어 있는 임의의 호스트 포트에 연결한다."
run "docker run -d -P --name m1-web-randport codyssey-web:1.0"
run "docker port m1-web-randport"
note "대신 주소가 매번 바뀌므로, 브라우저로 확인할 때는 docker port 로 먼저 조회해야 한다."

section "10. 예방 3 — 스크립트가 포트를 환경변수로 받는다"
cat <<EOF
  이 저장소의 Docker 스크립트는 호스트 포트를 전부 환경변수로 덮어쓸 수 있다.
  교육장 PC 에서 기본 포트가 이미 쓰이고 있어도 스크립트를 고칠 필요가 없다.

      PORT_A=9080 PORT_B=9081 PORT_C=9083 bash scripts/06-docker-build-run.sh
      PORT_M=9084                         bash scripts/07-docker-mount-volume.sh
      HOST_PORT=9082                      bash scripts/08-docker-compose.sh
      PORT_X=9090 PORT_ALT=9091           bash scripts/10-port-conflict.sh
EOF
printf '\n'

section "11. 정리"
run 'docker ps -a --filter "name=^m1-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
cleanup_m1
run 'docker ps -a --filter "name=^m1-" --format "table {{.Names}}\t{{.Status}}"'
note "실습 컨테이너를 모두 제거했다."
