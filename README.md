# 코디세이 미션1 — 개발 워크스테이션 구축

터미널, Docker, Git/GitHub 를 세팅하고 실행 결과로 검증한 기록이다.
모든 명령은 입력과 출력을 함께 `logs/` 에 남겼고, 스크립트를 다시 돌리면 같은 결과가 나온다.
권한이 막히는 순간, 포트가 물려 실패하는 순간, 볼륨 없이 데이터가 사라지는 순간도 의도적으로 재현했다.

이 문서는 평가지의 항목 순서(항목 1~5)를 그대로 따르며, 각 문항마다 근거 로그와 상세 기록 위치를 함께 둔다.
본문 설명과 전체 실행 기록은 [`DETAILS.md`](DETAILS.md) 에 있다.

## 0. 한눈에 보기

| 항목 | 세부 문항 | 충족 | 비고 |
|---|---|---|---|
| 1. 기능 동작 검증 | 9 | 9 / 9 | 브라우저 접속은 `curl` 과 화면 캡처 양쪽 확보 |
| 2. 동작 구조 설계 | 2 | 2 / 2 | |
| 3. 핵심 기술 원리 적용 | 4 | 4 / 4 | |
| 4. 심층 인터뷰 | 3 | 3 / 3 | 포트 충돌은 실제 재현 로그 보유 |
| 5. 보너스 | — | Compose 4종 + SSH 키 | |

로그 10종 2,020줄, 스크립트 14종, GUI 캡처 4장을 근거로 둔다.
GUI 캡처는 CLI 로 대체할 수 없는 것만 남겼다(브라우저 접속 2회, 대화형 진입, exec/attach 비교, GitHub 연동).
캡처에도 로그와 같은 마스킹 기준을 적용했다. 터미널은 `PS1='$ '` 로 홈 경로와 계정명이 찍히지 않게 촬영했고,
브라우저 캡처는 프로필 아이콘의 계정 이름을 가렸다(주소창과 본문은 원본).

## 1. 실행 환경

Docker 는 호스트에서 돌려야 해서 환경이 셋으로 갈렸다([트러블슈팅 #3](#트러블슈팅)).
`sudo` 가 제한된 교육장이라 환경 B 는 OrbStack 을 썼다. 사용자 권한만으로 리눅스 VM 을 띄우므로
`docker` CLI 사용법은 달라지지 않는다.

| | A — Dev Container | B — macOS + OrbStack | C — Linux 호스트 |
|---|---|---|---|
| 담당 | 터미널·권한·Git (`01`~`03`) | Docker 본편 (`04`~`08`) | 포트 충돌·정리 (`10`, `11`) |
| OS / 쉘 | Ubuntu 22.04.3 / bash 5.1.16 | macOS 15.7.4 / zsh 5.9 | Ubuntu 22.04.3 / bash 5.1.16 |
| Docker / Git | 사용 불가 / 2.34.1 | 28.5.2 / 2.53.0 | 27.1.1 / 2.34.1 |

## 2. 재현 방법

```bash
git clone https://github.com/jwyssey/codyssey-mission1.git && cd codyssey-mission1
bash scripts/setup-workstation.sh                                          # 작성자·자격증명·Docker 점검
bash scripts/01-terminal-basics.sh 2>&1 | tee logs/01-terminal-basics.log  # 02~11 도 동일 형식
bash scripts/exit.sh --dry-run                                             # 퇴실 정리 — 먼저 확인
```

호스트 포트를 전부 환경변수로 받으므로 평가자의 머신에서 8080 이 막혀 있어도 스크립트를 고칠 필요가 없다.

```bash
PORT_A=9080 PORT_B=9081 PORT_C=9083 bash scripts/06-docker-build-run.sh
```

---

## 항목 1 — 기능 동작 검증

### 1-1. 터미널에서 기본 명령어로 폴더/파일 생성·이동·삭제를 수행한 흔적이 있는가

로그 [`logs/01-terminal-basics.log`](logs/01-terminal-basics.log) (220줄) · 상세 [DETAILS 5번](DETAILS.md#5-터미널-기본-조작)

| 요구 동작 | 사용한 명령 |
|---|---|
| 현재 위치 확인 | `pwd` |
| 목록 확인 (숨김 포함) | `ls`, `ls -a`, `ls -la` |
| 이동 | `cd <절대>`, `cd <상대>`, `cd ..` |
| 생성 | `mkdir -p`, `touch` |
| 내용 확인 | `cat`, `head`, `wc -l` |
| 복사 / 이동·이름변경 / 삭제 | `cp`, `cp -r` / `mv` / `rm`, `rm -r` |
| 탐색 | `find` |

로그에는 명령 입력(`$ ...`)과 출력이 함께 기록된다(`_common.sh` 의 `run()` 이 담당).

### 1-2. 파일 권한 변경 결과가 확인되는가

로그 [`logs/02-permissions.log`](logs/02-permissions.log) (215줄) · 상세 [DETAILS 6번](DETAILS.md#6-권한-실습-변경-전--변경-후)

변경 전후를 나란히 남겼고, 실패 출력까지 기록했다.

| 실험 | 대상 | 변경 | 관찰된 차이 |
|---|---|---|---|
| A | 파일 `hello.sh` | `644` → `755` → `000` | 실행 불가(exit 126) → 실행 성공 → 읽기까지 차단 |
| B | 디렉토리 `secret_dir` | `755` → `644` → `000` | 진입 가능 → 이름만 보이고 상세는 `?` → 목록조차 불가 |

실험 B 의 `644` 상태가 핵심 근거다. `r` 은 있고 `x` 가 없어 이름 목록은 읽히는데,
그 이름으로 stat 하는 것이 막혀 `ls -l` 의 상세가 전부 `-????????? ? ? ? ? inside.txt` 로 나온다.
root 는 `CAP_DAC_OVERRIDE` 로 권한 검사를 우회하므로 실습용 일반 사용자 `codyssey_test` 로 검증했다
([트러블슈팅 #2](DETAILS.md#ts2)).

### 1-3. `docker --version` 이 출력되고, Docker 가 동작 가능한 상태인가

로그 [`logs/04-docker-check.log`](logs/04-docker-check.log) 0~1번 섹션 · 상세 [DETAILS 9번](DETAILS.md#설치-및-데몬-확인)

CLI 존재와 데몬 연결을 나눠서 확인했다. CLI 가 있어도 데몬이 없으면 아무것도 못 하기 때문이다.

```bash
$ docker --version
Docker version 28.5.2, build ecc6942          # 환경 B (macOS + OrbStack)

$ docker info --format "Server Version: {{.ServerVersion}} / OS: {{.OperatingSystem}}"
Server Version: 28.5.2 / OS: OrbStack          # 데몬이 응답했다 = 동작 가능
```

환경 B(28.5.2)와 환경 C(27.1.1) 양쪽에서 확인했다. 환경 A(Dev Container)는 구조적으로 불가했고,
그 판단 근거는 [트러블슈팅 #3](DETAILS.md#ts3) 에 있다.

### 1-4. `docker run hello-world` 가 정상 실행되는가

로그 [`logs/04-docker-check.log`](logs/04-docker-check.log) 3번 섹션 · 상세 [DETAILS 9번](DETAILS.md#hello-world-실행--이미지가-없으면-자동으로-받아온다)

```bash
$ docker run --name m1-hello hello-world
Unable to find image 'hello-world:latest' locally     # 자동 pull
latest: Pulling from library/hello-world
Status: Downloaded newer image for hello-world:latest

Hello from Docker!
This message shows that your installation appears to be working correctly.
```

pull → run → 종료 전 과정이 로그에 남아 있다. 이어서 `docker ps` 에는 없고 `docker ps -a` 에만 남는 것까지
확인해 "종료 ≠ 삭제" 를 함께 보였다.

### 1-5. 이미지/컨테이너 목록 확인 및 정리 흔적이 있는가

로그 [`logs/11-docker-cleanup.log`](logs/11-docker-cleanup.log) (229줄, 이 항목 전용) ·
보조 [`logs/04`](logs/04-docker-check.log), [`logs/07`](logs/07-docker-mount-volume.log) ·
상세 [DETAILS 10번](DETAILS.md#10-이미지컨테이너-목록-확인-및-정리)

| 목록 확인 명령 | 무엇에 답하는가 |
|---|---|
| `docker images` | 어떤 이미지가 있는가 |
| `docker ps` | 지금 돌고 있는 것 |
| `docker ps -a` | 만들어진 적 있는 것 (종료 포함) |
| `docker volume ls` | 어떤 볼륨이 있는가 |
| `docker system df` | 무엇이 디스크를 차지하는가 (정리의 근거) |

정리는 성공뿐 아니라 거부되는 경우까지 남겼다.

| 명령 | 결과 |
|---|---|
| `docker rm <종료된 것>` | 삭제 |
| `docker rm <실행 중>` | 거부 — `container is running: stop the container before removing` |
| `docker stop` + `docker rm` | 삭제 |
| `docker rmi <사용 중 이미지>` | 거부 — `conflict: ... container ... is using its referenced image` |
| `docker rmi <중복 태그>` | `Untagged:` 만 출력, 본체는 남음 |
| `docker volume rm` | 삭제 |

거부 출력을 남긴 것이 요점이다. 정리에는 컨테이너 → 이미지 순서가 강제되며,
그 이유가 이미지-컨테이너 참조 관계라는 것을 로그가 직접 보여준다([항목 3-1](#3-1-이미지와-컨테이너의-차이를-빌드실행변경-관점에서-구분해-설명할-수-있는가)).

`prune` 계열은 일부러 실행하지 않았다. 같은 머신의 다른 프로젝트 산출물까지 지우기 때문이다
(`docker system df` 기준 이미지 28개 중 대부분이 이 실습과 무관). 정리는 항상 `name=^m1-` 로 대상을 좁혀서 한다.

### 1-6. Dockerfile 로 이미지 빌드가 가능한가

파일 [`docker/Dockerfile`](docker/Dockerfile) · 로그 [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log),
[`logs/10`](logs/10-port-conflict.log) 0번 섹션(환경 C 재빌드) ·
상세 [DETAILS 8번](DETAILS.md#8-커스텀-이미지-설계), [DETAILS 11번](DETAILS.md#커스텀-이미지-빌드-성공)

베이스는 `nginx:1.27-alpine` 이다. 태그를 `latest` 가 아니라 고정한 것이 핵심 선택이다.

| 커스텀 포인트 | 목적 |
|---|---|
| `LABEL` | 이미지 출처와 용도를 이미지 자체에 기록 |
| `ENV APP_ENV` / `NGINX_PORT` | 설정을 코드에서 분리, 재빌드 없이 변경 |
| 기본 설정 제거 + 템플릿 주입 | 베이스의 80 포트 블록 제거, 내 설정만 사용 |
| 정적 콘텐츠 교체 | 바인드 마운트 실습의 비교 대상 |
| `HEALTHCHECK` | "실행 중" 과 "정상 응답 중" 을 구분 |

빌드 결과가 이미지에 실제로 반영됐는지 `docker inspect` 로 `Labels` 와 `Env` 를 확인했다.
환경 B(28.5.2)와 환경 C(27.1.1)에서 같은 다이제스트, 같은 크기(48.2MB)로 빌드되는 것까지 확인해
태그 고정이 실제로 값을 하는 것을 보였다.

### 1-7. 매핑된 포트로 접속이 가능한가

로그 [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) · 상세 [DETAILS 11번](DETAILS.md#11-포트-매핑-및-접속-증거)

접속 성공 3회다(요구는 2회).

| 호스트 포트 | 컨테이너 포트 | 확인 | 결과 |
|---|---|---|---|
| 8080 | 8080 | `curl -i http://localhost:8080/healthz` | `HTTP/1.1 200 OK` / `ok` |
| 8081 | 8080 | `curl -i http://localhost:8081/healthz` | `HTTP/1.1 200 OK` / `ok` |
| 8083 | 9000 (`-e NGINX_PORT=9000`) | `curl -D - http://localhost:8083/` | `X-App-Env: prod` |

```bash
$ docker ps --filter "name=^m1-web" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
NAMES         STATUS                   PORTS
m1-web-8080   Up 5 seconds (healthy)   0.0.0.0:8080->8080/tcp
m1-web-8081   Up 5 seconds (healthy)   0.0.0.0:8081->8080/tcp
```

내부 포트는 둘 다 8080 인데 충돌하지 않는다. 응답에 컨테이너 호스트명을 실어 별개 인스턴스 2개임도 확인했다.

```bash
X-Served-By: ca80bfed6f54      # :8080
X-Served-By: 45fcd98b3916      # :8081
```

브라우저 접속 화면은 두 창을 나란히 띄워 한 장에 담았다. 주소창의 `:8080` 과 `:8081` 이 다르고
응답 내용은 동일한 것이 한눈에 보인다([상세](DETAILS.md#브라우저-접속-캡처)).

![포트 8080 / 8081 접속](docs/img/port-8080-8081.png)

### 1-8. Docker 볼륨 데이터가 컨테이너 삭제 후에도 유지되는가

로그 [`logs/07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) ·
상세 [DETAILS 13번 B](DETAILS.md#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다)

```bash
$ docker volume create m1-data
$ docker run -d --name m1-vol-1 -v m1-data:/data ubuntu:22.04 sleep infinity
$ docker exec m1-vol-1 bash -c "echo '영속성 테스트 데이터' > /data/hello.txt"
$ docker rm -f m1-vol-1                                        # 컨테이너 완전 삭제
$ docker volume ls                                             # 볼륨은 남아 있다
$ docker run -d --name m1-vol-2 -v m1-data:/data ubuntu:22.04 sleep infinity
$ docker exec m1-vol-2 cat /data/hello.txt
영속성 테스트 데이터                                             # 내용 그대로
```

대조 실험도 함께 했다. 볼륨 없이 컨테이너 내부(`/tmp`)에만 쓴 데이터는 삭제 후
`No such file or directory` 로 사라졌다. 두 실험을 나란히 두어 "볼륨이 있고 없고" 의 차이가 원인임을 분리했다.

바인드 마운트 검증(호스트 변경 전후 비교)은 [DETAILS 13번 A](DETAILS.md#a-바인드-마운트--호스트-변경이-즉시-반영된다) 에 있다.
재빌드도 재시작도 없이 호스트 파일 수정이 즉시 반영되고, 마운트 없는 대조군은 그대로였다.

### 1-9. Git 설정 및 GitHub 연동이 확인되는가

로그 [`logs/03-git-config.log`](logs/03-git-config.log) · 상세 [DETAILS 14번](DETAILS.md#14-git-설정-및-github-연동)

```bash
$ git config user.name          → jwyssey
$ git config init.defaultBranch → main
$ git branch --show-current     → main
$ git remote -v                 → origin  git@github.com:jwyssey/codyssey-mission1.git
$ git status -sb                → ## main...origin/main    (원격과 동일 = push 완료)
```

`git ls-remote` 는 로컬 캐시가 아니라 GitHub 서버에 매번 새로 조회하는 명령이므로,
그 출력이 로컬 `HEAD` 와 일치한다는 것이 인증과 연동이 성립했다는 직접 증거다.
Git 은 네트워크 없이도 도는 로컬 버전관리 도구이고, GitHub 는 그 저장소를 올려두고 PR·Issue 를 얹은 원격 협업 플랫폼이다.

![VS Code 와 GitHub 연동](docs/img/github-sync.png)

계정(Accounts) 메뉴 등록 화면 대신 이 증거를 쓴 이유는 [상세 기록](DETAILS.md#vs-code--github-연동-캡처)에 적었다.
요약하면 이 환경에는 GitHub 계정을 요구하는 확장이 없어 로그인 항목 자체가 노출되지 않았고,
계정을 등록하려면 설정 동기화를 켜야 해서 공용 머신에 세션이 남는다. 이는 이 저장소의 퇴실 정리 원칙과 충돌한다.

---

## 항목 2 — 동작 구조 설계

### 2-1. 프로젝트 디렉토리 구조를 어떤 기준으로 구성했는지 설명할 수 있는가

상세 [DETAILS 4번](DETAILS.md#4-저장소-구조와-구성-기준)

기준은 한 문장이다. 수명과 생산자가 다른 것은 섞지 않는다.

| 디렉토리 | 누가 만드는가 | 언제 바뀌는가 | 재생성 가능 |
|---|---|---|---|
| `scripts/` | 사람 | 절차를 바꿀 때만 | 불가 (원본) |
| `logs/` | 스크립트 | 실행할 때마다 | 가능 (재실행) |
| `docker/` | 사람 | 이미지를 바꿀 때만 | 불가 (원본) |
| `docs/img/` | 사람 (수동 캡처) | 화면이 바뀔 때만 | 불가 (원본) |

여기서 나온 실질적인 규칙 셋이다.

1. `scripts/NN-*.sh` 와 `logs/NN-*.log` 를 1:1 로 짝지었다. 번호가 곧 수행 순서이고,
   로그 파일명만으로 어떤 스크립트의 출력인지 알 수 있다.
2. `logs/` 는 버려도 되는 것으로 취급한다. 증거를 캡처가 아니라 "재실행 가능한 스크립트 + 그 출력" 으로
   만들었기 때문이다. 캡처는 재현이 안 되지만 스크립트는 된다.
3. 빌드 입력(`docker/`)과 빌드 결과(이미지)를 분리했다. 이미지는 저장소에 넣지 않는다.

`docker/` 내부도 같은 기준으로 `Dockerfile`(절차) / `nginx/`(설정) / `site/`(콘텐츠) 로 나눴다.
콘텐츠만 바뀔 때 설정을 건드리지 않기 위해서이고, 바인드 마운트로 `site/` 만 통째로 연결할 수 있는 것도 이 분리 덕분이다.

실습 산출물은 저장소 밖에 만든다(`$HOME/codyssey/practice`, `/tmp/codyssey/permission-practice`,
그리고 `m1-` 접두어 컨테이너·볼륨). 정리와 조회를 `name=^m1-` 하나로 통일하기 위한 규칙이다.

### 2-2. 포트/볼륨 설정을 어떤 방식으로 재현 가능하게 정리했는지 설명할 수 있는가

상세 [DETAILS 15번](DETAILS.md#15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법)

원칙은 환경에 따라 달라지는 값을 이미지에 굽지 않고 실행 시점에 주입하되,
그 주입 방법을 파일에 적어 버전관리 대상으로 만드는 것이다.

| 층 | 무엇이 정해지는가 | 바꾸려면 |
|---|---|---|
| 이미지 (빌드 시점) | 바뀌지 않는 것 — 베이스 이미지, `HEALTHCHECK` | 재빌드 |
| 컨테이너 (실행 시점) | 환경마다 다른 것 — `-p`, `-e`, `-v` | 옵션만 변경 |
| 스크립트 / Compose (호출 시점) | 사람이 고르는 것 — `PORT_A`, `HOST_PORT` | 변수만 변경 |

포트는 어느 층에도 하드코딩하지 않았다. `Dockerfile` 은 `ENV NGINX_PORT=8080` 으로 기본값만 두고,
실제 값은 nginx 설정 템플릿이 컨테이너 기동 시 `envsubst` 로 치환한다. 그래서 같은 이미지로 8080·8081·9000 을 모두 띄웠다.

```bash
PORT_A=9080 PORT_B=9081 PORT_C=9083 bash scripts/06-docker-build-run.sh
HOST_PORT=9082                      bash scripts/08-docker-compose.sh
PORT_X=9090 PORT_ALT=9091           bash scripts/10-port-conflict.sh
```

볼륨은 이름을 고정하고 호스트 경로는 계산한다.

| 방식 | 용도 | 재현 방법 |
|---|---|---|
| 바인드 마운트 | 개발 중 소스 반영 | 호스트 경로를 스크립트가 계산 (`REPO_ROOT`) |
| 명명 볼륨 | 영속 데이터 | 이름 `m1-data` 고정 — 어느 머신에서도 동일 |
| Compose 볼륨 | 서비스 구성 | `docker-compose.yml` 에 선언 |

```bash
# scripts/_common.sh — 절대경로를 쓰되 값은 런타임에 구한다
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
```

하드코딩된 절대경로(`/Users/이름/...`)는 남의 머신에서 깨지므로 쓰지 않았다.

---

## 항목 3 — 핵심 기술 원리 적용

### <a id="3-1-이미지와-컨테이너의-차이를-빌드실행변경-관점에서-구분해-설명할-수-있는가"></a>3-1. 이미지와 컨테이너의 차이를 "빌드/실행/변경" 관점에서 구분해 설명할 수 있는가

상세 [DETAILS 16-1](DETAILS.md#16-1-이미지와-컨테이너의-차이--빌드--실행--변경) ·
근거 로그 [`06`](logs/06-docker-build-run.log), [`07`](logs/07-docker-mount-volume.log), [`11`](logs/11-docker-cleanup.log)

| 관점 | 이미지 | 컨테이너 |
|---|---|---|
| 빌드 | `docker build` 로 만들어진다. 읽기 전용 레이어 | 빌드되지 않는다. 이미지에서 생성될 뿐 |
| 실행 | 실행되지 않는다. 디스크의 설계도 | 실행 주체. 이미지 위에 쓰기 레이어를 얹고 프로세스를 띄운다 |
| 변경 | 불변. 바꾸려면 재빌드 | 내부 변경은 자기 쓰기 레이어에만 쌓이고 이미지에 반영되지 않는다 |

이미지는 "무엇을 실행할지", 컨테이너는 "실행 중인 그것" 이다. 클래스와 인스턴스의 관계와 같다.

| # | 로그로 확인한 관찰 | 무엇을 증명하는가 |
|---|---|---|
| 1 | 컨테이너를 모두 지워도 `docker images` 에 이미지가 남고, 같은 이미지로 다시 띄울 수 있다 | 이미지가 컨테이너보다 오래 산다 |
| 2 | `:8080` 과 `:8081` 의 `X-Served-By` 가 다르다 | 하나의 이미지에서 여러 인스턴스 |
| 3 | 컨테이너 내부 `/tmp/temp.txt` 가 삭제 후 새 컨테이너에 없다 | 변경은 이미지로 돌아가지 않는다 |
| 4 | `docker rmi` 가 `container is using its referenced image` 로 거부된다 | 컨테이너에서 이미지로 향하는 참조 방향 |

"컨테이너에 들어가서 고쳤는데 재배포하니 사라졌다" 는 이 구조를 모를 때의 증상이다.
지속되어야 할 변경은 재빌드(이미지) 또는 볼륨(데이터) 중 하나로 가야 한다.

### 3-2. 컨테이너 내부 포트로 직접 접속할 수 없는 이유와 필요한 이유를 설명할 수 있는가

상세 [DETAILS 16-2](DETAILS.md#16-2-컨테이너-내부-포트로-왜-직접-접속할-수-없는가) ·
근거 로그 [`06`](logs/06-docker-build-run.log), [`08`](logs/08-docker-compose.log), [`10`](logs/10-port-conflict.log)

컨테이너는 자기 network namespace 를 가진다. 독립된 인터페이스, IP, 포트 공간이 따로 있다.
컨테이너가 8080 을 열었다는 것은 컨테이너의 네트워크 스택에서 연 것이고,
호스트의 `localhost:8080` 은 호스트 namespace 의 8080 이라 서로 만나지 않는다.

에러 문구가 이 구분을 그대로 보여준다.

```
Bind for 0.0.0.0:8080 failed: port is already allocated.
       ↑ 호스트 쪽 8080. 컨테이너 내부 8080 은 문제가 없었다.
```

같은 로그에서 내부 포트가 둘 다 8080 인 컨테이너 두 개가 공존한다. 내부 포트가 호스트 포트 공간과 별개이기 때문이다.
리눅스에서는 브리지 IP(예: `192.168.97.3`)로 직접 갈 수 있는 경우가 있지만, 그 IP 는 재시작마다 바뀌고
macOS/Windows 처럼 VM 을 거치는 환경에선 라우팅되지 않는다. 우연히 되는 경로이지 기댈 방법이 아니다.

포트 매핑이 해주는 일은 넷이다.

| # | 해결하는 것 |
|---|---|
| 1 | 안정적인 주소 — 컨테이너 IP 는 바뀌지만 호스트 포트는 내가 정한 값으로 고정된다 |
| 2 | 같은 내부 포트를 여러 컨테이너가 동시에 사용 — 앱마다 포트를 바꿔 빌드할 필요가 없다 |
| 3 | 공개 범위 통제 — `-p 127.0.0.1:8091:8080` 이면 외부에서 접근할 수 없다 |
| 4 | 명시적으로 열어야만 열림 — 매핑하지 않은 포트는 호스트에서 닫혀 있다 |

2번이 핵심이다. 포트 매핑이 없다면 컨테이너마다 다른 내부 포트로 이미지를 따로 빌드해야 하고,
그러면 "같은 이미지를 여러 번 실행해도 같은 결과" 라는 재현성의 전제가 무너진다.

### 3-3. 절대 경로/상대 경로를 어떤 상황에서 선택하는지 설명할 수 있는가

상세 [DETAILS 16-3](DETAILS.md#16-3-절대경로--상대경로는-언제-무엇을-고르는가) · 로그 [`01`](logs/01-terminal-basics.log)

절대경로는 `/` 부터 적어 현재 위치와 무관하게 항상 같은 대상을 가리킨다.
상대경로는 현재 위치 기준이라 어디서 실행하느냐에 따라 결과가 달라진다.
선택 기준은 "이 경로를 해석하는 시점에 현재 위치를 내가 통제하는가" 하나다. 통제 가능하면 상대경로, 불가능하면 절대경로다.

| 상황 | 선택 | 이유 |
|---|---|---|
| 스크립트가 참조하는 파일 | 절대경로 (계산) | 실행 위치를 호출자가 정한다 |
| cron / systemd / CI | 절대경로 | 시작 디렉토리가 `/` 나 홈일 수 있다 |
| `docker run -v` 호스트 경로 | 절대경로 필수 | 데몬이 해석한다. 내 현재 위치와 무관하다 |
| 설정 파일 안의 경로 | 절대경로 | 누가 어디서 읽을지 모른다 |
| 저장소 안 파일끼리의 참조 | 상대경로 | 저장소가 옮겨져도 관계가 유지된다 |
| 문서 안의 링크 | 상대경로 | 클론 위치와 GitHub 웹 양쪽에서 동작한다 |
| 손으로 치는 명령 | 상대경로 | 현재 위치를 내가 안다 |

이 저장소는 `REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"` 로
절대경로를 쓰되 값은 런타임에 구한다. 실제로 대소문자만 다른 경로가 Linux 와 macOS 에서 다른 대상을 가리키는
함정을 겪었다([트러블슈팅 #4](DETAILS.md#ts4)).

### 3-4. 파일 권한 숫자 표기(755, 644)가 어떤 규칙으로 결정되는지 설명할 수 있는가

상세 [DETAILS 16-4](DETAILS.md#16-4-권한-숫자-표기는-어떤-규칙으로-결정되는가) · 로그 [`02`](logs/02-permissions.log)

규칙은 "3비트를 묶어 8진수 한 자리로 쓴다" 하나다. 권한은 대상 3그룹(user/group/others) × 동작 3종(r/w/x) = 9비트다.
`r=4, w=2, x=1` 인 이유는 2진수 자릿값이기 때문이다(`rwx` = `111`₂ = `7`).

```
755 = 7(rwx) 5(r-x) 5(r-x)
644 = 6(rw-) 4(r--) 4(r--)
600 = 6(rw-) 0(---) 0(---)   # SSH 개인키
```

755/644 가 관행인 이유는 `x` 의 의미가 대상에 따라 다르기 때문이다.

| 대상 | `r` | `w` | `x` |
|---|---|---|---|
| 파일 | 내용 읽기 | 내용 수정 | 실행 |
| 디렉토리 | 이름 목록 읽기 | 파일 생성/삭제 | 진입, 내부 항목 stat |

디렉토리는 `x` 가 없으면 들어갈 수 없어 `755`, 일반 파일은 실행할 것이 아니므로 `x` 를 빼 `644`,
스크립트는 실행해야 하므로 `755` 를 준다. 실험에서 디렉토리를 `644` 로 만들자
이름 목록은 읽히는데 상세는 전부 `?` 로 나왔다. `r` 은 이름을 읽는 권한이고,
이름으로 한 발 더 들어가 정보를 얻으려면 `x` 가 필요하다.

숫자만으로 결정되지 않는다는 점도 함께 확인했다. 실제 접근 가능 여부는 누가 접근하는가(root 는 우회,
[트러블슈팅 #2](DETAILS.md#ts2))와 경로상의 모든 디렉토리 권한이 함께 작용한다.

---

## 항목 4 — 심층 인터뷰

### 4-1. "호스트 포트가 이미 사용 중" 이라 포트 매핑이 실패한다면, 어떤 순서로 원인을 진단할지 설명할 수 있는가

로그 [`logs/10-port-conflict.log`](logs/10-port-conflict.log) (203줄, 의도적으로 재현한 실패 경로) ·
스크립트 [`scripts/10-port-conflict.sh`](scripts/10-port-conflict.sh) ·
상세 [DETAILS 12번](DETAILS.md#12-포트-충돌-진단--실패-경로-재현), [DETAILS 17-1](DETAILS.md#17-1-호스트-포트가-이미-사용-중일-때-어떤-순서로-진단하는가)

우연히 만나 넘어가는 대신 일부러 충돌을 만들어 진단 과정을 로그로 남겼다.

```bash
$ docker run -d -p 8080:8080 --name m1-web-conflict codyssey-web:1.0
docker: Error response from daemon: driver failed programming external connectivity
on endpoint m1-web-conflict: Bind for 0.0.0.0:8080 failed: port is already allocated.
(exit code: 125)
```

진단 순서의 원칙은 확률이 높고 권한이 덜 드는 것부터다.

| 순서 | 확인 | 명령 | 왜 이 순서인가 |
|---|---|---|---|
| 0 | 에러 문구를 정확히 읽는다 | — | `Bind for 0.0.0.0:8080` — 어느 쪽 포트인지가 문구에 있다 |
| 1 | 도커가 쓰고 있는가 | `docker ps -a --filter publish=8080` | 가장 흔하고 `sudo` 가 필요 없다. 이름으로 내 것인지 판단한다 |
| 2 | 도커 밖 프로세스인가 | `ss -ltnp 'sport = :8080'` / `lsof -nP -iTCP:8080 -sTCP:LISTEN` | 1에서 안 나오면 여기. 이름을 보려면 `sudo` 가 필요하다 |
| 3 | 바인드 주소는 무엇인가 | `docker port <이름>` | `0.0.0.0` 인지 `127.0.0.1` 인지에 따라 충돌 여부가 갈린다 |
| 4 | 조치 선택 | 아래 표 | |

0단계를 따로 둔 이유는 이 에러에서 가장 흔한 실수가 컨테이너 내부 포트를 의심하는 것이기 때문이다.
문구가 `Bind for 0.0.0.0:8080` 이면 문제는 호스트 쪽이고 Dockerfile 은 관계가 없다.

2단계에서 실제로 함정에 걸렸고 로그에 남아 있다. `ss -ltnp` 의 Process 칸이 비어 나왔는데,
"아무도 안 쓴다" 가 아니라 "내 권한으로 못 본다" 는 뜻이었다. `docker-proxy` 는 root 소유이므로
`sudo ss -ltnp` 가 필요하다. 1단계를 먼저 두어야 하는 실질적인 이유가 이것이다.

| 상황 | 조치 |
|---|---|
| 선점한 것이 남의 것이거나 계속 필요하다 | 내 호스트 포트를 바꾼다 (`-p 8090:8080`, 왼쪽만) |
| 선점한 것이 내 것이고 불필요하다 | 비우고 다시 쓴다 (`docker rm -f`) |
| 어느 쪽인지 모른다 | 포트를 바꾼다. 남의 프로세스를 죽이는 건 조치가 아니라 사고다 |

기동에 실패한 컨테이너 객체를 지우는 것도 잊지 않는다. 실패해도 `Created` 로 남아 다음 시도에서 이름 충돌이 난다.
포트를 고쳤는데 다른 에러가 나서 혼란스러워지는 전형적인 지점이다.

예방 세 가지는 모두 로그에 실행 결과가 있다.

| 방법 | 명령 | 트레이드오프 |
|---|---|---|
| 공개 범위 축소 | `-p 127.0.0.1:8091:8080` | 외부 접근 불가 (공용 네트워크에서 안전) |
| 도커가 포트 선택 | `-P` | 충돌은 없지만 주소가 매번 바뀌어 문서화할 수 없다 |
| 스크립트가 변수로 받음 | `PORT_A=9080 bash ...` | 이 저장소의 선택. 재현성과 양립한다 |

### 4-2. 컨테이너 삭제 후 데이터가 사라진 경험이 있다면, 이를 방지하기 위한 대안을 설명할 수 있는가

로그 [`logs/07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) 4번 섹션 ·
상세 [DETAILS 17-2](DETAILS.md#17-2-컨테이너-삭제-후-데이터가-사라지는-것을-어떻게-막는가)

대조 실험으로 재현했다.

```bash
$ docker exec m1-novol-1 bash -c "echo '컨테이너 내부에만 저장' > /tmp/temp.txt"
$ docker rm -f m1-novol-1
$ docker run -d --name m1-novol-2 ubuntu:22.04 sleep infinity   # 같은 이미지
$ docker exec m1-novol-2 cat /tmp/temp.txt
cat: /tmp/temp.txt: No such file or directory                   # 사라졌다
```

컨테이너의 쓰기 계층은 컨테이너와 수명을 같이하고 `docker rm` 이 그 계층을 통째로 버린다.
즉 사라진 것이 아니라 처음부터 임시 공간에 쓴 것이다.

| # | 방법 | 언제 | 명령 |
|---|---|---|---|
| 1 | 명명 볼륨 | 운영 데이터(DB 등) | `-v m1-data:/data` |
| 2 | 바인드 마운트 | 개발 중 소스 반영 | `-v "$PWD/site":/usr/share/nginx/html` |
| 3 | Compose 에 선언 | 구성이 둘 이상이거나 팀과 공유할 때 | `volumes:` 블록 |
| 4 | 외부 저장소 | 여러 호스트가 공유할 때 | 오브젝트 스토리지 / 관리형 DB |

1번의 검증이 [항목 1-8](#1-8-docker-볼륨-데이터가-컨테이너-삭제-후에도-유지되는가) 이다.
1번과 2번의 차이는 아래와 같다.

| | 명명 볼륨 | 바인드 마운트 |
|---|---|---|
| 위치 | Docker 가 관리 | 내가 지정한 호스트 경로 |
| 이식성 | 높음 (이름만 같으면 된다) | 낮음 (그 경로가 있어야 한다) |
| 호스트에서 편집 | 불편 | 쉬움 |
| 용도 | 운영 데이터 보관 | 개발 중 소스 반영 |

놓치기 쉬운 세 가지도 함께 정리했다. 볼륨은 컨테이너를 지워도 남으므로 따로 지워야 하고
("컨테이너를 다 지웠는데 디스크가 안 줄어든다" 의 원인), 반대로 `docker rm -v` 와
`docker compose down -v` 는 볼륨까지 지운다. 그리고 볼륨은 백업이 아니다.
같은 호스트 디스크에 있으므로 호스트가 죽으면 같이 죽는다.

```bash
docker run --rm -v m1-data:/data -v "$PWD":/backup ubuntu \
  tar czf /backup/m1-data.tar.gz -C /data .
```

설계 원칙은 컨테이너를 언제든 지워도 되는 것으로 만들고, 지워지면 안 되는 것은 처음부터 컨테이너 밖에 두는 것이다.
이 전제가 서면 "삭제 후 데이터 소실" 이라는 상황 자체가 성립하지 않는다.

### 4-3. 이 미션에서 가장 어려웠던 지점과, 해결 과정(가설 → 확인 → 조치)을 근거와 함께 설명할 수 있는가

상세 [DETAILS 17-3](DETAILS.md#17-3-가장-어려웠던-지점) · 원본 기록 [트러블슈팅 #3](DETAILS.md#ts3)

가장 어려웠던 지점은 Dev Container 안에서 Docker 실습을 할 수 있는가였다.
나머지 문제는 명령을 고치면 해결됐지만, 이것은 "어디서 작업할 것인가" 라는 전제 자체를 다시 정해야 하는 문제였고
판단을 잘못하면 그 위에 쌓은 로그를 전부 버려야 했다.

| 단계 | 내용 | 근거 |
|---|---|---|
| 증상 | Dev Container 에 `docker` 도 `/var/run/docker.sock` 도 없다 | `which docker` 결과 없음 |
| 가설 1 | CLI 만 설치하면 된다 | |
| 확인 1 | 실패. CLI 는 데몬에 명령을 전달할 뿐인데 붙을 데몬이 없다 | |
| 가설 2 | 컨테이너 안에 엔진 설치 (DinD) | |
| 확인 2 | 구조적으로 불가능 | `CapEff:00000000a80425fb` 에 `CAP_SYS_ADMIN` 없음, `iptables` 없음, `/dev/net/tun` 없음 |
| 가설 3 | 호스트 소켓 연결, CLI 만 사용 (DooD) | |
| 확인 3 | 동작은 하지만 `-v` 경로가 호스트 기준으로 해석되어 바인드 마운트 검증이 불가능 | |
| 조치 | Docker 파트를 호스트에서 수행. `01`~`03` 은 Dev Container 에서 마무리 후 로그 이관 | |

핵심은 가설 3이 "되는데 안 쓴 것" 이라는 점이다. DooD 는 동작한다. 하지만 이번 미션의 핵심 검증 항목이
바인드 마운트인데, DooD 에서는 `-v $(pwd)/site:...` 의 경로를 데몬이 호스트 파일시스템에서 찾아 빈 디렉토리가 마운트된다.
"실행이 되는가" 가 아니라 "검증하려는 것을 검증할 수 있는가" 로 기준을 바꾼 것이 판단의 요점이다.

환경을 나눈 덕분에 같은 스크립트를 세 환경에서 돌리게 됐고, 그 과정에서 OS 의존 버그 2건을 잡았다.
`stat` 옵션 차이(GNU/BSD)와 macOS 대소문자 미구분으로 저장소를 지울 뻔한 건([트러블슈팅 #4](DETAILS.md#ts4))이다.
한 환경에서만 돌렸다면 둘 다 못 잡았다.

일반화하면, 도구가 안 될 때 설치 방법부터 찾는 것은 순서가 틀렸다. 먼저 왜 안 되는지 구조를 확인하고
(권한 집합, 필요한 커널 기능), 그 다음 우회로가 내 목적을 훼손하지 않는지를 본다.

---

## 항목 5 — 보너스

| 보너스 과제 | 확인 위치 | 로그 |
|---|---|---|
| Docker Compose 기초 (단일 서비스) | [DETAILS 13번 하단](DETAILS.md#보너스-docker-compose-검증-결과) | [`08`](logs/08-docker-compose.log) |
| Compose 멀티 컨테이너 + 컨테이너 간 통신 | 동일 | 동일 |
| Compose 운영 명령 (`up`/`down`/`ps`/`logs`) | 동일 | 동일 |
| 환경 변수로 포트/모드 변경 | [DETAILS 11번](DETAILS.md#환경변수로-컨테이너-내부-포트-변경-설정과-코드의-분리) | [`06`](logs/06-docker-build-run.log) |
| GitHub SSH 키 설정 | [DETAILS 14번 하단](DETAILS.md#보너스-ssh-키-인증-설정) | — |

Compose 는 웹 서버(`codyssey-web:1.0`)와 보조 서비스(`redis:7-alpine`)로 구성했고,
서비스 이름이 호스트명으로 등록되는 것을 양방향과 실패 케이스로 확인했다.

```bash
cache → web    : wget http://web:8080/healthz        → ok
web   → cache  : nc -z cache 6379                    → 연결 성공
격리 확인       : wget http://nosuchservice:8080/     → bad address (정상)
```

IP(`192.168.97.x`)는 재시작하면 바뀌므로 이름으로 접근해야 하는 이유까지 로그에 남겼다.
환경 변수로는 이미지를 재빌드하지 않고 `-e NGINX_PORT=9000 -e APP_ENV=prod` 로
nginx 가 여는 포트와 응답 헤더를 바꿔, 설정과 코드의 분리를 실행 결과로 확인했다.
SSH 는 ed25519 키를 생성해 GitHub 에 등록하고 인증 성공을 확인했으며,
한 머신에서 두 계정을 섞지 않기 위해 `includeIf` 로 폴더 단위 분리까지 구성했다.

---

## 트러블슈팅

5건 모두 문제 → 가설 → 확인 → 조치 → 배운 점 형식으로 기록했다([DETAILS 18번](DETAILS.md#18-트러블슈팅)).

| # | 문제 | 원인과 조치 |
|---|---|---|
| 1 | SSH 키 등록 후에도 `Permission denied` | `GIT_SSH_COMMAND` 는 git 이 읽는 변수라 `ssh` 직접 호출엔 무의미. 옵션을 `ssh` 에 직접 전달 |
| 2 | 권한 `000` 인데 파일이 읽힘 | root 가 `CAP_DAC_OVERRIDE` 로 검사 우회. 일반 사용자로 검증 |
| 3 | Dev Container 에서 Docker 실습이 가능한가 | DinD 는 `CAP_SYS_ADMIN` 부재, DooD 는 `-v` 가 호스트 기준이라 마운트 검증이 깨짐. 호스트에서 수행 |
| 4 | 퇴실 스크립트가 저장소를 지울 뻔함 | macOS(APFS) 대소문자 미구분으로 `~/codyssey` = `~/Codyssey`. 삭제 대상 축소 |
| 5 | `docker stats --filter` 가 없음 | 옵션만 지우면 다른 프로젝트 이름이 노출. `ps` 로 추려 인자로 전달 |

## 보안 처리

Public 저장소라 한 번 올라가면 되돌릴 수 없다는 전제로 처리했다.

- 최초 커밋으로 `.gitignore` 를 올려 `.env`, `*.pem`, `*.key`, 토큰 파일을 차단했다.
- `_common.sh` 의 `mask_home()` 이 로그의 `$HOME` 을 `~` 로, 저장소가 홈 밖이면 `<repo>` 로 치환한다.
- Docker 목록은 `--filter` 로 실습 대상만 조회한다. 그대로 두면 다른 프로젝트 이름이 전부 노출된다.
- 캡처도 같은 기준이다. 터미널은 `PS1='$ '` 로 촬영하고, 브라우저는 프로필의 계정명을 마스킹했다.
- 토큰과 개인키는 저장소가 아니라 그 머신에 남는다. `scripts/exit.sh` 가 회수한다.
