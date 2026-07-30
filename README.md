# 코디세이 입학연수 · 미션1 — 개발 워크스테이션 구축

> 터미널 · Docker · Git/GitHub 세 가지 도구를 직접 세팅하고, **"실행 결과로" 검증**한 기록.
> 모든 명령은 입력과 출력을 함께 로그로 남겼으며, 이 문서에서 전부 링크로 접근할 수 있다.

---

## 1) 프로젝트 개요

코드가 "내 컴퓨터에서만" 돌아가는 문제를 줄이고, 누구나 같은 방식으로 실행·배포·디버깅할 수 있는
개발 환경을 만드는 것이 목표다. 이를 위해 아래 세 축을 다룬다.

| 축 | 무엇을 하는가 | 왜 필요한가 |
|---|---|---|
| 리눅스 CLI | 디렉토리/파일 조작, 권한 관리 | 환경을 손으로 통제할 수 있어야 문제를 고칠 수 있다 |
| Docker | 이미지 빌드, 컨테이너 실행, 포트/스토리지 연결 | 실행 환경 자체를 코드로 고정해 재현 가능하게 만든다 |
| Git / GitHub | 로컬 버전관리 + 원격 협업 | 변경 이력과 협업 기반을 확보한다 |

단순 따라치기가 아니라, **"왜 이런 설계가 필요한지"를 설명 가능한 형태**로 정리하는 데 초점을 뒀다.
각 항목마다 *변경 전 / 변경 후* 또는 *성공 / 실패* 를 나란히 남겨 근거를 확인할 수 있게 했다.

---

## 2) 실행 환경

작업을 **두 환경에서 나눠 수행**했다. 이유는 [트러블슈팅 #3](#ts3) 에 정리했다.

**환경 A — 터미널 / 권한 / Git 파트** (VS Code Dev Container)

| 항목 | 값 | 확인 방법 |
|---|---|---|
| OS | Ubuntu 22.04.3 LTS | `cat /etc/os-release` |
| 커널 | Linux 6.2.0-26-generic (x86_64) | `uname -srm` |
| 쉘 | bash 5.1.16 | `bash --version` |
| 터미널 | VS Code 통합 터미널 | — |
| Git | 2.34.1 | `git --version` |
| Docker | 사용 불가 (엔진 없음, 권한 부족) | [트러블슈팅 #3](#ts3) |

**환경 B — Docker 파트** (macOS + OrbStack)

| 항목 | 값 | 확인 방법 |
|---|---|---|
| 기기 | iMac19,1 / Intel Core i5-8600 (x86_64) | `sysctl -n hw.model`, `uname -m` |
| OS | macOS 15.7.4 (24G517) | `sw_vers` |
| 쉘 | zsh 5.9 | `zsh --version` |
| 터미널 | VS Code 통합 터미널 | — |
| 컨테이너 런타임 | **OrbStack 2.0.5** | `orb version` |
| Docker | 28.5.2 (build ecc6942) | `docker --version` |
| Docker Compose | v2.40.3 | `docker compose version` |
| Git | 2.53.0 | `git --version` |

### 왜 Docker Desktop 이 아니라 OrbStack 인가

교육장(서울캠퍼스) PC 는 **보안 정책상 `sudo` 사용이 제한**된다. Docker 는 원래
`/var/run/docker.sock` 과 시스템 데몬을 다루기 때문에 설치·기동에 관리자 권한이 필요한데,
그 권한이 없으면 일반적인 설치 경로가 막힌다. OrbStack 은 **사용자 권한만으로 리눅스 VM 을 띄우고
그 안에서 Docker 엔진을 구동**하므로 이 제약을 우회한다. 과정에서 OrbStack 을 쓰는 이유가 이것이다.

중요한 점은 **`docker` CLI 사용법이 전혀 달라지지 않는다**는 것이다. `docker info` 의
`Operating System` 이 `OrbStack` 으로 나올 뿐, 명령·옵션·Dockerfile·Compose 는 그대로다.
이 저장소의 스크립트도 OrbStack 전용 코드가 한 줄도 없다.

```bash
$ docker info --format "Operating System: {{.OperatingSystem}} / OSType: {{.OSType}}"
Operating System: OrbStack / OSType: linux      ← macOS 가 아니라 리눅스가 응답한다
```

**구조를 짚어두면:** macOS 커널은 리눅스 컨테이너를 직접 실행할 수 없다. 컨테이너는 리눅스 커널
기능(namespace, cgroup)에 의존하기 때문이다. 그래서 Docker Desktop 이든 OrbStack 이든
**내부에 리눅스 VM 을 두고 그 안의 데몬에 CLI 가 붙는 구조**다. 위 출력의 `OSType: linux` 가 그 증거다.
`docker run -v /Users/...` 의 경로가 "호스트 기준" 으로 해석되는 이유도 이 구조에서 나온다
([트러블슈팅 #3](#ts3) 의 DooD 문제와 같은 뿌리).

**사용 절차 (3단계면 끝난다)**

```bash
# 1. OrbStack 앱을 실행한다 (앱이 켜지면 리눅스 VM + Docker 엔진이 함께 올라온다)
$ open -a OrbStack

# 2. 엔진이 붙었는지 확인한다. CLI 가 있어도 엔진이 없으면 아무것도 못 한다.
$ orb status
Running
$ docker info >/dev/null && echo "데몬 연결 정상"
데몬 연결 정상

# 3. 이후는 평소와 동일하다
$ docker run/ps/build/compose ...
```

`docker` 명령이 `command not found` 로 나오면 PATH 문제다. OrbStack 은 CLI 를
`~/.orbstack/bin` 에 심볼릭 링크로 두고 `/etc/zprofile` 에 그 경로를 등록하는데,
**등록 전에 열어둔 터미널에는 반영되지 않는다.** 새 터미널을 열거나 아래로 임시 해결한다.

```bash
$ export PATH="$HOME/.orbstack/bin:$PATH"
$ command -v docker
~/.orbstack/bin/docker → /Applications/OrbStack.app/Contents/MacOS/xbin/docker
```

> **퇴실 시 주의:** OrbStack 은 `/etc/zprofile`(시스템 전역)을 수정하고 VM 이미지를
> `~/.orbstack` 에 만든다. `scripts/exit.sh` 는 **컨테이너·이미지·볼륨만** 정리하고 OrbStack 자체는
> 건드리지 않는다 — 다음 사용자도 쓸 도구이기 때문이다. 앱까지 지워야 한다면 OrbStack 설정의
> uninstall 기능을 쓴다(전역 설정 변경을 되돌리려면 관리자 권한이 필요하다).

> **재현성 안내**
> 모든 스크립트는 **Linux 와 macOS 양쪽에서 동작**한다. 특정 머신의 절대경로를 하드코딩하지 않고
> 저장소 위치를 스크립트가 스스로 계산하며, `stat` 처럼 GNU/BSD 간에 옵션이 다른 명령은
> `scripts/_common.sh` 의 `perm()` 이 흡수한다. 따라서 평가자가 어느 환경에서 실행해도 같은 절차를 밟을 수 있다.

---

## 3) 수행 체크리스트

- [x] 터미널 기본 조작 (위치/목록/이동/생성/복사/이름변경/삭제/내용확인/빈 파일)
- [x] 절대경로 · 상대경로 차이 실증
- [x] 파일 권한 변경 실험 (변경 전/후 비교)
- [x] 디렉토리 권한 변경 실험 (변경 전/후 비교)
- [x] Docker 설치 및 점검 (`docker --version`, `docker info`) → [9번](#9-docker-설치점검-및-컨테이너-실행-실습)
- [x] Docker 기본 운영 (`images` / `ps -a` / `logs` / `stats`) → [`logs/04`](logs/04-docker-check.log)
- [x] `hello-world` 실행 → [9번](#9-docker-설치점검-및-컨테이너-실행-실습)
- [x] `ubuntu` 컨테이너 실행 + 내부 명령 (`ls` / `echo` / `cat`) → [9번](#ubuntu-컨테이너-실행--컨테이너는-주-프로세스를-감싼-것이다)
- [x] attach / exec 차이 정리 → [9번](#attach-와-exec-의-차이-종료--유지)
- [ ] `ubuntu` 컨테이너 **대화형 진입 캡처** (`-it` / `attach` 화면) ← **손으로 해야 함**
- [x] Dockerfile 기반 커스텀 이미지 빌드 → [8번](#8-커스텀-이미지-설계) · [`logs/06`](logs/06-docker-build-run.log)
- [x] 포트 매핑 동작 검증 (호스트 8080 / 8081 / 8083) → [10번](#10-포트-매핑-및-접속-증거)
- [ ] 포트 매핑 **브라우저 접속 캡처** (2회, 주소창 포함) ← **손으로 해야 함**
- [x] 바인드 마운트 반영 검증 (호스트 변경 전/후) → [11번](#11-바인드-마운트-반영--볼륨-영속성)
- [x] 볼륨 영속성 검증 (컨테이너 삭제 전/후) → [11번](#11-바인드-마운트-반영--볼륨-영속성)
- [x] Git 사용자 정보 · 기본 브랜치 설정 (`git config --list`) → [12번](#12-git-설정-및-github-연동)
- [x] GitHub 저장소 연동
- [ ] **VS Code ↔ GitHub 연동 캡처** ← **손으로 해야 함**
- [x] 트러블슈팅 2건 이상 기록 (현재 5건) → [13번](#13-트러블슈팅)
- [x] 민감정보 마스킹 (로그·문서 전체) → [15번](#15-보안--개인정보-처리)
- [x] **(보너스)** GitHub SSH 키 설정 및 동작 확인
- [x] **(보너스)** Docker Compose 기초 / 멀티 컨테이너 / 환경변수 → [11번 하단](#보너스-docker-compose-검증-결과)

---

## 4) 저장소 구조

```
codyssey-mission1/
├── README.md                          ← 평가 대상 본체 (이 문서)
├── .gitignore                         ← 민감정보 차단 (Public 저장소이므로 최초 커밋)
├── scripts/                           ← 재현용 실행 스크립트
│   ├── _common.sh                     ← 공용 헬퍼 (로그 포맷, Docker 점검, 대기 함수)
│   ├── setup-workstation.sh           ← 비고정석 머신 초기 세팅 (입실)
│   ├── exit.sh                        ← 퇴실 정리 (토큰·기록·컨테이너 일괄 제거)
│   ├── 01-terminal-basics.sh          ✅ 실행 완료
│   ├── 02-permissions.sh              ✅ 실행 완료
│   ├── 03-git-config.sh               ✅ 실행 완료
│   ├── 04-docker-check.sh             ✅ 실행 완료
│   ├── 05-docker-containers.sh        ✅ 실행 완료
│   ├── 06-docker-build-run.sh         ✅ 실행 완료
│   ├── 07-docker-mount-volume.sh      ✅ 실행 완료
│   ├── 08-docker-compose.sh           ✅ 실행 완료 (보너스)
│   └── 09-claude-setup.sh             ➕ 선택 — 평가 항목 아님
├── logs/                              ← 실행 결과 원본 (명령 + 출력)
│   ├── 01-terminal-basics.log         (220줄)
│   ├── 02-permissions.log             (215줄)
│   ├── 03-git-config.log              (55줄)
│   ├── 04-docker-check.log            (228줄)
│   ├── 05-docker-containers.log       (194줄)
│   ├── 06-docker-build-run.log        (230줄)
│   ├── 07-docker-mount-volume.log     (182줄)
│   └── 08-docker-compose.log          (264줄)
├── docker/                            ← 커스텀 이미지 재료
│   ├── Dockerfile                     ← 커스텀 포인트 5개 (라벨/환경변수/설정/콘텐츠/헬스체크)
│   ├── docker-compose.yml             ← 보너스: 멀티 컨테이너
│   ├── nginx/default.conf.template    ← 환경변수로 포트를 주입하는 설정 템플릿
│   └── site/index.html                ← 정적 콘텐츠 (바인드 마운트 실습 대상)
└── docs/img/                          ← 스크린샷 (포트 매핑 접속 증거 등)
```

**로그를 스크립트로 만든 이유:** 평가자가 README 를 읽고 같은 결과를 재현할 수 있어야 한다는 요구사항 때문이다.
손으로 친 명령을 캡처만 남기면 재현이 안 되지만, 스크립트는 그대로 다시 돌릴 수 있다.
각 스크립트는 실행할 때마다 샌드박스를 새로 만들어서 몇 번을 돌려도 같은 결과가 나온다.

---

## 5) 터미널 기본 조작

**실행:** `bash scripts/01-terminal-basics.sh 2>&1 | tee logs/01-terminal-basics.log`
**전체 로그:** [`logs/01-terminal-basics.log`](logs/01-terminal-basics.log) (205줄)

수행 항목: `pwd` / `ls -la` / `cd` / `mkdir -p` / `touch` / `cat` / `head` / `wc` / `cp` / `cp -r` / `mv` / `rm` / `rm -r` / `find`

### 절대경로 vs 상대경로

```bash
$ pwd
/workspace/Codyssey/codyssey-mission1

$ cd /workspace/Codyssey            # 절대경로 — / 로 시작, 어디서 실행해도 같은 곳
$ pwd
/workspace/Codyssey

$ cd codyssey-mission1              # 상대경로 — 현재 위치 기준으로 해석
$ pwd
/workspace/Codyssey/codyssey-mission1

$ cd ..                             # .. = 부모 디렉토리
$ pwd
/workspace/Codyssey
```

**정리:** 절대경로는 `/`(루트)부터 전체 경로를 적으므로 **현재 위치와 무관하게 항상 같은 대상**을 가리킨다.
상대경로는 현재 위치를 기준으로 해석되므로 **같은 명령이라도 어디서 실행하느냐에 따라 결과가 달라진다.**
스크립트에 상대경로를 쓰면 실행 위치가 바뀔 때 깨지는 이유가 이것이다.

### 숨김 파일

```bash
$ ls
backup  src

$ ls -a
.  ..  .hidden_config  backup  src
```

이름이 `.` 으로 시작하면 기본 목록에서 빠진다. `-a` 를 붙여야 보인다.
`.git`, `.env`, `.gitignore` 같은 설정 파일이 전부 여기 해당한다.

---

## 6) 권한 실습 (변경 전 / 변경 후)

**실행:** `bash scripts/02-permissions.sh 2>&1 | tee logs/02-permissions.log`
**전체 로그:** [`logs/02-permissions.log`](logs/02-permissions.log)

### 권한 표기 읽는 법

```
- rwx r-x r-x
│  │   │   └── others (그 외 사용자)
│  │   └────── group  (그룹)
│  └────────── user   (소유자)
└───────────── 파일 종류 (- 파일, d 디렉토리, l 링크)

r(읽기)=4, w(쓰기)=2, x(실행)=1  → 세 자리를 더해 숫자 하나로 표기

755 = rwx r-x r-x  → 소유자만 수정 가능, 나머지는 읽기+실행
644 = rw- r-- r--  → 소유자만 수정 가능, 나머지는 읽기만
```

핵심은 **파일의 `x` 와 디렉토리의 `x` 가 의미가 다르다**는 점이다.
파일의 `x` 는 "실행할 수 있다", 디렉토리의 `x` 는 "그 안으로 들어갈 수 있다(경로 통과)" 를 뜻한다.

### 실험 A — 파일 권한: 644 → 755

| | 권한 | 읽기(`cat`) | 실행 |
|---|---|---|---|
| **변경 전** | `644` `-rw-r--r--` | ✅ 성공 | ❌ Permission denied |
| **변경 후** | `755` `-rwxr-xr-x` | ✅ 성공 | ✅ 성공 |
| **추가 실험** | `000` `----------` | ❌ Permission denied | ❌ |

```bash
$ stat -c "%a %A %n" /tmp/codyssey/permission-practice/hello.sh
644 -rw-r--r-- /tmp/codyssey/permission-practice/hello.sh

$ [codyssey_test 사용자] /tmp/codyssey/permission-practice/hello.sh
bash: line 1: /tmp/codyssey/permission-practice/hello.sh: Permission denied
(exit code: 126)

$ chmod 755 /tmp/codyssey/permission-practice/hello.sh
$ stat -c "%a %A %n" /tmp/codyssey/permission-practice/hello.sh
755 -rwxr-xr-x /tmp/codyssey/permission-practice/hello.sh

$ [codyssey_test 사용자] /tmp/codyssey/permission-practice/hello.sh
스크립트 실행 성공
```

파일 내용은 그대로인데 **권한 한 비트 차이로 실행 여부가 갈린다**는 것을 exit code 126(권한으로 실행 불가)까지 포함해 확인했다.

### 실험 B — 디렉토리 권한: 755 → 644 → 000

| | 권한 | `ls` (이름) | `ls -l` (상세) | `cd` | 내부 파일 `cat` |
|---|---|---|---|---|---|
| **변경 전** | `755` `drwxr-xr-x` | ✅ | ✅ | ✅ | ✅ |
| **변경 후** | `644` `drw-r--r--` | ✅ 이름만 | ❌ | ❌ | ❌ |
| **변경 후** | `000` `d---------` | ❌ | ❌ | ❌ | ❌ |

`644` 일 때의 출력이 가장 흥미롭다:

```bash
$ [codyssey_test 사용자] ls /tmp/codyssey/permission-practice/secret_dir
inside.txt

$ [codyssey_test 사용자] ls -l /tmp/codyssey/permission-practice/secret_dir
ls: cannot access '.../secret_dir/inside.txt': Permission denied
total 0
-????????? ? ? ? ?            ? inside.txt

$ [codyssey_test 사용자] cd /tmp/codyssey/permission-practice/secret_dir
bash: line 1: cd: .../secret_dir: Permission denied
```

**`r` 은 있는데 `x` 가 없는 상태**라서, 디렉토리에 적힌 **이름 목록은 읽히지만** 그 이름으로 한 발 더 들어가
파일 정보를 얻는 것(stat)은 막힌다. 그래서 상세 정보가 전부 `?` 로 나온다.
디렉토리에 `755`(`r` 없이 `x` 만 있는 `711` 도 흔함)를 주는 관행이 여기서 나온다.

> **왜 `codyssey_test` 라는 사용자가 등장하는가:** 이 환경은 `root` 로 동작한다.
> root 는 파일 권한 검사를 우회(CAP_DAC_OVERRIDE)하므로 "권한이 없어 실패하는" 장면 자체가 재현되지 않는다.
> 자세한 내용은 [트러블슈팅 #2](#ts2).

---

## 7) Docker 파트 — 실행 결과 및 검증 방법

**환경:** macOS 15.7.4 + OrbStack 2.0.5 (Docker 28.5.2) — [2번 항목](#2-실행-환경)
**결과:** 스크립트 5개 전부 실행 완료. 아래 표의 로그가 `logs/` 에 있다. (실패 0건)

| 검증 항목 | 사용한 명령 | 결과 위치 |
|---|---|---|
| 설치·데몬 점검 | `docker --version`, `docker info` | [`logs/04`](logs/04-docker-check.log) · [9번](#9-docker-설치점검-및-컨테이너-실행-실습) |
| 이미지 목록·다운로드 | `docker images`, `docker pull ubuntu:22.04` | [`logs/04`](logs/04-docker-check.log) |
| `hello-world` 실행 | `docker run --name m1-hello hello-world` | [9번](#9-docker-설치점검-및-컨테이너-실행-실습) |
| 컨테이너 목록·로그·리소스 | `docker ps -a`, `docker logs`, `docker stats --no-stream` | [`logs/04`](logs/04-docker-check.log) |
| 중지·재시작·삭제 | `docker stop` / `start` / `rm -f` | [`logs/04`](logs/04-docker-check.log) |
| ubuntu 컨테이너 내부 명령 | `docker exec m1-keeper ls /`, `echo`, `cat /etc/os-release` | [`logs/05`](logs/05-docker-containers.log) |
| 생명주기 · 격리 (`ps -ef` / PID 1) | `docker run -d ... sleep infinity`, `docker exec ... ps -ef` | [9번](#ubuntu-컨테이너-실행--컨테이너는-주-프로세스를-감싼-것이다) |
| attach vs exec 차이 | `docker exec` 후 `docker ps` 로 유지 확인 | [9번](#attach-와-exec-의-차이-종료--유지) |
| 커스텀 이미지 빌드 | `docker build -t codyssey-web:1.0 .` | [8번](#8-커스텀-이미지-설계) · [`logs/06`](logs/06-docker-build-run.log) |
| 포트 매핑 (2회 + 환경변수) | `docker run -d -p 8080:8080` / `-p 8081:8080` / `-e NGINX_PORT=9000 -p 8083:9000` | [10번](#10-포트-매핑-및-접속-증거) |
| 헬스체크 | `docker inspect --format '{{.State.Health.Status}}'` | [10번](#10-포트-매핑-및-접속-증거) |
| 바인드 마운트 반영 | `docker run -v <호스트경로>:/usr/share/nginx/html` + 호스트 파일 수정 | [11번](#11-바인드-마운트-반영--볼륨-영속성) |
| 볼륨 영속성 | `docker volume create m1-data` + 컨테이너 삭제 전/후 비교 | [11번](#11-바인드-마운트-반영--볼륨-영속성) |
| (보너스) Compose | `docker compose up -d --build` / `ps` / `logs` / `down` | [11번 하단](#보너스-docker-compose-검증-결과) |

### 재현 절차

이 저장소를 클론한 뒤 아래 순서로 실행하면 같은 로그가 `logs/` 에 다시 생성된다.

```bash
bash scripts/setup-workstation.sh                                       # 초기 세팅 + Docker 점검

bash scripts/04-docker-check.sh        2>&1 | tee logs/04-docker-check.log
bash scripts/05-docker-containers.sh   2>&1 | tee logs/05-docker-containers.log
bash scripts/06-docker-build-run.sh    2>&1 | tee logs/06-docker-build-run.log
bash scripts/07-docker-mount-volume.sh 2>&1 | tee logs/07-docker-mount-volume.log
bash scripts/08-docker-compose.sh      2>&1 | tee logs/08-docker-compose.log   # 보너스
```

포트가 이미 쓰이고 있으면 앞에 붙여서 바꿀 수 있다: `PORT_A=9080 PORT_B=9081 bash scripts/06-...`

| 스크립트 | 검증하는 요구사항 |
|---|---|
| `04-docker-check.sh` | 설치·데몬 점검, `images`/`ps -a`/`logs`/`stats`, `hello-world`, 이미지와 컨테이너의 분리 |
| `05-docker-containers.sh` | `ubuntu` 컨테이너 실행·내부 명령, 생명주기, attach vs exec 차이 |
| `06-docker-build-run.sh` | 커스텀 이미지 빌드, 포트 매핑 2회, 헬스체크, 환경변수로 포트 변경 |
| `07-docker-mount-volume.sh` | 바인드 마운트 변경 전/후, 볼륨 영속성(컨테이너 삭제 전/후) |
| `08-docker-compose.sh` | (보너스) Compose 기동/상태/로그/종료, 컨테이너 간 통신 |

**스크립트로 자동화할 수 없어 손으로 남겨야 하는 증거가 3건 있다.** (아래 ⏳ 표시 항목)
대화형 입력과 GUI 캡처가 필요한 것들이며, 각 스크립트가 해당 지점에서 안내 문구를 출력한다.

1. **대화형 진입 및 attach 관찰** — `docker run -it ubuntu bash`, `docker attach` 후 `Ctrl+C`.
   (`05` 스크립트 8번 섹션이 절차를 출력한다)
2. **브라우저 접속 캡처** — 주소창(포트 포함)과 응답 화면이 함께 보이도록 캡처해
   `docs/img/` 에 저장하고 [10번 항목](#10-포트-매핑-및-접속-증거)에서 참조한다.
3. **VS Code ↔ GitHub 연동 캡처** — [12번 항목](#12-git-설정-및-github-연동) 참조.

## 8) 커스텀 이미지 설계

**선택한 방식:** (A) 웹 서버 베이스 이미지 활용 + 정적 콘텐츠/설정 교체
**베이스 이미지:** `nginx:1.27-alpine`
([`docker/Dockerfile`](docker/Dockerfile))

alpine 계열을 고른 이유는 정적 파일 서빙에 데비안 계열의 추가 패키지가 필요하지 않고 이미지가 작아서다.
태그를 `latest` 가 아니라 `1.27-alpine` 으로 **고정**한 것이 더 중요한 선택이다. `latest` 는 언제 내용이
바뀔지 모르므로 "몇 번 실행해도 같은 환경"이라는 이번 미션의 목표와 정면으로 어긋난다.

| 커스텀 포인트 | 목적 |
|---|---|
| `LABEL` 메타데이터 | 이미지가 무엇인지 이미지 자체에 기록. 나중에 이미지가 쌓였을 때 출처를 추적하는 근거 |
| `ENV APP_ENV` / `NGINX_PORT` | 설정을 코드에서 분리. 재빌드 없이 `-e` 로 동작을 바꿀 수 있게 함 |
| 기본 설정 제거 + 자체 템플릿 주입 | 베이스의 80 포트 서버 블록을 없애고 내 설정만 남김 |
| 정적 콘텐츠 교체 | 기본 환영 페이지 → 내 페이지. 바인드 마운트 실습의 비교 대상이 됨 |
| `HEALTHCHECK` | "실행 중"과 "정상 응답 중"은 다르다. `docker ps` 의 STATUS 로 상태 확인 |

**설정 템플릿을 쓴 이유:** nginx 설정 파일은 환경 변수를 직접 읽지 못한다. 공식 nginx 이미지는 시작 시
`/etc/nginx/templates/*.template` 을 `envsubst` 로 치환해 `conf.d/` 에 생성해 주므로, 이를 이용하면
**컨테이너가 뜨는 순간 포트가 결정**된다. 포트를 이미지에 굽지 않고 실행 시점으로 미룬 것이다.

## 9) Docker 설치·점검 및 컨테이너 실행 실습

**실행:** `bash scripts/04-docker-check.sh 2>&1 | tee logs/04-docker-check.log`
**전체 로그:** [`logs/04-docker-check.log`](logs/04-docker-check.log) (228줄) ·
[`logs/05-docker-containers.log`](logs/05-docker-containers.log) (194줄)

### 설치 및 데몬 확인

CLI 존재와 데몬 연결은 **별개**다. CLI 는 데몬에 명령을 전달할 뿐이므로 둘을 나눠서 확인했다.

```bash
$ docker --version
Docker version 28.5.2, build ecc6942

$ docker compose version || docker-compose --version
Docker Compose version v2.40.3

$ docker info --format "Server Version: {{.ServerVersion}}
Operating System: {{.OperatingSystem}}
OSType/Arch: {{.OSType}}/{{.Architecture}}
CPUs: {{.NCPU}}
Storage Driver: {{.Driver}}"
Server Version: 28.5.2
Operating System: OrbStack          ← 데몬이 OrbStack 리눅스 VM 안에서 돈다
OSType/Arch: linux/x86_64
CPUs: 6
Storage Driver: overlay2
```

`docker info` 가 응답했다는 것 자체가 점검의 핵심이다. 데몬이 없으면 이 출력이 아예 나오지 않는다.

### hello-world 실행 — 이미지가 없으면 자동으로 받아온다

```bash
$ docker run --name m1-hello hello-world
Unable to find image 'hello-world:latest' locally     ← 로컬에 없으므로
latest: Pulling from library/hello-world              ← Docker Hub 에서 받아온다
4f55086f7dd0: Pull complete
Digest: sha256:c3cbe1cc1aa588a64951ac6286e0df7b27fe2e6324b1001c619bb358770c0178
Status: Downloaded newer image for hello-world:latest

Hello from Docker!
This message shows that your installation appears to be working correctly.
```

### 이미지와 컨테이너는 분리되어 있다

`hello-world` 는 메시지를 출력하고 **종료**했지만 컨테이너는 사라지지 않았다.
`docker ps` 에는 안 보이고 `docker ps -a` 에만 보인다 — 이것이 이미지(설계도)와
컨테이너(실행 인스턴스)의 차이다.

```bash
$ docker ps --filter "name=^m1-"
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
                                                        ← 실행 중인 것이 없다

$ docker ps -a --filter "name=^m1-" --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
NAMES      IMAGE         STATUS
m1-hello   hello-world   Exited (0) Less than a second ago
```

### 운영 명령 — logs / stats

```bash
$ docker logs m1-hello | head -6      ← 종료된 컨테이너의 표준출력도 보관된다

Hello from Docker!
This message shows that your installation appears to be working correctly.

$ docker run -d --name m1-stats-target ubuntu:22.04 sleep 120
$ docker stats --no-stream 9687bca52436
CONTAINER ID   NAME              CPU %   MEM USAGE / LIMIT     MEM %   NET I/O      PIDS
9687bca52436   m1-stats-target   0.00%   1.949MiB / 15.67GiB   0.01%   648B / 84B   1
```

`MEM USAGE / LIMIT` 의 LIMIT 이 **호스트 전체 메모리(15.67GiB)** 로 표시된다.
별도 제한을 주지 않으면 컨테이너는 호스트 자원을 공유한다 — 격리는 자원 분할이 아니다.

### 중지 / 재시작 / 삭제 — 종료 코드 137 의 의미

```bash
$ docker stop m1-stats-target
$ docker ps -a --filter "name=m1-stats-target" --format "table {{.Names}}\t{{.Status}}"
NAMES             STATUS
m1-stats-target   Exited (137) Less than a second ago
```

`137 = 128 + 9`, 즉 **SIGKILL 로 강제 종료**됐다는 뜻이다. `docker stop` 은 먼저 SIGTERM 을
보내고 10초를 기다린 뒤 SIGKILL 한다. 컨테이너의 PID 1 은 직접 등록하지 않은 시그널을 무시하므로
`sleep` 은 SIGTERM 에 반응하지 않고 10초 뒤 강제 종료된다. 실무에서 "종료가 느린 컨테이너" 의 원인이 이것이다.

### ubuntu 컨테이너 실행 — 컨테이너는 '주 프로세스'를 감싼 것이다

**실행:** `bash scripts/05-docker-containers.sh 2>&1 | tee logs/05-docker-containers.log`

컨테이너는 가상머신이 아니라 **프로세스 하나를 감싼 것**이다. 그 프로세스가 끝나면 컨테이너도 끝난다.

```bash
$ docker run --name m1-oneshot ubuntu:22.04 echo "이 명령이 끝나면 컨테이너도 끝난다"
이 명령이 끝나면 컨테이너도 끝난다

$ docker ps -a --filter "name=m1-oneshot" --format "table {{.Names}}\t{{.Status}}\t{{.Command}}"
NAMES        STATUS                              COMMAND
m1-oneshot   Exited (0) Less than a second ago   "echo '이 명령이 끝…"
```

`-it` 없이 `bash` 를 주면 표준입력이 없어 bash 가 **즉시 종료**된다.
"`docker run ubuntu bash` 를 했는데 아무 일도 없었다" 의 원인이 이것이다.

```bash
$ docker run --name m1-bash-notty ubuntu:22.04 bash
$ docker ps -a --filter "name=m1-bash-notty" --format "table {{.Names}}\t{{.Status}}"
NAMES           STATUS
m1-bash-notty   Exited (0) Less than a second ago
```

컨테이너를 계속 살려두려면 **끝나지 않는 프로세스**를 주 프로세스로 준다.

```bash
$ docker run -d --name m1-keeper ubuntu:22.04 sleep infinity
$ docker ps --filter "name=m1-keeper" --format "table {{.Names}}\t{{.Status}}\t{{.Command}}"
NAMES       STATUS                  COMMAND
m1-keeper   Up Less than a second   "sleep infinity"
```

### 컨테이너 내부 명령 실행 (`exec`)

```bash
$ docker exec m1-keeper ls /
bin  boot  dev  etc  home  lib  lib32  lib64  libx32  media  mnt  opt
proc  root  run  sbin  srv  sys  tmp  usr  var

$ docker exec m1-keeper bash -c "echo \"컨테이너 내부에서 실행: \$(hostname)\""
컨테이너 내부에서 실행: c5ce338bf3f8      ← 호스트명이 컨테이너 ID 다

$ docker exec m1-keeper cat /etc/os-release | head -2
PRETTY_NAME="Ubuntu 22.04.5 LTS"          ← 호스트는 macOS 인데 내부는 Ubuntu 다
NAME="Ubuntu"
```

**격리의 증거 — PID 1 이 내가 지정한 명령이다.** 호스트의 init 이 아니라 `sleep infinity` 가
PID 1 이고, 컨테이너 안에서는 호스트의 다른 프로세스가 아예 보이지 않는다.

```bash
$ docker exec m1-keeper ps -ef
UID    PID  PPID  C STIME TTY    TIME CMD
root     1     0  0 12:02 ?  00:00:00 sleep infinity     ← PID 1
root    26     0  0 12:02 ?  00:00:00 ps -ef
```

파일시스템도 격리되어 있다.

```bash
$ docker exec m1-keeper bash -c "echo '컨테이너 내부 데이터' > /tmp/inside.txt && cat /tmp/inside.txt"
컨테이너 내부 데이터

$ ls /tmp/inside.txt
ls: /tmp/inside.txt: No such file or directory
호스트에는 해당 파일이 없다 — 파일시스템이 격리되어 있다
```

### attach 와 exec 의 차이 (종료 / 유지)

| | `docker exec <컨테이너> <명령>` | `docker attach <컨테이너>` |
|---|---|---|
| 동작 | **새 프로세스를 추가로** 띄운다 | 이미 돌고 있는 **주 프로세스의 표준입출력에 연결**한다 |
| 나올 때 | 컨테이너는 계속 실행된다 | `Ctrl+C` 를 누르면 주 프로세스에 신호가 가고 **컨테이너까지 종료**된다 |
| 살려둔 채 나오기 | `exit` 로 그냥 나오면 됨 | `Ctrl+P`, `Ctrl+Q` |
| 용도 | 운영 중인 서비스 들여다보기 (안전) | 주 프로세스의 출력을 직접 다뤄야 할 때 |

한 줄 요약: **`exec` 는 "옆문으로 들어가기", `attach` 는 "운전석에 앉기".**

```bash
$ docker exec m1-keeper ls / >/dev/null      # exec 로 실행한 명령이 끝난 뒤
$ docker ps --filter "name=m1-keeper" --format "table {{.Names}}\t{{.Status}}"
NAMES       STATUS
m1-keeper   Up Less than a second            ← 컨테이너는 그대로 살아 있다
```

⏳ **남은 작업 — 대화형 진입 캡처.** 아래 3단계는 대화형 입력이 필요해 스크립트로 자동화할 수 없다.
직접 실행하고 화면을 캡처해 `docs/img/` 에 저장한 뒤 이 자리에 첨부한다.
(`05` 스크립트 8번 섹션이 같은 절차를 출력한다)

```bash
# [1] 대화형 진입 — exit 로 나오면 주 프로세스(bash)가 끝나므로 컨테이너도 종료된다
$ docker run -it --name m1-interactive ubuntu:22.04 bash
  root@<id>:/# ls
  root@<id>:/# echo "hello from container"
  root@<id>:/# exit
$ docker ps -a --filter "name=m1-interactive"     # → Exited 확인

# [2] exec 로 진입 후 나오기 — 컨테이너는 유지된다
$ docker run -d --name m1-keeper ubuntu:22.04 sleep infinity
$ docker exec -it m1-keeper bash
  root@<id>:/# exit
$ docker ps --filter "name=m1-keeper"             # → 여전히 Up

# [3] attach 로 붙은 뒤 Ctrl+C — 컨테이너까지 종료된다
$ docker attach m1-keeper
  ^C
$ docker ps -a --filter "name=m1-keeper"          # → Exited 로 바뀐다

# [4] 정리
$ docker rm -f m1-keeper m1-interactive
```

## 10) 포트 매핑 및 접속 증거

**실행:** `bash scripts/06-docker-build-run.sh 2>&1 | tee logs/06-docker-build-run.log`
**전체 로그:** [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) (230줄)

### 커스텀 이미지 빌드 성공

```bash
$ cd docker && docker build -t codyssey-web:1.0 .
#4 [1/4] FROM docker.io/library/nginx:1.27-alpine@sha256:65645c7bb6a0661892a8b03b89d0743208a18dd2f3f17a54ef4b76fb8e2f2a10
#7 [2/4] RUN rm -f /etc/nginx/conf.d/default.conf
#6 [3/4] COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
#8 [4/4] COPY site/ /usr/share/nginx/html/
#9 exporting to image
#9 writing image sha256:bda37efcbd01bd17e70f51f8c924b91a4723b8b92f38c4e6de27c20042253517 done
#9 naming to docker.io/library/codyssey-web:1.0 done

$ docker images codyssey-web
REPOSITORY     TAG   IMAGE ID       CREATED         SIZE
codyssey-web   1.0   bda37efcbd01   6 minutes ago   48.2MB
```

빌드 시 굽힌 커스텀 포인트가 이미지에 실제로 들어갔는지 `inspect` 로 확인했다.

```bash
$ docker inspect codyssey-web:1.0 --format "Labels: {{json .Config.Labels}}"
Labels: {"org.opencontainers.image.authors":"jwyssey",
         "org.opencontainers.image.description":"코디세이 입학연수 미션1 커스텀 웹 서버",
         "org.opencontainers.image.title":"codyssey-mission1-web", ...}

$ docker inspect codyssey-web:1.0 --format "Env: {{json .Config.Env}}"
Env: [..., "APP_ENV=dev", "NGINX_PORT=8080"]      ← ENV 로 넣은 값
```

### 포트 매핑 2회 — 같은 이미지, 다른 호스트 포트

컨테이너 내부 포트는 **둘 다 8080** 이지만 호스트 포트가 다르므로 충돌하지 않는다.
이것이 포트 매핑이 필요한 이유다: 컨테이너는 자기 네트워크 namespace 안에서 포트를 열기 때문에,
호스트에서 접근하려면 "호스트의 어느 포트를 컨테이너의 어느 포트로 이어줄지" 를 명시해야 한다.

```bash
$ docker run -d -p 8080:8080 --name m1-web-8080 codyssey-web:1.0
$ curl -i -s http://localhost:8080/healthz
HTTP/1.1 200 OK
Server: nginx/1.27.5
...
ok

$ docker run -d -p 8081:8080 --name m1-web-8081 codyssey-web:1.0
$ curl -i -s http://localhost:8081/healthz
HTTP/1.1 200 OK
...
ok
```

**서로 다른 컨테이너가 응답하는지** 확인하기 위해 응답 헤더에 컨테이너 호스트명을 담아뒀다.
두 값이 다르므로 같은 이미지에서 만들어진 **별개의 인스턴스 2개**임이 증명된다.

```bash
$ curl -s -D - -o /dev/null http://localhost:8080/ | grep -i 'x-served-by\|x-app-env'
X-Served-By: ca80bfed6f54
X-App-Env: dev

$ curl -s -D - -o /dev/null http://localhost:8081/ | grep -i 'x-served-by\|x-app-env'
X-Served-By: 45fcd98b3916      ← 다른 컨테이너다
X-App-Env: dev
```

### 헬스체크 통과 및 매핑 상태

```bash
$ docker ps --filter "name=^m1-web" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
NAMES         STATUS                   PORTS
m1-web-8081   Up 5 seconds (healthy)   80/tcp, 0.0.0.0:8081->8080/tcp, [::]:8081->8080/tcp
m1-web-8080   Up 5 seconds (healthy)   80/tcp, 0.0.0.0:8080->8080/tcp, [::]:8080->8080/tcp

$ docker inspect m1-web-8080 --format 'Health: {{.State.Health.Status}}'
Health: healthy        ← Dockerfile 의 HEALTHCHECK 가 통과했다

$ docker port m1-web-8080
8080/tcp -> 0.0.0.0:8080
```

`STATUS` 의 `(healthy)` 는 "실행 중" 과 "정상 응답 중" 이 다르다는 것을 보여준다.
프로세스가 살아 있어도 응답하지 못하는 상태를 `docker ps` 만으로 구분할 수 있게 하려고 넣은 것이다.

### 환경변수로 컨테이너 내부 포트 변경 (설정과 코드의 분리)

**이미지를 다시 빌드하지 않고** nginx 가 열 포트를 바꿨다. 설정이 이미지에 하드코딩되어 있지 않기 때문이다.

```bash
$ docker run -d -e NGINX_PORT=9000 -e APP_ENV=prod -p 8083:9000 --name m1-web-envtest codyssey-web:1.0
$ curl -s -D - -o /dev/null http://localhost:8083/ | grep -i 'x-app-env'
X-App-Env: prod                       ← 환경변수가 응답에 반영됐다

$ docker exec m1-web-envtest cat /etc/nginx/conf.d/default.conf | grep listen
    listen       9000;                 ← 컨테이너가 뜰 때 설정이 생성됐다

$ docker ps --filter "name=m1-web-envtest" --format "table {{.Names}}\t{{.Ports}}"
NAMES            PORTS
m1-web-envtest   0.0.0.0:8083->9000/tcp
```

### 브라우저 접속 캡처

⏳ **남은 작업.** 아래 3개 주소를 브라우저로 열고 **주소창(포트 포함) + 응답 화면**이 함께 보이도록
캡처해 `docs/img/` 에 저장한 뒤 이 자리에 첨부한다. (컨테이너를 띄우려면 위 `06` 스크립트를 실행한다)

| 주소 | 저장 파일명 | 확인 포인트 |
|---|---|---|
| `http://localhost:8080/` | `docs/img/port-8080.png` | 커스텀 페이지가 응답 |
| `http://localhost:8081/` | `docs/img/port-8081.png` | 포트만 다르고 같은 페이지 |
| `http://localhost:8083/` | `docs/img/port-8083-envtest.png` | `APP_ENV=prod` 로 표시 |

```markdown
![포트 8080 접속](docs/img/port-8080.png)
![포트 8081 접속](docs/img/port-8081.png)
```

## 11) 바인드 마운트 반영 + 볼륨 영속성

**실행:** `bash scripts/07-docker-mount-volume.sh 2>&1 | tee logs/07-docker-mount-volume.log`
**전체 로그:** [`logs/07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) (182줄)

### A. 바인드 마운트 — 호스트 변경이 즉시 반영된다

호스트 디렉토리를 컨테이너 경로에 연결하면, **다시 빌드하거나 재시작하지 않아도** 호스트 파일 수정이
그대로 응답에 나타난다. 개발 중에 코드를 고칠 때마다 이미지를 다시 만들지 않아도 되는 이유다.

```bash
$ docker run -d -p 8084:8080 -v '~/Codyssey/codyssey-mission1/docker/site':/usr/share/nginx/html \
    --name m1-bind codyssey-web:1.0
```

**[변경 전]** 호스트 파일과 웹 응답이 같다.

```bash
$ grep -o 'CONTENT VERSION [0-9]*' 'docker/site/index.html'
CONTENT VERSION 1
$ curl -s http://localhost:8084/ | grep -o 'CONTENT VERSION [0-9]*'
CONTENT VERSION 1
$ curl -s http://localhost:8084/ | grep -o '<p class="marker">[^<]*</p>'
<p class="marker">이미지에 포함된 원본 콘텐츠</p>
```

**[호스트 파일만 수정]** — 컨테이너는 건드리지 않았다.

```bash
$ sed -i 's/CONTENT VERSION 1/CONTENT VERSION 2/; s/이미지에 포함된 원본 콘텐츠/호스트에서 수정한 내용이 그대로 반영됨/' \
    'docker/site/index.html'
```

**[변경 후]** 같은 URL, 빌드도 재시작도 없이 새 내용이 나온다.

```bash
$ curl -s http://localhost:8084/ | grep -o 'CONTENT VERSION [0-9]*'
CONTENT VERSION 2                                     ← 반영됐다
$ curl -s http://localhost:8084/ | grep -o '<p class="marker">[^<]*</p>'
<p class="marker">호스트에서 수정한 내용이 그대로 반영됨</p>

$ docker exec m1-bind grep -o 'CONTENT VERSION [0-9]*' /usr/share/nginx/html/index.html
CONTENT VERSION 2      ← 컨테이너 내부에서 본 파일도 동일하다 (복사가 아니라 같은 파일)

$ docker inspect m1-bind --format "{{json .Mounts}}"
[{"Type":"bind","Source":"~/Codyssey/codyssey-mission1/docker/site",
  "Destination":"/usr/share/nginx/html","Mode":"","RW":true,"Propagation":"rprivate"}]
```

**대조 실험** — 같은 이미지를 마운트 없이 띄우면 이미지에 굽힌 원본이 나온다.

```bash
$ docker run -d -p 8085:8080 --name m1-nobind codyssey-web:1.0
$ curl -s http://localhost:8085/ | grep -o 'CONTENT VERSION [0-9]*'
CONTENT VERSION 1      ← 같은 이미지인데 응답이 다르다
```

같은 이미지에서 응답이 갈린다는 것이 핵심이다. 마운트는 **이미지 내용을 고쳐 쓰는 것이 아니라,
그 경로를 호스트 디렉토리로 가려서 덮는 것**이다. 컨테이너를 지우면 이미지는 원본 그대로 남는다.

> 스크립트는 종료 시 `trap` 으로 `docker/site/index.html` 을 원본(VERSION 1)으로 되돌린다.
> 그래야 몇 번을 실행해도 같은 [변경 전] 상태에서 시작할 수 있다.

### B. 볼륨 영속성 — 컨테이너를 지워도 데이터가 남는다

바인드 마운트는 호스트 경로에 의존한다. 볼륨은 **Docker 가 관리하는 저장 공간**이라 호스트 디렉토리
구조와 무관하고, 컨테이너 생명주기와도 분리된다.

```bash
$ docker volume create m1-data
m1-data
$ docker volume inspect m1-data --format "Driver: {{.Driver}} / Mountpoint: {{.Mountpoint}}"
Driver: local / Mountpoint: /var/lib/docker/volumes/m1-data/_data
```

**1) 첫 번째 컨테이너에서 데이터를 쓴다**

```bash
$ docker run -d --name m1-vol-1 -v m1-data:/data ubuntu:22.04 sleep infinity
$ docker exec m1-vol-1 bash -c "echo '영속성 테스트 데이터 - 첫 번째 컨테이너에서 작성' > /data/hello.txt"
$ docker exec m1-vol-1 bash -c "date >> /data/hello.txt"
$ docker exec m1-vol-1 cat /data/hello.txt
영속성 테스트 데이터 - 첫 번째 컨테이너에서 작성
Thu Jul 30 12:02:23 UTC 2026
```

**2) 컨테이너를 완전히 삭제한다** (`rm -f` — 중지가 아니라 삭제다)

```bash
$ docker rm -f m1-vol-1
m1-vol-1
$ docker ps -a --filter "name=m1-vol-1"
CONTAINER ID   IMAGE   COMMAND   CREATED   STATUS   PORTS   NAMES
                                                    ← 컨테이너는 사라졌다
$ docker volume ls --filter "name=m1-data"
DRIVER    VOLUME NAME
local     m1-data                                   ← 볼륨은 남아 있다
```

**3) 새 컨테이너에 같은 볼륨을 붙여 읽는다**

```bash
$ docker run -d --name m1-vol-2 -v m1-data:/data ubuntu:22.04 sleep infinity
$ docker exec m1-vol-2 cat /data/hello.txt
영속성 테스트 데이터 - 첫 번째 컨테이너에서 작성
Thu Jul 30 12:02:23 UTC 2026
```

→ **삭제된 컨테이너가 쓴 내용을 다른 컨테이너가 그대로 읽었다.** 데이터가 컨테이너와 분리되어 살아남았다.

**4) 대조 실험 — 볼륨 없이 컨테이너 내부에만 쓴 데이터는 사라진다**

```bash
$ docker run -d --name m1-novol-1 ubuntu:22.04 sleep infinity
$ docker exec m1-novol-1 bash -c "echo '컨테이너 내부에만 저장' > /tmp/temp.txt && cat /tmp/temp.txt"
컨테이너 내부에만 저장
$ docker rm -f m1-novol-1
$ docker run -d --name m1-novol-2 ubuntu:22.04 sleep infinity
$ docker exec m1-novol-2 bash -c "cat /tmp/temp.txt 2>&1 || echo '파일 없음 — 컨테이너와 함께 삭제됨'"
cat: /tmp/temp.txt: No such file or directory
파일 없음 — 컨테이너와 함께 삭제됨
```

**정리:** 컨테이너의 쓰기 계층은 컨테이너와 수명을 같이한다. DB 데이터처럼 남아야 하는 것은
반드시 볼륨(또는 바인드 마운트)에 둬야 한다. 바인드 마운트는 "호스트의 특정 경로" 를 쓰므로 개발 중
소스 반영에 적합하고, 볼륨은 Docker 가 위치를 관리하므로 **운영 데이터 보관**에 적합하다.

### <a id="보너스-docker-compose-검증-결과"></a>(보너스) Docker Compose 검증 결과

**실행:** `bash scripts/08-docker-compose.sh 2>&1 | tee logs/08-docker-compose.log`
**전체 로그:** [`logs/08-docker-compose.log`](logs/08-docker-compose.log) (264줄) ·
**파일:** [`docker/docker-compose.yml`](docker/docker-compose.yml)

웹 서버(`codyssey-web:1.0`) + 보조 서비스(`redis:7-alpine`) 2개를 한 번에 띄웠다.

```bash
$ docker compose up -d --build
$ docker compose ps
NAME               IMAGE              SERVICE   STATUS                    PORTS
m1-compose-cache   redis:7-alpine     cache     Up                        6379/tcp
m1-compose-web     codyssey-web:1.0   web       Up (health: starting)     0.0.0.0:8082->8080/tcp

$ curl -s -D - -o /dev/null http://localhost:8082/ | grep -i 'x-app-env'
X-App-Env: compose      ← compose 파일의 environment 가 적용됐다
```

**컨테이너 간 통신 (서비스 디스커버리)** — Compose 가 프로젝트 전용 네트워크를 만들고
**서비스 이름을 호스트명으로 등록**한다. IP 를 전혀 모르는 상태에서 이름만으로 접근된다.

```bash
$ docker network ls --filter "name=docker_default"
NETWORK ID     NAME             DRIVER    SCOPE
fe58d75a14f9   docker_default   bridge    local

# [테스트 1] cache → web (HTTP)
$ docker compose exec -T cache sh -c 'wget -q -T 3 -O- http://web:8080/healthz'
ok                                    → cache 에서 web:8080 접근 성공

# [테스트 2] web → cache (포트 연결)
$ docker compose exec -T web sh -c 'nc -z -w 3 cache 6379 && echo "cache:6379 연결 성공"'
cache:6379 연결 성공

# [테스트 3] 격리 확인 — 네트워크에 없는 이름은 조회되지 않는다
$ docker compose exec -T cache sh -c 'wget -q -T 3 -O- http://nosuchservice:8080/'
wget: bad address 'nosuchservice:8080'   → 이름 조회 실패 (정상)

# 실제 IP — 재시작하면 바뀔 수 있는 값이다. 그래서 이름으로 접근해야 한다.
$ docker inspect m1-compose-web m1-compose-cache --format "{{.Name}}: {{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}"
/m1-compose-web: 192.168.97.3
/m1-compose-cache: 192.168.97.2
```

**Compose 를 쓰는 이유:** 같은 구성을 `docker run` 으로 만들면 명령이 길어지고, "지난번에 어떤
옵션으로 띄웠는지" 를 사람이 기억해야 한다. Compose 는 그 실행 설정을 **파일로 고정해 버전관리
대상**으로 만든다. 즉 실행 방법 자체가 문서가 되고, 팀원 누구나 `docker compose up -d` 한 줄로
같은 환경을 얻는다. ([`docker-compose.yml`](docker/docker-compose.yml) 상단 주석에 대응하는
`docker run` 명령을 적어 비교해 뒀다)

---

## 12) Git 설정 및 GitHub 연동

**실행:** `bash scripts/03-git-config.sh 2>&1 | tee logs/03-git-config.log`
**전체 로그:** [`logs/03-git-config.log`](logs/03-git-config.log)

```bash
$ git config user.name
jwyssey

$ git config user.email
jwkim.careers@gmail.com

$ git config init.defaultBranch
main

$ git branch --show-current
main

$ git remote -v
origin	git@github.com:jwyssey/codyssey-mission1.git (fetch)
origin	git@github.com:jwyssey/codyssey-mission1.git (push)
```

**연동이 실제로 동작한다는 증거** — 이 저장소의 커밋 이력 자체가 push 성공 기록이다.

```bash
$ git log --oneline -3
0a1d36f feat: 퇴실 정리 스크립트(exit.sh) 추가 — 토큰·기록·컨테이너 일괄 제거
2ced237 feat: Claude Code 세팅 스크립트(09) 추가 — 선택 항목, 퇴실 정리 포함
e0b3b16 fix: macOS 호환성 확보 및 Docker 목록 출력 개인정보 필터링

$ git status -sb
## main...origin/main            ← 원격과 동일한 상태 (push 완료)
```

### VS Code ↔ GitHub 연동 캡처

⏳ **남은 작업.** VS Code 에서 GitHub 로그인 및 저장소 연동 화면을 캡처해
`docs/img/vscode-github.png` 로 저장한 뒤 이 자리에 첨부한다.

캡처에 담을 것 (하나의 화면에 함께 보이면 가장 좋다):

- 좌측 하단 **Accounts** 아이콘 → GitHub 계정으로 로그인된 상태
- **Source Control** 패널에 이 저장소가 열려 있고 브랜치가 `main` 으로 표시됨
- 아래쪽 상태바의 원격 동기화 표시(`main*` / 동기화 아이콘)

> 토큰·비밀번호가 화면에 노출되지 않도록 주의한다. 계정 이메일은 커밋 메타데이터에 이미
> 포함된 값이므로 가리지 않아도 되지만, 그 외 계정 정보가 함께 보이면 가린다.

```markdown
![VS Code GitHub 연동](docs/img/vscode-github.png)
```

### Git 과 GitHub 의 역할 차이

**Git** 은 내 컴퓨터에서 도는 **로컬 버전관리 시스템**이다. 네트워크 없이도 `commit`, `branch`, `log`, `diff` 가
전부 동작한다. **GitHub** 는 그 저장소를 올려두고 여러 사람이 접근하게 해주는 **원격 협업 플랫폼**이며,
Pull Request, Issue, Actions 처럼 Git 자체에는 없는 협업 기능을 얹은 서비스다.
즉 Git 없이도 GitHub 는 의미가 없고, GitHub 없이도 Git 은 완전히 동작한다.

### (보너스) SSH 키 인증 설정

HTTPS + 토큰 대신 SSH 키로 인증하도록 구성했다.

```bash
$ ssh-keygen -t ed25519 -C "jwkim.careers@gmail.com" -f ~/.ssh/id_ed25519_jwyssey
$ ssh -i ~/.ssh/id_ed25519_jwyssey -o IdentitiesOnly=yes -T git@github.com
Hi jwyssey! You've successfully authenticated, but GitHub does not provide shell access.
```

**인증 방식 차이:** PAT(토큰)은 문자열이라 한 번 유출되면 그대로 재사용되고, 만료·스코프를 사람이 관리해야 한다.
SSH 키는 개인키가 로컬을 떠나지 않고 서명만 오가며, 만료 관리 대상이 아니다.
대신 개인키 파일 자체가 곧 자격증명이므로 파일 권한(`600`)과 passphrase 관리가 중요해진다.

이 저장소는 한 대의 머신에서 **두 개의 GitHub 계정을 섞이지 않게** 써야 해서, 폴더 단위로 계정을 분리했다.

```ini
# ~/.gitconfig
[includeIf "gitdir:/workspace/Codyssey/"]
	path = /root/.gitconfig-jwyssey
```

```ini
# /root/.gitconfig-jwyssey  — 이 경로 아래에서만 적용된다
[user]
	name = jwyssey
	email = jwkim.careers@gmail.com
[core]
	sshCommand = ssh -i /root/.ssh/id_ed25519_jwyssey -o IdentitiesOnly=yes
[credential]
	helper =                       ; 상위 설정의 헬퍼 체인을 비운다
	helper = store --file=<이 계정 전용 파일>
[url "git@github.com:"]
	insteadOf = https://github.com/
```

`credential.helper` 를 **빈 값으로 한 번 리셋**하는 것이 핵심이다. Git 의 헬퍼 설정은 덮어쓰기가 아니라
누적이라, 리셋하지 않으면 시스템/전역에 설정된 다른 계정의 헬퍼가 먼저 응답해 엉뚱한 계정으로 인증된다.
`IdentitiesOnly=yes` 도 같은 목적으로, 기본 키(`~/.ssh/id_ed25519`)로 흘러가는 폴백을 막는다.

**검증:**

```bash
# 이 폴더 안 — 미션 계정
$ git config user.name && git config user.email
jwyssey
jwkim.careers@gmail.com

# 이 폴더 밖 — 기존 계정 그대로, 전용 키는 새어나가지 않는다
$ git ls-remote git@github.com:jwyssey/... 
git@github.com: Permission denied (publickey).
```

---

## 13) 트러블슈팅

### <a id="ts1"></a>#1. SSH 키를 등록했는데 `Permission denied (publickey)`

**문제**
GitHub 에 공개키를 정상 등록하고 지문(fingerprint)까지 일치를 확인했는데, 연결 테스트가 실패했다.

```bash
$ GIT_SSH_COMMAND="ssh -i ~/.ssh/id_ed25519_jwyssey -o IdentitiesOnly=yes" ssh -T git@github.com
git@github.com: Permission denied (publickey).
```

**원인 가설**
1. 공개키가 아직 GitHub 에 반영되지 않았다(전파 지연)
2. 등록한 키와 로컬 키가 다르다
3. 명령이 의도한 키를 실제로 쓰고 있지 않다

**확인**
가설 2는 지문 비교로 먼저 배제했다(`ssh-keygen -lf` 결과가 GitHub 화면의 `SHA256:...` 과 일치).
`ssh -v` 로 실제 시도한 키를 확인하니, 지정한 전용 키를 **아예 제시조차 하지 않고** 있었다.

```bash
$ ssh -vT git@github.com
debug1: Offering public key: /root/.ssh/id_ed25519 ED25519 SHA256:5/WoDK...   ← 기본 키만 시도
                                                   ↑ 전용 키가 목록에 없음
```

**해결**
`GIT_SSH_COMMAND` 는 **git 이 읽어서 ssh 를 실행할 때 쓰는 환경변수**다.
`ssh` 를 직접 호출하면 이 변수는 아무 의미가 없어, 지정한 `-i` 옵션이 통째로 무시되고 기본 키로 시도된 것이었다.
옵션을 `ssh` 에 직접 전달하니 즉시 성공했다.

```bash
$ ssh -i ~/.ssh/id_ed25519_jwyssey -o IdentitiesOnly=yes -T git@github.com
Hi jwyssey! You've successfully authenticated, but GitHub does not provide shell access.
```

**배운 점**
"환경변수를 붙였으니 적용됐겠지" 를 검증 없이 믿으면 안 된다. 그리고 이 경우처럼 **증상(인증 실패)과
원인(옵션 미적용)이 전혀 다른 층위**에 있을 때는, 추측을 늘리기보다 `-v` 로 실제 동작을 관찰하는 쪽이 훨씬 빠르다.

---

### <a id="ts2"></a>#2. 권한을 `000` 으로 바꿨는데도 파일이 읽혔다

**문제**
권한 실습을 위해 파일 권한을 제거했는데도 `cat` 이 정상 동작했다. 디렉토리를 `700` 으로 바꿔도 접근이 됐다.

**원인 가설**
1. `chmod` 가 실제로 적용되지 않았다
2. 캐시 때문에 이전 내용이 보인다
3. 실행 주체가 권한 검사 대상이 아니다

**확인**
`stat` 으로 확인하니 권한은 정상 적용된 상태였다(가설 1 배제).

```bash
$ stat -c "%a %A %n" hello.sh
0 ---------- hello.sh        ← 권한은 분명히 000

$ id
uid=0(root) gid=0(root) groups=0(root)     ← 실행 주체가 root
```

**해결**
root 는 `CAP_DAC_OVERRIDE` 능력을 가져 **일반적인 파일 권한 검사를 우회**한다.
즉 "권한이 없어 실패하는" 장면 자체가 root 로는 재현되지 않는다.
실습용 일반 사용자를 만들어 그 사용자 자격으로 접근하도록 스크립트를 고쳤다.

```bash
$ useradd -m -s /bin/bash codyssey_test
$ runuser -u codyssey_test -- bash -c 'cat hello.sh'
cat: hello.sh: Permission denied      ← 이제 의도한 대로 막힌다
```

또한 샌드박스 위치를 홈 디렉토리에서 `/tmp` 로 옮겼다. 홈 디렉토리는 `700` 이라 다른 사용자가 애초에
진입할 수 없어, 정작 실험하려는 **파일 자체의 권한 차이가 상위 디렉토리 권한에 가려지기** 때문이다.

**배운 점**
권한은 "파일에 적힌 값" 만으로 결정되지 않는다. **누가 접근하는가**와 **거기까지 가는 경로의 권한**이 함께 작용한다.
평소 `sudo` 로 문제가 "사라지는" 경험의 원리가 이것이고, 반대로 root 로만 테스트하면 권한 버그를 절대 못 잡는다.

---

### <a id="ts3"></a>#3. Dev Container 안에서 Docker 실습을 할 수 있는가

**문제**
작업 중인 VS Code Dev Container 안에서 그대로 Docker 실습을 진행하려 했으나 `docker` 명령이 없었다.

```bash
$ which docker
(없음)
$ ls -la /var/run/docker.sock
docker.sock 없음
```

**원인 가설**
1. Docker CLI 만 설치하면 된다
2. 컨테이너 안에 Docker 엔진을 통째로 설치한다 (DinD)
3. 호스트의 Docker 소켓을 연결해 CLI 만 쓴다 (DooD)

**확인 / 판단**
가설 1은 성립하지 않는다. CLI 는 데몬에 명령을 전달할 뿐이라 붙을 데몬이 없으면 아무것도 못 한다.

가설 2(DinD)는 이 컨테이너의 권한을 확인해 배제했다. 데몬을 띄우려면 네트워크 스택과 cgroup 을
조작해야 해서 `CAP_SYS_ADMIN`, `CAP_NET_ADMIN` 이 필요하다.

```bash
$ grep CapEff /proc/self/status
CapEff:	00000000a80425fb          ← Docker 기본 권한 집합. CAP_SYS_ADMIN 없음

$ which iptables
(없음)                            ← 컨테이너 네트워크를 만들 수 없다

$ ls /dev/net/tun
/dev/net/tun 없음
```

즉 "설치를 시도해 볼" 여지가 아니라 **구조적으로 불가능**하다. 컨테이너를 `--privileged` 로 다시
띄우면 되지만 devcontainer 설정 변경과 재빌드가 필요하고, 교육 환경의 권한 제한 취지와도 맞지 않는다.

가설 3(DooD)은 설치는 간단하지만 **`-v` 의 경로가 호스트 기준으로 해석**된다. 컨테이너 안에서
`-v $(pwd)/site:/usr/share/nginx/html` 을 실행하면 그 경로를 호스트에서 찾기 때문에, 의도한 디렉토리가
아니라 빈 디렉토리가 마운트된다. 이번 미션의 핵심 검증 항목이 바인드 마운트라 정면으로 충돌한다.

**해결**
Docker 파트는 호스트 환경에서 수행하기로 했다. 대신 Docker 가 필요 없는 터미널·권한·Git 파트는
Dev Container 안에서 먼저 끝내고, 로그는 파일로 남겨 그대로 저장소에 옮겼다.

**배운 점**
"컨테이너 안에서 컨테이너를 돌린다" 는 한 가지 방법이 아니라 성질이 다른 두 가지 방법이고,
그중 무엇을 고르냐에 따라 **경로와 네트워크의 기준점이 달라진다**. 이번 미션의 학습 목표(포트 매핑과
마운트를 눈으로 확인하기)에는 기준점이 단순한 환경이 맞다고 판단했다.

---

### <a id="ts4"></a>#4. 퇴실 정리 스크립트가 저장소를 지울 뻔했다 (macOS 대소문자 문제)

**문제**
`exit.sh` 의 실습 파일 정리 단계를 처음에는 부모 디렉토리째로 지우도록 썼다.
`01-terminal-basics.sh` 가 `$HOME/codyssey/practice` 를 만들기 때문에, 그 부모를 지우면 깔끔할 것 같았다.

```bash
rm -rf "$HOME/codyssey"     # ← 실습 샌드박스를 지우려는 의도
```

`--dry-run` 출력을 검토하다가 이 저장소의 클론 위치가 눈에 걸렸다.

```bash
$ pwd
/Users/<user>/Codyssey/codyssey-mission1     ← 저장소가 ~/Codyssey 안에 있다

$ [ -e "$HOME/codyssey" ] && echo "존재로 판정됨"
존재로 판정됨                                 ← 실제 디렉토리 이름은 Codyssey (대문자 C)
```

**원인**
macOS 기본 파일시스템(APFS)은 **대소문자를 구분하지 않는다.** 그래서 `$HOME/codyssey` 가
저장소를 담고 있는 `~/Codyssey` 로 해석된다. 저 `rm -rf` 는 실습 샌드박스가 아니라
**저장소와 그 형제 폴더 전부**를 지운다. Linux 에서 짜고 검증했다면 서로 다른 두 디렉토리이므로
아무 문제 없이 통과했을 코드다.

**해결**
삭제 대상을 "스크립트가 실제로 만든 하위 디렉토리" 로만 좁혔다. 부모는 `rm -rf` 대상에서 빼고,
비어 있을 때만 `rmdir` 로 정리한다.

```bash
for d in "$HOME/codyssey/practice" "/tmp/codyssey/permission-practice"; do
  [ -e "$d" ] && rm -rf "$d"
done
# 부모는 비어 있을 때만. 비었는지는 rmdir 의 실패에 기대지 않고 직접 확인한다 —
# 그래야 --dry-run 출력이 실제 동작과 어긋나지 않는다.
[ -z "$(ls -A "$d" 2>/dev/null)" ] && rmdir "$d"
```

**배운 점**
같은 이름이 OS 에 따라 다른 대상을 가리킬 수 있다. 대소문자만 다른 경로는 Linux 에서는 별개의
디렉토리지만 macOS 에서는 같은 디렉토리다 — [트러블슈팅 #3](#ts3)에서 겪은 "기준점이 달라진다" 와
같은 종류의 함정이다.

더 중요한 것은 순서다. 삭제 스크립트는 **"무엇을 지울까" 보다 "무엇을 지우지 않을까" 를 먼저 정해야
한다.** 대상을 "내가 만든 것" 으로 최소화해두면 이런 사고는 애초에 성립하지 않는다.
`--dry-run` 을 먼저 만들어 둔 것이 실제로 값을 했다.

---

### <a id="ts5"></a>#5. `docker stats --filter` 는 존재하지 않는다 (그리고 그게 개인정보 문제였다)

**문제**
Docker 파트를 처음 실행했을 때 `04` 와 `06` 스크립트가 리소스 확인 단계에서 실패했다.

```bash
$ docker stats --no-stream --filter "name=^m1-"
unknown flag: --filter
Usage:  docker stats [OPTIONS] [CONTAINER...]
(exit code: 125)
```

**원인 가설**
1. Docker 버전이 낮아 옵션이 없다
2. OrbStack 의 CLI 가 옵션을 지원하지 않는다
3. `docker stats` 에는 애초에 `--filter` 가 없다

**확인**
가설 1·2는 `--help` 로 바로 배제했다. Docker 28.5.2 의 `docker stats` 옵션은
`-a/--all`, `--format`, `--no-stream`, `--no-trunc` 뿐이고 `--filter` 가 없다.
Usage 줄이 `[CONTAINER...]` 인 것이 답이다 — **대상을 인자로 직접 받는 명령**이다.
`docker ps` 에 `--filter` 가 있어서 같은 방식이 통할 것이라 가정한 것이 잘못이었다.

**해결 — 단순 치환으로 끝내면 안 되는 이유**
`--filter` 를 그냥 지우면 동작은 하지만, 인자가 없는 `docker stats` 는 **실행 중인 컨테이너 전체**를
출력한다. 그러면 같은 머신에서 돌고 있는 다른 프로젝트의 컨테이너 이름이 Public 저장소 로그에
그대로 남는다. `04` 스크립트가 목록 조회를 필터링한 것과 같은 문제가 여기서 되살아난다.

그래서 `docker ps` 로 대상을 먼저 추린 뒤 **인자로 넘기는** 헬퍼를 `_common.sh` 에 넣었다.

```bash
stats_m1() {
  local filter="${1:-^m1-}" ids
  ids="$(docker ps -q --filter "name=$filter" 2>/dev/null | tr '\n' ' ')"
  if [ -z "$ids" ]; then
    note "실행 중인 컨테이너($filter)가 없어 stats 를 건너뛴다."
    return 0
  fi
  run "docker stats --no-stream $ids"
}
```

```bash
$ docker stats --no-stream 9687bca52436      ← 실습 컨테이너만 대상
CONTAINER ID   NAME              CPU %   MEM USAGE / LIMIT     MEM %   PIDS
9687bca52436   m1-stats-target   0.00%   1.949MiB / 15.67GiB   0.01%   1
```

**배운 점**
비슷해 보이는 명령이라도 인터페이스는 제각각이다. `ps` 는 필터로 고르고 `stats` 는 인자로 받는다.
그리고 **에러를 없애는 것과 요구사항을 만족시키는 것은 다르다.** 옵션 하나를 지우면 에러는 사라지지만
개인정보 노출이 생긴다. 실패한 명령을 고칠 때는 "왜 그 옵션을 붙였는가" 를 먼저 봐야 한다.
이 버그는 **스크립트를 실제로 실행해 보기 전까지 드러나지 않았다** — 작성만 해두고 검증하지 않은
코드는 동작한다고 말할 수 없다는 사실을 확인한 사례다.

---

## 14) 재현 방법

```bash
git clone https://github.com/jwyssey/codyssey-mission1.git
cd codyssey-mission1

bash scripts/setup-workstation.sh     # 초기 세팅 (커밋 작성자, 자격증명 방식, Docker 점검)

# Docker 없이 실행 가능
bash scripts/01-terminal-basics.sh    # 터미널 기본 조작
bash scripts/02-permissions.sh        # 권한 실습 (root 면 실습용 사용자 자동 생성)
bash scripts/03-git-config.sh         # Git 설정 확인 (민감정보 마스킹 적용)

# Docker 필요
bash scripts/04-docker-check.sh       # 이하 7번 항목 참조

# 선택 — 미션1 평가 항목이 아니다 (개발 보조 도구)
bash scripts/09-claude-setup.sh        # Claude Code CLI 설치 / 인증
bash scripts/09-claude-setup.sh status # 상태만 확인

# 퇴실 (공용 머신이면 반드시)
bash scripts/exit.sh --dry-run         # 무엇을 지울지 먼저 확인
bash scripts/exit.sh                   # 정리 실행
```

`09-claude-setup.sh` **만 예외적으로 `$HOME` 을 건드린다.** 나머지 스크립트는 저장소 범위 밖을
바꾸지 않지만, Claude Code 는 `~/.local` 에 설치되고 로그인 토큰이 macOS 로그인 키체인에
영구 저장된다 — 위에서 git 자격증명을 일부러 디스크에 남기지 않게 해둔 것과 정면으로 충돌한다.
그래서 `setup-workstation.sh` 에 자동으로 딸려오게 하지 않고 별도 스크립트로 분리했고,
설치 전 확인을 받으며, 같은 스크립트에 퇴실용 정리 명령을 함께 넣었다.

```bash
bash scripts/09-claude-setup.sh cleanup --purge   # 로그아웃 + 기록/설정/설치본 제거
```

### 퇴실 정리 — `exit.sh`

`setup-workstation.sh` 가 "들어올 때" 를 고정한 스크립트라면, `exit.sh` 는 **"나갈 때" 를 고정한 스크립트**다.
교육장 PC 는 비고정석이라 다음 사용자가 같은 계정으로 그 머신을 쓴다. 퇴실 절차를 기억에 의존하면
반드시 하나씩 빠뜨리기 때문에, 항목과 **순서**를 스크립트에 박아뒀다.

```bash
bash scripts/exit.sh status       # 지금 이 머신에 남아 있는 것만 점검 (변경 없음)
bash scripts/exit.sh --dry-run    # 실행할 명령만 출력 (변경 없음)
bash scripts/exit.sh              # 계획을 보여주고 확인받은 뒤 정리
bash scripts/exit.sh --all --yes  # 작업 폴더·베이스 이미지까지 전부 제거 (비대화형)
```

| 순서 | 정리 대상 | 왜 넘기면 안 되는가 |
|---|---|---|
| 0 | (점검) 미커밋·미푸시·stash | 지우기 전에 작업물이 원격에 있는지 먼저 확인한다 |
| 1 | `m1-` 컨테이너·볼륨, compose 서비스, 빌드 이미지 | 실습 부산물 |
| 2 | `~/codyssey/practice`, `/tmp/codyssey/permission-practice` | 실습 파일 |
| 3 | Claude Code 로그아웃 + `~/.claude` + 설치본 | 로그인 토큰이 **로그인 키체인에 영구 저장**된다 |
| 4 | 미션용 SSH 개인키, `known_hosts` 의 github.com | 개인키는 만료가 없다 — 그 자체가 계정 접근 권한이다 |
| 5 | `credential-cache` 종료, 평문/키체인 토큰 | 메모리 캐시라도 8시간은 살아 있다 |
| 6 | 실습용 사용자 `codyssey_test` | `02` 를 root 로 실행했을 때만 생성됨 |
| 7 | 작업 폴더 | `--remove-repo` 지정 시, **커밋·푸시가 끝났을 때만** |

설계상 정한 것들:

- **순서에 의미가 있다.** git 상태 점검이 0번이고 자격증명 파기가 5번인 이유는, 미푸시 커밋이
  남아 있을 때 `push` 를 하려면 토큰이 아직 살아 있어야 하기 때문이다. 자격증명부터 파기하면
  토큰을 다시 꺼내 입력해야 한다. 작업 폴더 삭제는 되돌릴 수 없으므로 언제나 마지막이다.
- **작업물이 원격에 없으면 폴더를 지우지 않는다.** 0번 점검에서 미커밋·미푸시·stash 가 발견되면
  `--remove-repo` 를 줘도 폴더 삭제만 거부하고, 나머지 정리(토큰·기록·컨테이너)는 그대로 진행한다.
- **"이 저장소가 만든 것" 만 지운다.** `m1-` 접두어가 아닌 컨테이너, 다른 계정의 키체인 항목은
  건드리지 않는다. 우리가 만들지 않았을 수도 있는 것(`github.com` 키체인 항목, `~/.git-credentials`)은
  **계정명이 일치할 때만** 지우고, 그 외에는 삭제 명령만 안내한다.
- **베이스 이미지는 기본적으로 남긴다.** 우리가 만든 것이 아니고 같은 머신의 다른 작업이 쓰고 있을 수
  있다. 머신을 완전히 비워야 할 때만 `--purge-images` 로 함께 지운다.
- **모든 변경은 `apply()` 하나를 통과한다.** `--dry-run` 이 정말 아무것도 바꾸지 않는다는 것을
  함수 한 곳에서 보장하기 위한 것이다. 곳곳에 `if DRY_RUN` 을 흩뿌리면 언젠가 한 곳을 빠뜨린다.
- **스크립트가 할 수 없는 일은 목록으로 출력한다.** 브라우저 세션, GitHub 에 등록된 SSH 공개키와
  PAT 은 로컬에서 지울 수 없다. "스크립트를 돌렸으니 끝났다" 고 착각하는 것이 가장 위험하다.
- **Claude Code 정리는 `09-claude-setup.sh cleanup --purge` 에 위임한다.** 같은 삭제 경로를 두 곳에
  두면 한쪽만 고쳐놓고 잊는다.

`setup-workstation.sh` 는 **`--global` 설정을 건드리지 않는다.** 교육장 PC 가 비고정석·초기화 환경이라
매번 같은 세팅을 반복해야 하는데, 공용 머신의 전역 설정을 바꾸면 다음 사용자에게 그대로 남기 때문이다.
모든 설정을 이 저장소 범위로만 적용하고, 자격증명은 디스크가 아닌 메모리 캐시에만 두도록 구성했다.

**환경 의존성 안내**

- **OS 차이는 스크립트가 흡수한다.** `stat` 은 GNU(`-c`)와 BSD/macOS(`-f`)의 옵션이 다르므로
  `scripts/_common.sh` 의 `perm()` 이 `uname` 으로 판별해 알맞은 문법을 쓴다.
- **절대경로를 하드코딩하지 않았다.** 저장소 위치는 스크립트 자신의 경로에서 계산하므로
  어디에 클론해도 동작한다.
- `02-permissions.sh` 는 실행 주체에 따라 검증 방식이 갈린다. 일반 사용자로 실행하면 본인 계정으로
  검증하고, root 로 실행하면 `useradd`/`runuser` 로 실습용 사용자를 만든다 (root 는 권한 검사를
  우회하므로 — [트러블슈팅 #2](#ts2)). macOS 에서는 보통 일반 사용자이므로 전자에 해당한다.
- 실습은 `$HOME/codyssey/practice` 와 `/tmp/codyssey/permission-practice` 안에서만 이뤄지며,
  실행할 때마다 해당 디렉토리를 새로 만든다. 저장소 파일이나 시스템 파일은 건드리지 않는다.
- Docker 스크립트가 만드는 컨테이너·볼륨은 모두 `m1-` 접두어를 쓴다. 기존에 돌고 있는 다른
  컨테이너를 건드리지 않기 위한 것이며, 정리도 이 접두어 기준으로만 한다.

---

## 15) 보안 · 개인정보 처리

- 최초 커밋으로 `.gitignore` 를 먼저 올려 `.env`, `*.pem`, `*.key`, 토큰 파일이
  실수로도 올라가지 않게 했다. Public 저장소는 한 번 올라가면 되돌릴 수 없기 때문이다.
- `git config --list` 출력에는 이 미션과 무관한 개인 계정 정보와 로컬 절대경로가 섞인다.
  `scripts/03-git-config.sh` 안의 `mask()` 가 다른 계정의 이메일·이름, 자격증명 헬퍼 경로,
  토큰 형태 문자열(`ghp_*`, `github_pat_*`)을 치환한 뒤 출력한다.
- 커밋 작성자 이메일은 어차피 모든 커밋 메타데이터에 남는 값이라 마스킹하지 않았다.
- **Docker 목록 조회는 이 실습 관련 항목만 필터링해 출력한다.** `docker images` / `docker ps -a` /
  `docker stats` 를 그대로 남기면 같은 머신에서 돌고 있는 **다른 프로젝트의 이미지·컨테이너 이름이
  전부 노출**된다. 팀 작업물이나 사내 프로젝트 이름이 Public 저장소에 남는 것은 피해야 하므로,
  `--filter` 로 실습 대상만 추리고 전체 개수만 별도로 표시했다. 명령이 동작함을 보이는 데는 지장이 없다.
  (`scripts/04-docker-check.sh` 상단 주석에 근거를 기록)
- macOS/Linux 의 홈 디렉토리 경로(`/Users/<이름>`, `/home/<이름>`)도 계정명이 드러나므로
  `03-git-config.sh` 의 `mask()` 에서 치환한다.
- **Docker 로그의 절대경로도 마스킹한다.** docker 는 바인드 마운트 경로·빌드 컨텍스트·
  `compose config` 를 전부 절대경로로 출력한다. macOS 홈 경로에는 OS 계정명이 들어가므로
  (`/Users/<계정명>`) 그대로 두면 계정명이 로그 곳곳에 박힌다. `_common.sh` 의 `run()` 이
  명령과 출력(stderr 포함)을 `mask_home()` 에 통과시켜 `$HOME` 을 `~` 로 줄인다.
  실습이 어느 디렉토리를 대상으로 했는지는 `~` 로도 그대로 드러나므로 정보 손실이 없다.
  다만 로그의 `-v '~/...'` 는 따옴표 안이라 그대로 붙여 쓰면 확장되지 않는다 —
  실제 경로는 스크립트가 자기 위치에서 계산하므로 재현 시에는 스크립트를 그대로 실행하면 된다.
- **`claude auth status` 출력도 마스킹한다.** 이 명령은 로그인 이메일·조직 ID·조직명을 JSON 으로
  그대로 뱉는다. 확인하려는 것은 "로그인됐는가 / 어떤 방식인가" 이지 계정 자체가 아니므로,
  `09-claude-setup.sh` 의 `mask_auth()` 가 해당 필드와 이메일 형태 문자열을 치환한 뒤 출력한다.
  홈 디렉토리 절대경로도 `~` 로 줄여서 출력한다.
- SSH **개인키는 저장소에 포함하지 않는다.** `.gitignore` 에 `id_ed25519*` 를 넣어 차단했고,
  문서에는 공개키 지문과 인증 성공 출력만 남겼다.
- **머신에 남는 자격증명은 퇴실 스크립트로 회수한다.** 저장소에 올리지 않는 것만으로는 부족하다.
  PAT 은 메모리 캐시에, Claude Code 토큰은 로그인 키체인에, SSH 개인키는 파일로 **그 머신에** 남고
  다음 사용자에게 그대로 넘어간다. `scripts/exit.sh` 가 이 세 가지를 한 번에 파기하고,
  정리 후 남은 것을 같은 기준으로 다시 출력해 눈으로 확인시킨다. → [14번 항목](#퇴실-정리--exitsh)
