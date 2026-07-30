#!/usr/bin/env bash
# 미션1 - 보너스: Docker Compose (멀티 컨테이너 + 네트워크 + 운영 명령)
#
# 사용법 (호스트에서 실행):
#   bash scripts/08-docker-compose.sh 2>&1 | tee logs/08-docker-compose.log
#
# 포트 변경:  HOST_PORT=9082 bash scripts/08-docker-compose.sh

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

export HOST_PORT="${HOST_PORT:-8082}"

require_docker || exit 1

DC="$(compose_cmd)"
if [ -z "$DC" ]; then
  echo "[중단] docker compose 를 찾을 수 없습니다."
  echo "       Docker Desktop / OrbStack 에는 기본 포함되어 있습니다."
  exit 1
fi
echo "사용할 compose 명령: $DC"
printf '\n'

cd "$DOCKER_DIR" || exit 1

section "1. Compose 파일 검증"
note "config 는 변수 치환까지 끝난 최종 설정을 보여준다. 오타나 잘못된 들여쓰기를 여기서 잡는다."
run "$DC config"

section "2. 서비스 기동 (up)"
note "-d 는 백그라운드 실행. 이미지가 없으면 빌드까지 알아서 한다."
run "$DC up -d --build"

section "3. 상태 확인 (ps)"
run "$DC ps"
note "docker run 으로 띄운 것과 달리, 두 컨테이너가 하나의 프로젝트로 묶여 관리된다."
run 'docker ps --filter "name=m1-compose" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'

section "4. 웹 서비스 응답 확인"
wait_for_http "http://localhost:${HOST_PORT}/healthz"
run "curl -s -D - -o /dev/null http://localhost:${HOST_PORT}/ | grep -i 'x-app-env'"
note "APP_ENV 가 compose 로 나온다 — compose 파일의 environment 설정이 적용된 것이다."
run "curl -s http://localhost:${HOST_PORT}/ | grep -o 'CONTENT VERSION [0-9]*'"

section "5. 컨테이너 간 네트워크 통신 (서비스 디스커버리)"
note "Compose 는 프로젝트 전용 네트워크를 자동으로 만들고, 서비스 이름을 호스트명으로 등록한다."
note "프로젝트 이름은 기본적으로 디렉토리 이름(docker)에서 따오므로 네트워크는 docker_default 가 된다."
note "(다른 프로젝트의 네트워크가 노출되지 않도록 이 프로젝트 것만 조회한다)"
run 'docker network ls --filter "name=docker_default"'

note "[테스트 1] cache 컨테이너에서 'web' 이라는 이름으로 웹 서버에 HTTP 요청을 보낸다."
note "IP 를 전혀 모르는 상태에서 서비스 이름만으로 접근한다 — 이것이 서비스 디스커버리다."
note "두 이미지 모두 busybox 기반이라 wget 이 항상 존재하므로 이 방식으로 검증한다."
run "$DC exec -T cache sh -c 'wget -q -T 3 -O- http://web:8080/healthz' && echo '→ cache 에서 web:8080 접근 성공'"

note "[테스트 2] redis 프로토콜로 web → cache 방향도 확인한다."
note "web 컨테이너에는 redis-cli 가 없으므로, 포트가 열려 있는지만 확인한다."
run "$DC exec -T web sh -c 'command -v nc >/dev/null && (nc -z -w 3 cache 6379 && echo \"cache:6379 연결 성공\" || echo \"cache:6379 연결 실패\") || echo \"(nc 미포함 이미지 — 이 테스트는 생략)\"'"

note "[테스트 3] 격리 확인 — 존재하지 않는 서비스 이름은 조회되지 않아야 한다."
run "$DC exec -T cache sh -c 'wget -q -T 3 -O- http://nosuchservice:8080/ 2>&1 || echo \"→ 이름 조회 실패 (정상: 네트워크에 없는 이름)\"'"

note "컨테이너에 실제로 할당된 IP — 재시작하면 바뀔 수 있는 값이다."
note "그래서 IP 대신 이름으로 접근해야 한다."
run 'docker inspect m1-compose-web m1-compose-cache --format "{{.Name}}: {{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}"'

section "6. 로그 확인 (logs)"
note "여러 서비스의 로그를 서비스 이름 접두어와 함께 한 번에 볼 수 있다."
run "$DC logs --tail 8"
note "특정 서비스만 볼 수도 있다."
run "$DC logs --tail 5 cache"

section "7. 종료 (down)"
note "down 은 컨테이너와 네트워크를 함께 정리한다. 명령 하나로 환경 전체가 사라진다."
run "$DC down"
run "$DC ps"
run 'docker ps -a --filter "name=m1-compose" --format "table {{.Names}}\t{{.Status}}"'
note "위 목록이 비어 있으면 정리가 끝난 것이다."

section "8. 정리 — docker run 과 Compose 의 차이"
cat <<'EOF'
  docker run 으로 같은 환경을 만들려면:
    - 포트, 환경변수, 볼륨, 네트워크 연결을 매번 명령줄에 다시 적어야 한다.
    - "지난번에 어떤 옵션으로 띄웠지?" 를 사람이 기억해야 한다.
    - 컨테이너가 2개 이상이면 네트워크를 직접 만들고 연결해야 한다.

  Compose 는:
    - 그 실행 설정을 파일로 고정한다 → 버전관리 대상이 되고, 곧 문서가 된다.
    - up / down / ps / logs 로 여러 컨테이너를 한 묶음으로 다룬다.
    - 프로젝트 네트워크를 자동 생성하고 서비스 이름으로 서로 찾게 해준다.

  운영 관점의 상태 확인 루틴:
      docker compose ps        → 무엇이 떠 있나
      docker compose logs -f   → 무슨 일이 벌어지고 있나
      docker compose down      → 깨끗하게 내리기
EOF
