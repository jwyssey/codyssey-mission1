#!/usr/bin/env bash
# 미션1 - 컨테이너 실행 실습: 생명주기, attach vs exec
#
# 사용법 (호스트에서 실행):
#   bash scripts/05-docker-containers.sh 2>&1 | tee logs/05-docker-containers.log
#
# [주의] attach 의 핵심 동작(Ctrl+P Ctrl+Q 로 빠져나오기 / Ctrl+C 로 컨테이너까지 종료)은
# 대화형 입력이 필요해 스크립트로 재현할 수 없다. 해당 부분은 스크립트 마지막에
# 손으로 실행할 명령을 안내하며, 그 결과는 캡처로 문서에 첨부한다.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/_common.sh"

require_docker || exit 1
cleanup_m1

section "1. 컨테이너는 '주 프로세스'가 끝나면 종료된다"
note "컨테이너는 가상머신이 아니라 프로세스 하나를 감싼 것이다."
note "그 프로세스가 끝나면 컨테이너도 할 일이 없으므로 종료된다."
run 'docker run --name m1-oneshot ubuntu:22.04 echo "이 명령이 끝나면 컨테이너도 끝난다"'
run 'docker ps --filter "name=m1-oneshot"'
note "위 목록이 비어 있다 — 실행 중이 아니다. 아래 -a 에는 Exited 로 보인다."
run 'docker ps -a --filter "name=m1-oneshot" --format "table {{.Names}}\t{{.Status}}\t{{.Command}}"'

section "2. bash 를 줘도 입력이 없으면 즉시 끝난다"
note "-it 없이 bash 를 실행하면 표준입력이 없어 bash 가 바로 종료된다."
note "이것이 'docker run ubuntu bash 를 했는데 아무 일도 없었다' 의 원인이다."
run 'docker run --name m1-bash-notty ubuntu:22.04 bash'
run 'docker ps -a --filter "name=m1-bash-notty" --format "table {{.Names}}\t{{.Status}}"'

section "3. 컨테이너를 계속 살려두는 방법"
note "끝나지 않는 프로세스(sleep infinity)를 주 프로세스로 두면 컨테이너가 유지된다."
run 'docker run -d --name m1-keeper ubuntu:22.04 sleep infinity'
run 'docker ps --filter "name=m1-keeper" --format "table {{.Names}}\t{{.Status}}\t{{.Command}}"'

section "4. exec — 실행 중인 컨테이너에 '추가 프로세스'를 붙인다"
note "컨테이너 내부에 진입해 명령을 수행한다. 주 프로세스와 별개로 새 프로세스가 뜬다."
run 'docker exec m1-keeper ls /'
run 'docker exec m1-keeper bash -c "echo \"컨테이너 내부에서 실행: \$(hostname)\""'
run 'docker exec m1-keeper cat /etc/os-release | head -2'

note "exec 로 실행한 명령이 끝나도 컨테이너는 그대로 살아 있다:"
run 'docker ps --filter "name=m1-keeper" --format "table {{.Names}}\t{{.Status}}"'

note "컨테이너 내부에서 본 프로세스 목록 — 주 프로세스(sleep)가 PID 1 이다."
note "호스트의 init 이 아니라 내가 지정한 명령이 PID 1 인 것이 격리된 실행 환경의 증거다."
run 'docker exec m1-keeper ps -ef'

section "5. 격리 확인 — 컨테이너 안에서 만든 파일은 컨테이너 안에만 있다"
run 'docker exec m1-keeper bash -c "echo \"컨테이너 내부 데이터\" > /tmp/inside.txt && cat /tmp/inside.txt"'
run 'ls /tmp/inside.txt 2>&1 || echo "호스트에는 해당 파일이 없다 — 파일시스템이 격리되어 있다"'

section "6. 컨테이너를 지우면 안에 만든 데이터도 함께 사라진다"
note "이것이 볼륨(영속 스토리지)이 필요한 이유다. 07 스크립트에서 다룬다."
run 'docker rm -f m1-keeper'
run 'docker run -d --name m1-keeper ubuntu:22.04 sleep infinity'
run 'docker exec m1-keeper bash -c "cat /tmp/inside.txt 2>&1 || echo \"파일이 없다 — 이전 컨테이너와 함께 삭제됨\""'

section "7. attach vs exec — 정리"
cat <<'EOF'
  docker exec <컨테이너> <명령>
    - 실행 중인 컨테이너에 새 프로세스를 추가로 띄운다.
    - 그 명령이 끝나거나 내가 나가도 컨테이너의 주 프로세스는 영향을 받지 않는다.
    - 그래서 운영 중인 서비스를 들여다볼 때 안전하다.

  docker attach <컨테이너>
    - 새 프로세스를 만들지 않는다. 이미 돌고 있는 주 프로세스의
      표준입출력에 내 터미널을 연결한다.
    - 따라서 여기서 Ctrl+C 를 누르면 주 프로세스에 신호가 전달되고,
      주 프로세스가 죽으면 컨테이너도 종료된다.
    - 컨테이너를 살려둔 채 빠져나오려면 Ctrl+P, Ctrl+Q 를 쓴다.

  한 줄 요약: exec 는 "옆문으로 들어가기", attach 는 "운전석에 앉기".
EOF
printf '\n'

section "8. [손으로 실행할 부분] 대화형 진입 및 attach 관찰"
cat <<'EOF'
  아래 명령은 대화형 입력이 필요해 스크립트로 자동화할 수 없다.
  터미널에서 직접 실행하고, 화면을 캡처해 docs/img/ 에 저장한 뒤 README 에서 참조한다.

  [8-1] ubuntu 컨테이너에 대화형으로 진입 (미션 필수 항목)
      docker run -it --name m1-interactive ubuntu:22.04 bash
        (컨테이너 내부에서)  ls
        (컨테이너 내부에서)  echo "hello from container"
        (컨테이너 내부에서)  exit
      → exit 로 나오면 주 프로세스(bash)가 끝나므로 컨테이너도 종료된다.
      → 확인:  docker ps -a --filter "name=m1-interactive"

  [8-2] exec 로 진입 후 나오기 — 컨테이너는 유지된다
      docker rm -f m1-keeper 2>/dev/null
      docker run -dit --name m1-keeper ubuntu:22.04 bash
      docker exec -it m1-keeper bash
        (내부에서)  echo "exec 로 들어온 세션"
        (내부에서)  exit
      → exec 의 exit 는 "추가로 띄운 bash" 를 끝낼 뿐이다.
      → 확인:  docker ps --filter "name=m1-keeper"     ← 여전히 Up 이다

  [8-3] attach 로 붙은 뒤 exit — 컨테이너까지 종료된다
      docker attach m1-keeper
        (프롬프트가 나오면)  exit
      → attach 는 PID 1 인 bash 에 직접 붙으므로, 그 bash 를 끝내면 컨테이너도 끝난다.
      → 확인:  docker ps -a --filter "name=m1-keeper"  ← Exited 로 바뀐다

      주의: Ctrl+C 로는 종료되지 않는다. attach 는 SIGINT 를 PID 1 에 전달하지만
            PID 1 은 핸들러를 등록하지 않은 시그널을 무시한다(커널이 전달하지 않는다).
            docker stop 이 sleep 컨테이너에서 10초를 기다렸다가 Exited(137) 로
            끝나는 것과 같은 원리다. 살려둔 채 빠져나오려면 Ctrl+P, Ctrl+Q 를 쓴다.

  [8-4] 정리
      docker rm -f m1-keeper m1-interactive
EOF
printf '\n'

section "9. 현재 상태 및 정리"
run 'docker ps -a --filter "name=^m1-" --format "table {{.Names}}\t{{.Status}}"'
note "8번 항목을 손으로 진행하려면 m1-keeper 를 남겨둔다. 모두 정리하려면 아래를 실행한다:"
echo '    docker rm -f $(docker ps -aq --filter "name=^m1-")'
printf '\n'
