#!/usr/bin/env bash
# 미션1 - Docker 설치 점검 및 기본 운영 명령
#
# 사용법 (호스트에서 실행):
#   bash scripts/04-docker-check.sh 2>&1 | tee logs/04-docker-check.log

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

section "0. Docker 설치 및 데몬 점검"
note "CLI 존재 여부와 데몬 연결 여부는 별개다. CLI 는 데몬에 명령을 전달할 뿐이다."
run 'docker --version'
require_docker || exit 1
run 'docker compose version || docker-compose --version'

section "1. docker info — 데몬 상태 요약"
note "전체 출력이 길어서 핵심 항목만 추린다. 원본 전체는 docker info 로 확인 가능."
run 'docker info --format "Server Version: {{.ServerVersion}}
Operating System: {{.OperatingSystem}}
OSType/Arch: {{.OSType}}/{{.Architecture}}
CPUs: {{.NCPU}}
Total Memory: {{.MemTotal}}
Storage Driver: {{.Driver}}
Containers: {{.Containers}} (running {{.ContainersRunning}}, stopped {{.ContainersStopped}})
Images: {{.Images}}"'

section "2. 시작 시점의 이미지 / 컨테이너 목록"
run 'docker images'
run 'docker ps -a'

section "3. hello-world 실행"
note "이미지가 로컬에 없으면 자동으로 Docker Hub 에서 내려받는다(pull). 그 과정이 출력에 보인다."
run 'docker run --name m1-hello hello-world'

section "4. 이미지와 컨테이너의 분리 확인"
note "hello-world 컨테이너는 할 일을 마치고 종료됐지만 사라지지 않았다."
note "이미지는 '설계도', 컨테이너는 '그 설계도로 만든 실행 인스턴스'다."
note "종료된 컨테이너는 docker ps 에는 안 보이고 docker ps -a 에만 보인다."
run 'docker ps'
run 'docker ps -a --filter "name=m1-hello"'
run 'docker images'

section "5. 로그 확인 (docker logs)"
note "컨테이너가 종료된 뒤에도 표준출력이 보관되어 있다."
run 'docker logs m1-hello'

section "6. ubuntu 이미지 내려받기"
run 'docker pull ubuntu:22.04'
run 'docker images ubuntu'

section "7. 리소스 사용량 확인 (docker stats)"
note "stats 는 기본이 실시간 갱신 모드다. 로그로 남기려면 --no-stream 으로 1회만 출력한다."
run 'docker run -d --name m1-stats-target ubuntu:22.04 sleep 60'
run 'docker stats --no-stream'

section "8. 컨테이너 중지 / 재시작 / 삭제"
run 'docker stop m1-stats-target'
run 'docker ps -a --filter "name=m1-stats-target"'
run 'docker start m1-stats-target'
run 'docker ps --filter "name=m1-stats-target"'
run 'docker rm -f m1-stats-target'
run 'docker rm -f m1-hello'
run 'docker ps -a --filter "name=^m1-"'
note "위 목록이 비어 있으면 실습용 컨테이너가 모두 정리된 것이다."
