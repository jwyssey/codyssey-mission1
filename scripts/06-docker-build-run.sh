#!/usr/bin/env bash
# 미션1 - 커스텀 이미지 빌드 및 포트 매핑 검증
#
# 사용법 (호스트에서 실행):
#   bash scripts/06-docker-build-run.sh 2>&1 | tee logs/06-docker-build-run.log
#
# 포트가 이미 사용 중이면 아래처럼 바꿔서 실행할 수 있다:
#   PORT_A=9080 PORT_B=9081 PORT_C=9083 bash scripts/06-docker-build-run.sh

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

PORT_A="${PORT_A:-8080}"   # 첫 번째 호스트 포트
PORT_B="${PORT_B:-8081}"   # 두 번째 호스트 포트 (같은 이미지, 다른 컨테이너)
PORT_C="${PORT_C:-8083}"   # 환경변수로 컨테이너 내부 포트를 바꿨을 때 쓸 포트

require_docker || exit 1
cleanup_m1

section "1. 커스텀 이미지 빌드"
note "빌드 컨텍스트는 docker/ 디렉토리다. Dockerfile 의 COPY 경로가 이 기준으로 해석된다."
run "cd '$DOCKER_DIR' && docker build -t codyssey-web:1.0 ."

section "2. 빌드 결과 확인"
run 'docker images codyssey-web'
note "이미지에 굽힌 메타데이터와 환경변수가 실제로 들어갔는지 확인한다."
run 'docker inspect codyssey-web:1.0 --format "Labels: {{json .Config.Labels}}"'
run 'docker inspect codyssey-web:1.0 --format "Env: {{json .Config.Env}}"'
run 'docker inspect codyssey-web:1.0 --format "ExposedPorts: {{json .Config.ExposedPorts}}"'

section "3. 포트 매핑 — 첫 번째 컨테이너 (호스트 ${PORT_A} → 컨테이너 8080)"
note "-p <호스트포트>:<컨테이너포트> 형식이다. 왼쪽이 내가 브라우저에 입력할 포트다."
run "docker run -d -p ${PORT_A}:8080 --name m1-web-${PORT_A} codyssey-web:1.0"
wait_for_http "http://localhost:${PORT_A}/healthz"
run "curl -i -s http://localhost:${PORT_A}/healthz"

section "4. 포트 매핑 — 두 번째 컨테이너 (호스트 ${PORT_B} → 컨테이너 8080)"
note "같은 이미지로 만든 다른 컨테이너다. 컨테이너 내부 포트는 둘 다 8080 이지만"
note "호스트 포트가 다르므로 충돌하지 않는다. 이것이 포트 매핑이 필요한 이유다."
run "docker run -d -p ${PORT_B}:8080 --name m1-web-${PORT_B} codyssey-web:1.0"
wait_for_http "http://localhost:${PORT_B}/healthz"
run "curl -i -s http://localhost:${PORT_B}/healthz"

section "5. 서로 다른 컨테이너가 응답하는지 확인"
note "응답 헤더 X-Served-By 에 컨테이너 호스트명이 담긴다. 두 값이 달라야 정상이다."
run "curl -s -D - -o /dev/null http://localhost:${PORT_A}/ | grep -i 'x-served-by\|x-app-env'"
run "curl -s -D - -o /dev/null http://localhost:${PORT_B}/ | grep -i 'x-served-by\|x-app-env'"

section "6. 실제 페이지 응답 확인"
note "브라우저 캡처는 별도로 남긴다. 여기서는 응답 본문에 커스텀 콘텐츠가 나오는지만 본다."
run "curl -s http://localhost:${PORT_A}/ | grep -E 'CONTENT VERSION|커스텀 웹 서버'"

section "7. 포트 매핑 상태 / 헬스체크 확인"
note "STATUS 에 (healthy) 가 붙으면 Dockerfile 의 HEALTHCHECK 가 통과한 것이다."
note "붙기까지 start-period(5초) + interval(10초) 만큼 걸리므로, 확정될 때까지 기다린 뒤 조회한다."
wait_for_health "m1-web-${PORT_A}"
wait_for_health "m1-web-${PORT_B}"
run 'docker ps --filter "name=^m1-web" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
run "docker inspect m1-web-${PORT_A} --format 'Health: {{.State.Health.Status}}'"
run "docker port m1-web-${PORT_A}"

section "8. 로그 / 리소스 확인"
run "docker logs --tail 10 m1-web-${PORT_A}"
stats_m1 '^m1-web'

section "9. 환경변수로 컨테이너 내부 포트 바꾸기 (보너스: 설정과 코드의 분리)"
note "이미지를 다시 빌드하지 않고 -e 로 nginx 가 열 포트를 바꾼다."
note "설정이 코드(이미지)에 하드코딩되어 있지 않기 때문에 가능한 일이다."
run "docker run -d -e NGINX_PORT=9000 -e APP_ENV=prod -p ${PORT_C}:9000 --name m1-web-envtest codyssey-web:1.0"
wait_for_http "http://localhost:${PORT_C}/healthz"
run "curl -s -D - -o /dev/null http://localhost:${PORT_C}/ | grep -i 'x-app-env'"
note "컨테이너 내부에서 실제로 9000 포트를 열었는지 생성된 설정 파일로 확인한다."
run "docker exec m1-web-envtest cat /etc/nginx/conf.d/default.conf | grep listen"
run 'docker ps --filter "name=m1-web-envtest" --format "table {{.Names}}\t{{.Ports}}"'

section "10. 브라우저 캡처 안내"
cat <<EOF
  아래 주소를 브라우저에서 열고, **주소창(포트 포함)과 응답 화면이 함께 보이도록** 캡처한다.
  캡처는 docs/img/ 에 저장하고 README 에서 상대경로로 참조한다.

      http://localhost:${PORT_A}/     → docs/img/port-${PORT_A}.png
      http://localhost:${PORT_B}/     → docs/img/port-${PORT_B}.png
      http://localhost:${PORT_C}/     → docs/img/port-${PORT_C}-envtest.png

  포트 번호만 다르고 같은 페이지가 나오는 것이 확인 포인트다.
EOF
printf '\n'

section "11. 현재 상태"
run 'docker ps --filter "name=^m1-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
note "캡처를 마친 뒤 아래로 정리한다:"
echo '    docker rm -f $(docker ps -aq --filter "name=^m1-")'
printf '\n'
