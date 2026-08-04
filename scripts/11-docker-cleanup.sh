#!/usr/bin/env bash
# 미션1 - 이미지/컨테이너 목록 확인 및 정리
#
# 사용법 (Docker 데몬이 붙은 호스트에서 실행):
#   bash scripts/11-docker-cleanup.sh 2>&1 | tee logs/11-docker-cleanup.log
#
# 왜 이 스크립트를 따로 두는가:
#   04~08 은 "만들고 확인하는" 쪽을 증명한다. 정리(rm/rmi)는 각 스크립트 끝에 흩어져 있어
#   "무엇이 지워지고 무엇이 남는가" 를 한 화면에서 볼 수 없다.
#   여기서는 정리만 따로 모아, 컨테이너를 지워도 이미지는 남고 / 이미지는 참조가 있으면
#   지워지지 않는다는 것을 목록 변화로 보여준다.
#   즉 "이미지(빌드 산출물) 와 컨테이너(실행 인스턴스) 는 수명이 다르다" 의 증거다.
#
# 안전 원칙:
#   이 스크립트는 이 저장소가 만든 것만 지운다 (m1- 접두어 컨테이너, codyssey-web 이미지).
#   docker image prune / system prune 은 같은 머신의 다른 프로젝트 산출물까지 지우므로
#   명령만 안내하고 실행하지 않는다.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

require_docker || exit 1
cleanup_m1

DEMO_TAG="codyssey-web:cleanup-demo"

section "0. 시작 상태 — 무엇이 있는지 먼저 센다"
note "목록 전체를 그대로 남기면 같은 머신의 다른 프로젝트 이름이 노출된다."
note "그래서 개수만 세고, 이름은 이 실습 대상(m1- / codyssey-web)만 출력한다."
run 'echo "전체 이미지 수: $(docker images -q | wc -l | tr -d " ")"'
run 'echo "전체 컨테이너 수(중지 포함): $(docker ps -aq | wc -l | tr -d " ")"'
run 'docker images codyssey-web'
run 'docker ps -a --filter "name=^m1-" --format "table {{.Names}}\t{{.Status}}"'

section "1. 준비 — 정리 대상 컨테이너를 만든다"
note "실행 중인 것 1개, 종료된 것 1개를 만들어 둔다. 상태에 따라 정리 방법이 다르기 때문이다."
if ! docker image inspect codyssey-web:1.0 >/dev/null 2>&1; then
  note "codyssey-web:1.0 이 없어 여기서 빌드한다. (06 스크립트와 같은 이미지)"
  run "cd '$DOCKER_DIR' && docker build -t codyssey-web:1.0 ."
fi
run 'docker run -d --name m1-clean-running codyssey-web:1.0'
run 'docker run --name m1-clean-exited ubuntu:22.04 echo "곧 종료된다"'

section "2. 목록 확인 — ps 와 ps -a 는 다른 질문에 답한다"
note "docker ps 는 '지금 돌고 있는 것', docker ps -a 는 '만들어진 적 있는 것' 을 보여준다."
run 'docker ps --filter "name=^m1-clean" --format "table {{.Names}}\t{{.Status}}"'
run 'docker ps -a --filter "name=^m1-clean" --format "table {{.Names}}\t{{.Status}}"'
note "종료된 컨테이너가 ps 에는 없고 ps -a 에만 있다 — 종료는 삭제가 아니다."

section "3. 컨테이너 정리 (1) — 종료된 것은 rm 으로 지운다"
run 'docker rm m1-clean-exited'
run 'docker ps -a --filter "name=^m1-clean" --format "table {{.Names}}\t{{.Status}}"'

section "4. 컨테이너 정리 (2) — 실행 중인 것은 rm 이 거부한다"
note "돌고 있는 컨테이너를 그냥 rm 하면 실패한다. 실수로 서비스를 내리는 것을 막는 장치다."
run 'docker rm m1-clean-running'
note "정지시킨 뒤 지우거나(stop + rm), 강제로 지운다(rm -f). 둘의 결과는 같다."
run 'docker stop m1-clean-running'
run 'docker rm m1-clean-running'
run 'docker ps -a --filter "name=^m1-clean" --format "table {{.Names}}\t{{.Status}}"'
note "위 목록이 비었으면 컨테이너는 모두 정리된 것이다."

section "5. 컨테이너를 다 지워도 이미지는 남는다"
note "여기가 핵심이다. 컨테이너는 이미지로부터 만들어진 실행 인스턴스일 뿐이다."
note "인스턴스를 전부 없애도 설계도(이미지)는 그대로 있어서 언제든 다시 만들 수 있다."
run 'docker images codyssey-web'
run 'docker run -d --name m1-clean-again codyssey-web:1.0'
run 'docker ps --filter "name=m1-clean-again" --format "table {{.Names}}\t{{.Status}}"'
note "지운 뒤에도 같은 이미지로 다시 띄웠다 — 이미지는 컨테이너보다 오래 산다."

section "6. 이미지 정리 (1) — 사용 중인 이미지는 삭제가 거부된다"
note "위에서 띄운 컨테이너가 codyssey-web:1.0 을 참조하고 있는 상태다."
run 'docker rmi codyssey-web:1.0'
note "이미지를 지우려면 그 이미지를 쓰는 컨테이너를 먼저 정리해야 한다는 뜻이다."

section "7. 이미지 정리 (2) — 태그 삭제와 이미지 삭제는 다르다"
note "같은 이미지에 태그를 하나 더 단다. 이미지 본체는 하나, 이름표만 둘이 된다."
run "docker tag codyssey-web:1.0 $DEMO_TAG"
run 'docker images codyssey-web --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}"'
note "IMAGE ID 가 같다. 디스크를 두 배로 쓰는 것이 아니라 이름만 두 개다."
note "이 상태에서 rmi 는 '이미지 삭제' 가 아니라 '태그 제거(Untagged)' 로 끝난다."
run "docker rmi $DEMO_TAG"
run 'docker images codyssey-web --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}"'
note "Untagged 만 출력되고 Deleted 가 없다 — 다른 태그가 아직 참조하므로 본체는 남는다."

section "8. 볼륨 정리 — 컨테이너와 따로 관리된다"
note "볼륨은 컨테이너를 지워도 남는다(07 스크립트에서 증명). 그래서 따로 지워야 한다."
run 'docker volume create m1-clean-vol'
run 'docker volume ls --filter "name=m1-" --format "table {{.Driver}}\t{{.Name}}"'
run 'docker volume rm m1-clean-vol'
run 'docker volume ls --filter "name=m1-clean-vol" --format "table {{.Driver}}\t{{.Name}}"'
note "위 목록이 헤더만 남았으면 삭제된 것이다."

section "9. 실행하지 않는 명령 — prune 계열"
cat <<'EOF'
  아래 명령들은 "이 저장소가 만든 것" 을 넘어 머신 전체를 건드린다.
  교육장 PC 는 공용이고 같은 머신에서 다른 작업이 돌고 있을 수 있으므로 실행하지 않는다.

      docker image prune -f          # 태그 없는(dangling) 이미지 전부
      docker container prune -f      # 중지된 컨테이너 전부
      docker volume prune -f         # 어디에도 연결되지 않은 볼륨 전부
      docker system prune -a         # 위 전부 + 사용되지 않는 이미지까지

  이 저장소의 정리는 대상을 이름으로 좁혀서 한다. 아래가 실제로 쓰는 형태다.

      docker rm -f $(docker ps -aq --filter "name=^m1-")
      docker volume rm $(docker volume ls -q --filter "name=^m1-")
      docker rmi codyssey-web:1.0

  퇴실 시 일괄 정리는 scripts/exit.sh 가 같은 원칙으로 수행한다.
EOF
printf '\n'

section "10. 디스크 사용량 — 정리의 근거"
note "무엇을 지울지 정하려면 무엇이 자리를 차지하는지부터 봐야 한다. 이 명령은 읽기 전용이다."
run 'docker system df'
note "RECLAIMABLE 이 '지우면 회수되는 용량' 이다. 0 이면 지울 것이 없다는 뜻이다."

section "11. 최종 정리 및 상태 확인"
run 'docker rm -f $(docker ps -aq --filter "name=^m1-") 2>/dev/null || echo "정리할 컨테이너가 없다"'
run 'docker ps -a --filter "name=^m1-" --format "table {{.Names}}\t{{.Status}}"'
run 'docker images codyssey-web --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}"'
note "컨테이너는 비었고 이미지는 남았다. 다음 실습에서 재빌드 없이 바로 쓸 수 있는 상태다."
note "이미지까지 지우려면: docker rmi codyssey-web:1.0"
