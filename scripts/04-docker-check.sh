#!/usr/bin/env bash
# 미션1 - Docker 설치 점검 및 기본 운영 명령
#
# 사용법:
#   bash scripts/04-docker-check.sh 2>&1 | tee logs/04-docker-check.log
#
# [개인정보 보호]
# 이 저장소는 Public 이다. `docker images` / `docker ps -a` 를 그대로 출력하면
# 이 미션과 무관한 다른 프로젝트의 이미지·컨테이너 이름이 전부 노출된다.
# 그래서 목록 조회는 이 실습에 관련된 것으로 필터링하고, 전체 개수만 따로 보여준다.
# 명령 자체와 그 동작을 확인하는 데는 지장이 없다.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

# 이 실습에서 쓰는 이미지들만 골라내는 필터.
# reference 필터는 여러 개를 주면 OR 로 동작한다.
IMG_FILTER="--filter reference=hello-world:* --filter reference=ubuntu:* --filter reference=nginx:* --filter reference=redis:* --filter reference=codyssey-web:*"

section "0. Docker 설치 및 데몬 점검"
note "CLI 존재 여부와 데몬 연결 여부는 별개다. CLI 는 데몬에 명령을 전달할 뿐이다."
run 'docker --version'
require_docker || exit 1
run 'docker compose version || docker-compose --version'

# 05~07 과 마찬가지로 시작 시점을 맞춘다. 이전 실행이나 다른 스크립트가 남긴 m1- 컨테이너가
# 있으면 아래 "시작 시점 목록" 과 stats 출력이 실행할 때마다 달라져 로그를 비교할 수 없다.
cleanup_m1

section "1. docker info — 데몬 상태 요약"
note "전체 출력이 길어서 핵심 항목만 추린다. 원본 전체는 docker info 로 확인 가능."
run 'docker info --format "Server Version: {{.ServerVersion}}
Operating System: {{.OperatingSystem}}
OSType/Arch: {{.OSType}}/{{.Architecture}}
CPUs: {{.NCPU}}
Storage Driver: {{.Driver}}"'
note "데몬이 응답했다는 것 자체가 점검의 핵심이다. 응답이 없으면 위 출력이 나오지 않는다."

section "2. 시작 시점의 이미지 / 컨테이너 목록"
note "실습 관련 이미지만 필터링해 출력한다(무관한 항목은 개인정보 보호를 위해 제외)."
run "docker images $IMG_FILTER"
note "필터 없이 조회했을 때의 전체 개수 — 목록 조회 명령이 동작함을 보여준다."
run 'echo "전체 이미지 수: $(docker images -q | wc -l | tr -d " ")"'
run 'echo "전체 컨테이너 수: $(docker ps -aq | wc -l | tr -d " ") (실행 중: $(docker ps -q | wc -l | tr -d " "))"'
note "이 실습이 만든 컨테이너(m1- 접두어)는 아직 없다."
run 'docker ps -a --filter "name=^m1-"'

section "3. hello-world 실행"
note "이미지가 로컬에 없으면 자동으로 Docker Hub 에서 내려받는다(pull). 그 과정이 출력에 보인다."
run 'docker rm -f m1-hello >/dev/null 2>&1; docker run --name m1-hello hello-world'

section "4. 이미지와 컨테이너의 분리 확인"
note "hello-world 컨테이너는 할 일을 마치고 종료됐지만 사라지지 않았다."
note "이미지는 '설계도', 컨테이너는 '그 설계도로 만든 실행 인스턴스'다."
note "종료된 컨테이너는 docker ps 에는 안 보이고 docker ps -a 에만 보인다."
run 'docker ps --filter "name=^m1-"'
note "위가 비어 있다 — 실행 중이 아니다. 아래 -a 에는 Exited 로 보인다."
run 'docker ps -a --filter "name=^m1-" --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"'
note "이미지는 그대로 남아 있다. 컨테이너를 지워도 이미지는 사라지지 않는다."
run "docker images $IMG_FILTER"

section "5. 로그 확인 (docker logs)"
note "컨테이너가 종료된 뒤에도 표준출력이 보관되어 있다."
run 'docker logs m1-hello | head -6'
note "(전체 출력은 3번 섹션과 동일하므로 앞 6줄만 표시)"

section "6. ubuntu 이미지 내려받기"
run 'docker pull ubuntu:22.04'
run 'docker images --filter reference=ubuntu:*'
note "여기서 확인할 점: 이미 ubuntu:22.04 를 가지고 있었다면, 새로 받은 이미지가"
note "22.04 태그를 가져가고 기존 이미지의 태그는 <none> 으로 밀려난다."
note "태그는 특정 이미지에 고정된 이름이 아니라 '옮겨 다닐 수 있는 포인터'다."
note "그래서 Dockerfile 에서 latest 대신 버전을 고정해도 완전히 안전하지는 않고,"
note "정말 고정하려면 다이제스트(sha256:...)를 써야 한다."

section "7. 리소스 사용량 확인 (docker stats)"
note "stats 는 기본이 실시간 갱신 모드다. 로그로 남기려면 --no-stream 으로 1회만 출력한다."
note "다른 프로젝트 컨테이너의 사용량이 노출되지 않도록 이 실습 컨테이너만 대상으로 지정한다."
note "stats 는 ps 와 달리 --filter 를 받지 않아서, ps 로 추린 컨테이너를 인자로 넘긴다."
run 'docker run -d --name m1-stats-target ubuntu:22.04 sleep 120'
stats_m1 '^m1-'
note "MEM USAGE / LIMIT 의 LIMIT 이 호스트 전체 메모리로 표시된다."
note "별도 제한을 주지 않으면 컨테이너는 호스트 자원을 공유한다 — 격리는 자원 분할이 아니다."

section "8. 컨테이너 중지 / 재시작 / 삭제"
run 'docker stop m1-stats-target'
run 'docker ps -a --filter "name=m1-stats-target" --format "table {{.Names}}\t{{.Status}}"'
note "종료 코드에 주목: 137 = 128+9 즉 SIGKILL 로 강제 종료됐다는 뜻이다."
note "docker stop 은 먼저 SIGTERM 을 보내고 10초를 기다린 뒤 SIGKILL 한다."
note "컨테이너의 PID 1 은 직접 등록하지 않은 시그널을 무시하므로, sleep 은 SIGTERM 에"
note "반응하지 않고 10초 뒤 강제 종료된다. 실무에서 종료가 느린 컨테이너의 원인이 이것이다."
run 'docker start m1-stats-target'
run 'docker ps --filter "name=m1-stats-target" --format "table {{.Names}}\t{{.Status}}"'
note "start 는 삭제되지 않은 컨테이너를 다시 켜는 것이다. run 처럼 새로 만드는 것이 아니다."
run 'docker rm -f m1-stats-target'
run 'docker rm -f m1-hello'
run 'docker ps -a --filter "name=^m1-"'
note "위 목록이 비어 있으면 실습용 컨테이너가 모두 정리된 것이다."
