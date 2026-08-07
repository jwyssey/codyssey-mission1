# 코디세이 미션 1 — 개발 워크스테이션 구축

터미널, Docker, Git/GitHub 환경을 직접 구성하고 **실행 결과로 검증한 기록**입니다.

단순히 “명령이 실행된다”는 수준에서 끝내지 않고, 권한 오류·포트 충돌·컨테이너 삭제 후 데이터 유실처럼 실제로 자주 만나는 실패 상황도 의도적으로 재현했습니다. 모든 실습은 **재실행 가능한 스크립트 + 입력/출력 로그**로 남겼습니다.

> 상세 설명과 전체 실행 기록은 [`DETAILS.md`](DETAILS.md)에 있습니다.

---

## 한눈에 보기

| 평가 항목 | 결과 | 핵심 근거 |
|---|---:|---|
| 1. 기능 동작 검증 | **9 / 9** | 터미널, 권한, Docker, 포트, 볼륨, Git/GitHub |
| 2. 동작 구조 설계 | **2 / 2** | 디렉토리 구조, 포트/볼륨 재현성 |
| 3. 핵심 기술 원리 | **4 / 4** | 이미지/컨테이너, 포트, 경로, 권한 |
| 4. 심층 인터뷰 | **3 / 3** | 포트 충돌·데이터 유실·환경 제약 실재현 |
| 5. 보너스 | **완료** | Compose 4종 + GitHub SSH 키 |

**근거 자료**

- 로그 **10종 / 2,020줄**
- 자동화 스크립트 **14종**
- GUI 캡처 **4장**
- Docker 실습은 서로 다른 두 호스트 환경에서 교차 확인

GUI 캡처는 CLI로 대체하기 어려운 항목만 남겼습니다. 터미널 홈 경로·계정명, 브라우저 프로필 정보 등은 공개 저장소 기준으로 마스킹했습니다.

---

## 목차

- [빠르게 재현하기](#빠르게-재현하기)
- [실행 환경](#실행-환경)
- [저장소 구조](#저장소-구조)
- [1. 기능 동작 검증](#1-기능-동작-검증)
- [2. 동작 구조 설계](#2-동작-구조-설계)
- [3. 핵심 기술 원리](#3-핵심-기술-원리)
- [4. 심층 인터뷰](#4-심층-인터뷰)
- [5. 보너스](#5-보너스)
- [트러블슈팅 요약](#트러블슈팅-요약)
- [보안 처리](#보안-처리)
- [증거 자료 바로가기](#증거-자료-바로가기)

---

## 빠르게 재현하기

```bash
git clone https://github.com/jwyssey/codyssey-mission1.git
cd codyssey-mission1

# 작성자 / 자격증명 / Docker 환경 점검
bash scripts/setup-workstation.sh

# 예: 터미널 기본 실습
bash scripts/01-terminal-basics.sh 2>&1 | tee logs/01-terminal-basics.log

# 퇴실 정리 전 dry-run
bash scripts/exit.sh --dry-run
```

호스트 포트는 환경변수로 바꿀 수 있습니다. 평가자의 머신에서 `8080`이 이미 사용 중이어도 스크립트를 수정할 필요가 없습니다.

```bash
PORT_A=9080 PORT_B=9081 PORT_C=9083 \
  bash scripts/06-docker-build-run.sh
```

---

## 실행 환경

Docker를 Dev Container 내부에서 억지로 구동하지 않고, **검증 목적에 맞는 환경으로 역할을 분리**했습니다.

| 환경 | 용도 | OS / Shell | Docker / Git |
|---|---|---|---|
| **A — Dev Container** | 터미널·권한·Git (`01`~`03`) | Ubuntu 22.04.3 / bash 5.1.16 | Docker 사용 불가 / Git 2.34.1 |
| **B — macOS + OrbStack** | Docker 본편 (`04`~`08`) | macOS 15.7.4 / zsh 5.9 | Docker 28.5.2 / Git 2.53.0 |
| **C — Linux 호스트** | 포트 충돌·정리 (`10`, `11`) | Ubuntu 22.04.3 / bash 5.1.16 | Docker 27.1.1 / Git 2.34.1 |

교육장 환경에서 `sudo`가 제한되어 있어 환경 B는 OrbStack을 사용했습니다. 사용자 권한으로 Linux VM을 띄우지만 `docker` CLI 사용 방식은 동일합니다.

왜 환경을 나눴는지는 [트러블슈팅 #3](DETAILS.md#ts3)에 정리했습니다.

---

## 저장소 구조

기준은 하나입니다.

> **수명과 생산자가 다른 것은 서로 섞지 않는다.**

```text
.
├── docker/          # 사람이 관리하는 이미지 빌드 입력
│   ├── Dockerfile
│   ├── nginx/
│   └── site/
├── scripts/         # 재현 가능한 실습 절차
├── logs/            # 스크립트 실행 결과
├── docs/img/        # CLI로 대체하기 어려운 화면 증거
├── DETAILS.md       # 상세 설명 / 인터뷰 답변 / 트러블슈팅
└── README.md        # 평가자가 먼저 보는 요약 문서
```

| 디렉토리 | 생산자 | 변경 시점 | 재생성 |
|---|---|---|---|
| `scripts/` | 사람 | 절차가 바뀔 때 | 불가 |
| `logs/` | 스크립트 | 실행할 때마다 | 가능 |
| `docker/` | 사람 | 이미지 구성이 바뀔 때 | 불가 |
| `docs/img/` | 사람 | 화면 증거가 바뀔 때 | 불가 |

`scripts/NN-*.sh`와 `logs/NN-*.log`는 번호를 맞춰 1:1로 대응시켰습니다.

상세: [`DETAILS.md` 4번](DETAILS.md#4-저장소-구조와-구성-기준)

---

# 1. 기능 동작 검증

## 평가 항목 맵

| 문항 | 검증 내용 | 핵심 근거 |
|---|---|---|
| **1-1** | 터미널 기본 명령 | [`logs/01-terminal-basics.log`](logs/01-terminal-basics.log) |
| **1-2** | 파일/디렉토리 권한 | [`logs/02-permissions.log`](logs/02-permissions.log) |
| **1-3** | Docker CLI + 데몬 | [`logs/04-docker-check.log`](logs/04-docker-check.log) |
| **1-4** | `hello-world` 실행 | [`logs/04-docker-check.log`](logs/04-docker-check.log) |
| **1-5** | 이미지/컨테이너 조회·정리 | [`logs/11-docker-cleanup.log`](logs/11-docker-cleanup.log) |
| **1-6** | Dockerfile 빌드 | [`docker/Dockerfile`](docker/Dockerfile), [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) |
| **1-7** | 포트 매핑 접속 | [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) |
| **1-8** | 볼륨 영속성 | [`logs/07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) |
| **1-9** | Git/GitHub 연동 | [`logs/03-git-config.log`](logs/03-git-config.log) |

---

### 1-1. 터미널 기본 명령어

`pwd`, `ls`, `cd`, `mkdir`, `touch`, `cat`, `cp`, `mv`, `rm`, `find` 등을 실제 파일/디렉토리에 적용했습니다.

| 목적 | 사용 명령 |
|---|---|
| 위치·목록 확인 | `pwd`, `ls`, `ls -a`, `ls -la` |
| 이동 | `cd <절대경로>`, `cd <상대경로>`, `cd ..` |
| 생성 | `mkdir -p`, `touch` |
| 내용 확인 | `cat`, `head`, `wc -l` |
| 복사·이동·삭제 | `cp`, `cp -r`, `mv`, `rm`, `rm -r` |
| 탐색 | `find` |

입력 명령과 출력은 모두 로그에 함께 기록됩니다.

**근거:** [`logs/01-terminal-basics.log`](logs/01-terminal-basics.log) · [상세](DETAILS.md#5-터미널-기본-조작)

---

### 1-2. 권한 변경과 실패 케이스

단순히 `chmod`를 실행하는 데 그치지 않고 **변경 전 → 변경 후 → 실패 출력**까지 비교했습니다.

| 실험 | 변경 | 관찰 |
|---|---|---|
| 파일 `hello.sh` | `644 → 755 → 000` | 실행 불가 → 실행 성공 → 읽기까지 차단 |
| 디렉토리 `secret_dir` | `755 → 644 → 000` | 정상 진입 → 이름만 확인 가능 → 목록도 불가 |

특히 디렉토리를 `644`로 만들었을 때 `r`은 있지만 `x`가 없어 이름 목록은 읽을 수 있으나 상세 정보 조회는 실패했습니다.

```text
-????????? ? ? ? ? inside.txt
```

root는 `CAP_DAC_OVERRIDE`로 일반 권한 검사를 우회할 수 있어, 실습용 일반 사용자 `codyssey_test`로 다시 검증했습니다.

**근거:** [`logs/02-permissions.log`](logs/02-permissions.log) · [상세](DETAILS.md#6-권한-실습-변경-전--변경-후)

---

### 1-3 ~ 1-4. Docker 설치·데몬·hello-world

CLI가 존재하는 것과 실제 Docker 데몬이 동작하는 것을 따로 확인했습니다.

```bash
$ docker --version
Docker version 28.5.2, build ecc6942

$ docker info --format "Server Version: {{.ServerVersion}} / OS: {{.OperatingSystem}}"
Server Version: 28.5.2 / OS: OrbStack
```

`hello-world` 실행에서는 이미지가 없을 경우 자동으로 pull되고, 컨테이너가 실행된 뒤 종료되는 전체 흐름을 확인했습니다.

```text
Unable to find image 'hello-world:latest' locally
Status: Downloaded newer image for hello-world:latest

Hello from Docker!
This message shows that your installation appears to be working correctly.
```

종료된 컨테이너가 `docker ps`에는 없지만 `docker ps -a`에는 남는 것도 함께 확인했습니다.

**근거:** [`logs/04-docker-check.log`](logs/04-docker-check.log) · [상세](DETAILS.md#설치-및-데몬-확인)

---

### 1-5. 이미지·컨테이너·볼륨 조회와 안전한 정리

조회 범위를 먼저 확인하고, 정상 삭제뿐 아니라 **삭제가 거부되는 상황**도 기록했습니다.

```bash
docker images
docker ps
docker ps -a
docker volume ls
docker system df
```

| 시도 | 결과 |
|---|---|
| 종료된 컨테이너 `docker rm` | 삭제 성공 |
| 실행 중 컨테이너 `docker rm` | 거부 |
| `docker stop` 후 `docker rm` | 삭제 성공 |
| 사용 중 이미지 `docker rmi` | 참조 때문에 거부 |
| 중복 태그 제거 | `Untagged`만 수행 |
| `docker volume rm` | 볼륨 삭제 |

`docker system prune`은 다른 프로젝트 자원까지 지울 수 있어 사용하지 않았습니다. 정리 대상은 `m1-` 접두어로 좁혔습니다.

**근거:** [`logs/11-docker-cleanup.log`](logs/11-docker-cleanup.log) · [상세](DETAILS.md#10-이미지컨테이너-목록-확인-및-정리)

---

### 1-6. Dockerfile 빌드

베이스 이미지는 `nginx:1.27-alpine`으로 고정했습니다.

| 구성 | 목적 |
|---|---|
| `LABEL` | 이미지 출처·용도 기록 |
| `ENV APP_ENV`, `NGINX_PORT` | 실행 환경 설정 분리 |
| nginx 템플릿 | 기동 시 `envsubst`로 포트 치환 |
| 정적 콘텐츠 교체 | 바인드 마운트 비교용 |
| `HEALTHCHECK` | 프로세스 실행과 서비스 정상 응답 구분 |

환경 B와 C에서 같은 구성으로 다시 빌드해 동일 다이제스트·크기를 확인했습니다.

**근거:** [`docker/Dockerfile`](docker/Dockerfile) · [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) · [상세](DETAILS.md#8-커스텀-이미지-설계)

---

### 1-7. 포트 매핑과 접속

같은 컨테이너 내부 포트 `8080`을 서로 다른 호스트 포트에 연결했습니다. 접속 성공은 **3회**로, 평가 요구 기준(2회)을 넘겼습니다.

| 호스트 | 컨테이너 | 검증 |
|---:|---:|---|
| `8080` | `8080` | `/healthz` → `200 OK` |
| `8081` | `8080` | `/healthz` → `200 OK` |
| `8083` | `9000` | `NGINX_PORT=9000`, `X-App-Env: prod` |

```bash
$ docker ps --filter "name=^m1-web" \
  --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

NAMES         STATUS                   PORTS
m1-web-8080   Up 5 seconds (healthy)   0.0.0.0:8080->8080/tcp
m1-web-8081   Up 5 seconds (healthy)   0.0.0.0:8081->8080/tcp
```

응답의 `X-Served-By` 값도 달라 같은 이미지에서 생성된 **서로 다른 컨테이너 인스턴스**임을 확인했습니다.

![포트 8080 / 8081 접속](docs/img/port-8080-8081.png)

**근거:** [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) · [상세](DETAILS.md#11-포트-매핑-및-접속-증거)

---

### 1-8. Docker 볼륨 영속성

컨테이너를 삭제한 뒤 새 컨테이너에서 같은 볼륨을 마운트해 데이터가 유지되는지 확인했습니다.

```bash
docker volume create m1-data

docker run -d --name m1-vol-1 \
  -v m1-data:/data ubuntu:22.04 sleep infinity

docker exec m1-vol-1 \
  bash -c "echo '영속성 테스트 데이터' > /data/hello.txt"

docker rm -f m1-vol-1

docker run -d --name m1-vol-2 \
  -v m1-data:/data ubuntu:22.04 sleep infinity

docker exec m1-vol-2 cat /data/hello.txt
# 영속성 테스트 데이터
```

대조군에서는 볼륨 없이 `/tmp`에 저장한 파일이 컨테이너 삭제 후 사라지는 것도 확인했습니다.

**근거:** [`logs/07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) · [상세](DETAILS.md#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다)

---

### 1-9. Git / GitHub 연동

```bash
git config user.name
git config init.defaultBranch
git branch --show-current
git remote -v
git status -sb
git ls-remote
```

`git ls-remote`로 GitHub 원격 저장소를 직접 조회하고 로컬 `HEAD`와 비교해 인증·연동 상태를 검증했습니다.

```text
main...origin/main
```

![VS Code와 GitHub 연동](docs/img/github-sync.png)

계정(Accounts) 메뉴 등록 화면 대신 이 증거를 사용했습니다. 이 환경에는 GitHub 계정을 요구하는 확장이 없어 로그인 항목 자체가 노출되지 않았고, 계정을 등록하려면 설정 동기화를 켜야 해서 공용 머신에 세션이 남기 때문입니다. 이는 이 저장소의 퇴실 정리 원칙과 충돌합니다.

**근거:** [`logs/03-git-config.log`](logs/03-git-config.log) · [상세](DETAILS.md#14-git-설정-및-github-연동) · [캡처 선택 근거](DETAILS.md#vs-code--github-연동-캡처)

---

# 2. 동작 구조 설계

## 2-1. 디렉토리 구성 기준

구조를 나눈 기준은 **수명과 생산자**입니다.

- `scripts/`: 사람이 작성하는 재현 절차
- `logs/`: 스크립트가 생성하는 실행 증거
- `docker/`: 이미지 빌드 입력
- `docs/img/`: 수동으로만 확보 가능한 화면 증거

실습 중 생성되는 임시 산출물은 저장소 밖에 두고, Docker 리소스는 `m1-` 접두어로 통일했습니다.

이 덕분에 조회와 정리를 `name=^m1-` 기준으로 안전하게 제한할 수 있습니다.

**상세:** [`DETAILS.md` 4번](DETAILS.md#4-저장소-구조와-구성-기준)

---

## 2-2. 포트와 볼륨의 재현성

환경마다 달라지는 값은 이미지에 굽지 않고 **실행 시점에 주입**합니다.

| 층 | 역할 | 변경 방법 |
|---|---|---|
| 이미지 | 베이스, 헬스체크 등 불변 구성 | 재빌드 |
| 컨테이너 | `-p`, `-e`, `-v` 같은 환경별 값 | 실행 옵션 |
| 스크립트 / Compose | 사람이 선택하는 포트·경로 | 환경변수 |

```bash
PORT_A=9080 PORT_B=9081 PORT_C=9083 \
  bash scripts/06-docker-build-run.sh

HOST_PORT=9082 \
  bash scripts/08-docker-compose.sh
```

호스트 절대경로는 하드코딩하지 않고 런타임에 계산합니다.

```bash
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
```

**상세:** [`DETAILS.md` 15번](DETAILS.md#15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법)

---

# 3. 핵심 기술 원리

## 3-1. 이미지와 컨테이너

| 관점 | 이미지 | 컨테이너 |
|---|---|---|
| 빌드 | `docker build` 결과 | 이미지에서 생성 |
| 실행 | 실행되지 않는 읽기 전용 설계도 | 실제 프로세스를 실행 |
| 변경 | 바꾸려면 재빌드 | 쓰기 레이어에만 쌓임 |

로그로 확인한 핵심 관찰:

1. 컨테이너를 모두 삭제해도 이미지는 남는다.
2. 한 이미지에서 여러 컨테이너를 만들 수 있다.
3. 컨테이너 내부 변경은 새 컨테이너에 이어지지 않는다.
4. 사용 중 이미지는 참조 관계 때문에 삭제가 거부된다.

> 지속되어야 할 변경은 **이미지 재빌드** 또는 **볼륨 저장** 중 하나로 이동해야 합니다.

**상세:** [`DETAILS.md` 16-1](DETAILS.md#16-1-이미지와-컨테이너의-차이--빌드--실행--변경)

---

## 3-2. 컨테이너 포트와 호스트 포트

컨테이너는 별도의 network namespace를 사용합니다.

따라서 컨테이너의 `8080`과 호스트의 `localhost:8080`은 같은 포트 번호라도 **서로 다른 네트워크 공간**입니다.

```text
Bind for 0.0.0.0:8080 failed: port is already allocated.
         ↑ 호스트 포트
```

포트 매핑은 다음을 해결합니다.

- 안정적인 호스트 접근 주소 제공
- 같은 내부 포트를 쓰는 컨테이너 여러 개 동시 실행
- `127.0.0.1` 등으로 공개 범위 제한
- 매핑한 포트만 명시적으로 노출

**상세:** [`DETAILS.md` 16-2](DETAILS.md#16-2-컨테이너-내부-포트로-왜-직접-접속할-수-없는가)

---

## 3-3. 절대경로와 상대경로

선택 기준은 하나입니다.

> **경로가 해석되는 시점의 현재 디렉토리를 내가 통제할 수 있는가?**

| 상황 | 선택 |
|---|---|
| 스크립트 내부 파일 참조 | 계산된 절대경로 |
| cron / systemd / CI | 절대경로 |
| `docker run -v` 호스트 경로 | 절대경로 |
| 저장소 내부 링크 | 상대경로 |
| 문서 링크 | 상대경로 |
| 사람이 현재 위치를 알고 입력 | 상대경로 |

**상세:** [`DETAILS.md` 16-3](DETAILS.md#16-3-절대경로--상대경로는-언제-무엇을-고르는가)

---

## 3-4. 권한 숫자 `755`, `644`

권한은 `user / group / others` 각각에 대해 `r / w / x`를 3비트로 표현합니다.

```text
r = 4
w = 2
x = 1

755 = rwx r-x r-x
644 = rw- r-- r--
600 = rw- --- ---   # 예: SSH 개인키
```

파일과 디렉토리에서 `x` 의미가 다릅니다.

| 대상 | `r` | `w` | `x` |
|---|---|---|---|
| 파일 | 읽기 | 수정 | 실행 |
| 디렉토리 | 이름 목록 | 생성·삭제 | 진입·내부 항목 조회 |

**상세:** [`DETAILS.md` 16-4](DETAILS.md#16-4-권한-숫자-표기는-어떤-규칙으로-결정되는가)

---

# 4. 심층 인터뷰

## 4-1. 호스트 포트 충돌 진단 순서

포트 충돌은 실제로 의도적으로 재현했습니다.

```text
Bind for 0.0.0.0:8080 failed: port is already allocated.
```

진단 순서는 **확률이 높고 권한이 덜 필요한 것부터** 잡았습니다.

| 순서 | 확인 | 명령 |
|---:|---|---|
| 0 | 에러 문구 확인 | `Bind for 0.0.0.0:8080` |
| 1 | Docker가 쓰는지 확인 | `docker ps -a --filter publish=8080` |
| 2 | 호스트 프로세스 확인 | `ss -ltnp`, `lsof -nP -iTCP:8080 -sTCP:LISTEN` |
| 3 | 실제 바인드 주소 확인 | `docker port <name>` |
| 4 | 포트 변경 또는 내 컨테이너 정리 | `-p 8090:8080`, `docker rm -f` |

2단계에서는 실제로 함정에 걸렸고, 그 과정이 로그에 남아 있습니다. `ss -ltnp`의 Process 칸이 비어 나왔는데 이는 “아무도 쓰지 않는다”가 아니라 “내 권한으로는 보이지 않는다”는 뜻이었습니다. `docker-proxy`는 root 소유라 `sudo ss -ltnp`가 필요합니다. 1단계(Docker 조회)를 먼저 두는 실질적인 이유가 여기에 있습니다.

실행 실패 후 `Created` 상태의 컨테이너가 남을 수 있으므로, 다음 시도 전에 이름 충돌까지 함께 정리합니다.

**근거:** [`logs/10-port-conflict.log`](logs/10-port-conflict.log) · [`scripts/10-port-conflict.sh`](scripts/10-port-conflict.sh) · [상세](DETAILS.md#17-1-호스트-포트가-이미-사용-중일-때-어떤-순서로-진단하는가)

---

## 4-2. 컨테이너 삭제 후 데이터 유실 방지

컨테이너의 쓰기 레이어는 컨테이너와 수명을 같이합니다.

따라서 지워지면 안 되는 데이터는 처음부터 컨테이너 밖으로 분리해야 합니다.

| 방법 | 적합한 상황 |
|---|---|
| Named Volume | DB 등 지속 데이터 |
| Bind Mount | 개발 중 소스 즉시 반영 |
| Compose Volume | 팀 공유·멀티 서비스 |
| 외부 저장소 | 여러 호스트가 공유하는 데이터 |

> **볼륨은 영속 저장소이지 백업은 아닙니다.**

같은 호스트 디스크에 있으므로 중요한 데이터는 별도 백업이 필요합니다.

**근거:** [`logs/07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) · [상세](DETAILS.md#17-2-컨테이너-삭제-후-데이터가-사라지는-것을-어떻게-막는가)

---

## 4-3. 가장 어려웠던 문제: Dev Container 안에서 Docker를 쓸 수 있는가

이 문제는 단순 명령 오류가 아니라 **실습 환경 자체의 전제**를 다시 판단해야 하는 문제였습니다.

| 단계 | 내용 | 확인 결과 |
|---|---|---|
| 증상 | Dev Container에 `docker`와 `/var/run/docker.sock`이 없음 | `which docker` 결과 없음 |
| 가설 1 | Docker CLI만 설치 | 실패 — CLI는 명령을 전달할 뿐, 붙을 데몬이 없음 |
| 가설 2 | 컨테이너 안에 엔진 설치 (DinD) | 구조적으로 불가 — `CAP_SYS_ADMIN`, `iptables`, `/dev/net/tun` 부재 |
| 가설 3 | 호스트 소켓 연결, CLI만 사용 (DooD) | 동작하지만 `-v` 경로가 호스트 기준으로 해석되어 bind mount 검증 불가 |
| 최종 조치 | Docker 파트는 호스트에서 수행 | `01`~`03`은 Dev Container에서 마무리 후 로그 이관 |

핵심은 판단 기준을 “실행되느냐”가 아니라 **“이번 미션의 검증 목적을 제대로 검증할 수 있느냐”로** 바꾼 것입니다. 가설 3은 동작하지 않아서가 아니라, 이번 미션의 핵심 검증 대상인 bind mount를 검증할 수 없어서 제외했습니다.

환경을 나누면서 GNU/BSD `stat` 차이, macOS 대소문자 비구분 같은 OS 의존 문제도 추가로 발견했습니다.

**상세:** [`DETAILS.md` 17-3](DETAILS.md#17-3-가장-어려웠던-지점) · [트러블슈팅 #3](DETAILS.md#ts3)

---

# 5. 보너스

| 과제 | 상태 | 근거 |
|---|---:|---|
| Docker Compose 단일 서비스 | ✅ | [`logs/08-docker-compose.log`](logs/08-docker-compose.log) |
| Compose 멀티 컨테이너 | ✅ | 동일 |
| 컨테이너 간 통신 | ✅ | 동일 |
| `up / down / ps / logs` | ✅ | 동일 |
| 환경변수로 포트·모드 변경 | ✅ | [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) |
| GitHub SSH 키 | ✅ | [상세](DETAILS.md#보너스-ssh-키-인증-설정) |

Compose는 `codyssey-web:1.0`과 `redis:7-alpine`을 함께 구성했습니다.

```text
cache → web   : wget http://web:8080/healthz    → ok
web → cache   : nc -z cache 6379                → 연결 성공
격리 확인     : nosuchservice                   → bad address
```

컨테이너 IP는 재시작 시 바뀔 수 있으므로, Compose 서비스 이름을 DNS 이름처럼 사용해야 하는 이유까지 검증했습니다.

---

# 트러블슈팅 요약

모든 항목은 `문제 → 가설 → 확인 → 조치 → 배운 점` 형식으로 [`DETAILS.md`](DETAILS.md#18-트러블슈팅)에 기록했습니다.

| # | 문제 | 원인 / 조치 |
|---:|---|---|
| 1 | SSH 키 등록 후 `Permission denied` | `GIT_SSH_COMMAND`는 `ssh` 직접 호출에 적용되지 않음 |
| 2 | 권한 `000`인데 파일이 읽힘 | root의 `CAP_DAC_OVERRIDE` 때문 → 일반 사용자로 검증 |
| 3 | Dev Container Docker 실습 | DinD 제약 + DooD bind mount 문제 → 호스트 사용 |
| 4 | 퇴실 스크립트가 저장소 삭제 위험 | macOS 대소문자 비구분 → 삭제 범위 축소 |
| 5 | `docker stats --filter` 부재 | `docker ps`로 대상 선별 후 인자로 전달 |

---

# 보안 처리

Public 저장소에 올라가는 것을 전제로 처음부터 노출 범위를 제한했습니다.

- `.gitignore`로 `.env`, `*.pem`, `*.key`, 토큰 파일 차단
- `_common.sh`의 `mask_home()`으로 홈·저장소 경로 마스킹
- Docker 조회 시 `--filter`로 실습 자원만 노출
- 캡처 화면의 계정명·홈 경로 마스킹
- 토큰·개인키는 저장소가 아닌 로컬 머신에만 보관
- `scripts/exit.sh`로 퇴실 시 자격증명·실습 리소스 정리

---

# 증거 자료 바로가기

## Logs

| 파일 | 내용 |
|---|---|
| [`01-terminal-basics.log`](logs/01-terminal-basics.log) | 터미널 기본 조작 |
| [`02-permissions.log`](logs/02-permissions.log) | 파일·디렉토리 권한 |
| [`03-git-config.log`](logs/03-git-config.log) | Git / GitHub |
| [`04-docker-check.log`](logs/04-docker-check.log) | Docker 설치·데몬·hello-world |
| [`05-docker-containers.log`](logs/05-docker-containers.log) | 컨테이너 생명주기·`exec` vs `attach` |
| [`06-docker-build-run.log`](logs/06-docker-build-run.log) | 이미지 빌드·실행·포트 |
| [`07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) | bind mount·volume |
| [`08-docker-compose.log`](logs/08-docker-compose.log) | Docker Compose |
| [`10-port-conflict.log`](logs/10-port-conflict.log) | 포트 충돌 재현 |
| [`11-docker-cleanup.log`](logs/11-docker-cleanup.log) | Docker 리소스 정리 |

## 상세 문서

평가 항목별 설명, 전체 로그 해설, 설계 이유, 인터뷰 답변, 트러블슈팅은 아래 문서에 모았습니다.

➡️ **[`DETAILS.md`](DETAILS.md)**

---

## 핵심 설계 원칙

이 저장소에서 반복해서 적용한 기준은 세 가지입니다.

1. **증거는 캡처보다 재현 가능한 스크립트로 남긴다.**
2. **환경마다 달라지는 값은 이미지에 굽지 않고 실행 시점에 주입한다.**
3. **컨테이너는 언제든 삭제할 수 있게 만들고, 보존할 데이터는 처음부터 외부에 둔다.**

이 세 원칙을 기준으로 터미널, 권한, Docker, Git/GitHub 실습 전체를 구성했습니다.
