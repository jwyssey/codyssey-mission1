# 미션1 — 상세 기록

> 터미널 · Docker · Git/GitHub 세 가지 도구를 직접 세팅하고, **"실행 결과로" 검증**한 전체 기록.
> 모든 명령은 입력과 출력을 함께 로그로 남겼으며, 이 문서에서 전부 링크로 접근할 수 있다.
>
> **요약본을 먼저 보려면 → [`README.md`](README.md)** (A4 2장 분량)
> 평가 항목별 대응은 → [`docs/EVALUATION.md`](docs/EVALUATION.md)

---

## <a id="0-평가-항목-대응-요약"></a>0) 평가 항목 대응 요약

평가지 항목별 근거 위치를 먼저 정리한다. 항목별 상세 답안은 **[`docs/EVALUATION.md`](docs/EVALUATION.md)** 에 따로 두었다.

| 평가 항목 | 확인 지점 | 로그 |
|---|---|---|
| **1. 기능 동작 검증** | | |
| 폴더/파일 생성·이동·삭제 | [5번](#5-터미널-기본-조작) | [`01`](logs/01-terminal-basics.log) |
| 파일 권한 변경 결과 | [6번](#6-권한-실습-변경-전--변경-후) | [`02`](logs/02-permissions.log) |
| `docker --version` · 데몬 동작 | [9번](#9-docker-설치점검-및-컨테이너-실행-실습) | [`04`](logs/04-docker-check.log) |
| `docker run hello-world` | [9번](#hello-world-실행--이미지가-없으면-자동으로-받아온다) | [`04`](logs/04-docker-check.log) |
| 이미지/컨테이너 목록 확인 **및 정리** | [10번](#10-이미지컨테이너-목록-확인-및-정리) | [`11`](logs/11-docker-cleanup.log) |
| Dockerfile 이미지 빌드 | [8번](#8-커스텀-이미지-설계) · [11번](#커스텀-이미지-빌드-성공) | [`06`](logs/06-docker-build-run.log) |
| 매핑된 포트로 접속 | [11번](#11-포트-매핑-및-접속-증거) | [`06`](logs/06-docker-build-run.log) |
| 볼륨 데이터가 컨테이너 삭제 후 유지 | [13번 B](#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다) | [`07`](logs/07-docker-mount-volume.log) |
| Git 설정 및 GitHub 연동 | [14번](#14-git-설정-및-github-연동) · [연동 증거](#vs-code--github-연동-캡처) | [`03`](logs/03-git-config.log) |
| **2. 동작 구조 설계** | | |
| 디렉토리 구조를 어떤 기준으로 구성했는가 | [4번](#4-저장소-구조와-구성-기준) | — |
| 포트/볼륨을 어떤 방식으로 재현 가능하게 정리했는가 | [15번](#15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법) | — |
| **3. 핵심 기술 원리 적용** | | |
| 이미지 vs 컨테이너 (빌드/실행/변경) | [16-1](#16-1-이미지와-컨테이너의-차이--빌드--실행--변경) | [`11`](logs/11-docker-cleanup.log) |
| 컨테이너 내부 포트로 직접 접속할 수 없는 이유·필요한 이유 | [16-2](#16-2-컨테이너-내부-포트로-왜-직접-접속할-수-없는가) | [`06`](logs/06-docker-build-run.log) · [`10`](logs/10-port-conflict.log) |
| 절대경로/상대경로를 어떤 상황에서 선택하는가 | [16-3](#16-3-절대경로--상대경로는-언제-무엇을-고르는가) | [`01`](logs/01-terminal-basics.log) |
| 권한 숫자 표기(755, 644) 결정 규칙 | [16-4](#16-4-권한-숫자-표기는-어떤-규칙으로-결정되는가) | [`02`](logs/02-permissions.log) |
| **4. 심층 인터뷰** | | |
| 호스트 포트 사용 중 → 진단 순서 | [12번](#12-포트-충돌-진단--실패-경로-재현) · [17-1](#17-1-호스트-포트가-이미-사용-중일-때-어떤-순서로-진단하는가) | [`10`](logs/10-port-conflict.log) |
| 컨테이너 삭제 후 데이터 소실 방지 대안 | [17-2](#17-2-컨테이너-삭제-후-데이터가-사라지는-것을-어떻게-막는가) | [`07`](logs/07-docker-mount-volume.log) |
| 가장 어려웠던 지점 (가설→확인→조치) | [17-3](#17-3-가장-어려웠던-지점) · [트러블슈팅 #3](#ts3) | — |
| **5. 보너스** | | |
| Docker Compose (기초·멀티·운영·환경변수) | [13번 하단](#보너스-docker-compose-검증-결과) | [`08`](logs/08-docker-compose.log) |
| GitHub SSH 키 설정 | [14번 하단](#보너스-ssh-키-인증-설정) | — |

**GUI 캡처 4장 모두 확보.** 스크립트로 자동화할 수 없는 증거들이며, 로그와 같은 마스킹 기준을 적용했다.
→ [브라우저 접속](#브라우저-접속-캡처) · [대화형 진입](#대화형-진입-캡처) · [exec vs attach](#대화형-진입-캡처) · [GitHub 연동](#vs-code--github-연동-캡처)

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

**성공 경로만 남기지 않았다.** 실패해야 배울 수 있는 것들 — 권한이 없어 막히는 순간([6번](#6-권한-실습-변경-전--변경-후)),
포트가 이미 물려 있어 기동에 실패하는 순간([12번](#12-포트-충돌-진단--실패-경로-재현)),
볼륨 없이 데이터가 사라지는 순간([13번 B](#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다)) — 은
**의도적으로 재현해서** 로그로 남겼다.

---

## 2) 실행 환경

작업을 **세 환경에서 나눠 수행**했다. 환경이 나뉜 이유는 [트러블슈팅 #3](#ts3) 에 정리했다.

| | 환경 A | 환경 B | 환경 C |
|---|---|---|---|
| **무엇** | VS Code Dev Container | macOS + OrbStack | Linux 호스트 (A 의 호스트 머신) |
| **담당 파트** | 터미널 · 권한 · Git (`01`~`03`) | Docker 본편 (`04`~`08`) | 포트 충돌 · 정리 (`10`, `11`) |
| **Docker** | 사용 불가 ([TS#3](#ts3)) | 28.5.2 / OrbStack | 27.1.1 / Docker Engine |

**환경 A — 터미널 / 권한 / Git 파트** (VS Code Dev Container)

| 항목 | 값 | 확인 방법 |
|---|---|---|
| OS | Ubuntu 22.04.3 LTS | `cat /etc/os-release` |
| 커널 | Linux 6.2.0-26-generic (x86_64) | `uname -srm` |
| 쉘 | bash 5.1.16 | `bash --version` |
| 터미널 | VS Code 통합 터미널 | — |
| Git | 2.34.1 | `git --version` |
| Docker | 사용 불가 (엔진 없음, 권한 부족) | [트러블슈팅 #3](#ts3) |

**환경 B — Docker 본편** (macOS + OrbStack)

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

**환경 C — 포트 충돌 진단 / 정리 파트** (Linux 호스트, 환경 A 데브컨테이너를 띄운 그 머신)

| 항목 | 값 | 확인 방법 |
|---|---|---|
| OS | Ubuntu 22.04.3 LTS | `cat /etc/os-release` |
| 커널 | Linux 6.2.0-26-generic (x86_64) | `uname -srm` |
| 쉘 | bash 5.1.16 | `bash --version` |
| Docker | 27.1.1 (build 6312585) — 네이티브 엔진 | `docker --version` |
| Docker Compose | v2.29.1 | `docker compose version` |
| Git | 2.34.1 | `git --version` |
| 실행 주체 | 일반 사용자 (`docker` 그룹) — `sudo` 없이 실행 | `id` |

환경 C 를 따로 쓴 이유는 두 가지다. 첫째, [트러블슈팅 #3](#ts3) 의 결론대로 **Docker 는 호스트에서 돌려야
경로·네트워크의 기준점이 단순**하다. 둘째, 포트 충돌 진단([12번](#12-포트-충돌-진단--실패-경로-재현))은
`ss`/`lsof` 같은 **OS 별 도구 차이**가 핵심이라, macOS(BSD) 에서만 확인하고 끝내면 절반만 검증한 셈이 된다.
같은 스크립트가 Linux 에서도 그대로 도는 것까지 확인했다.

> **같은 스크립트가 세 환경에서 다 돈다.** `scripts/_common.sh` 가 OS 차이를 흡수한다 —
> `stat`(GNU `-c` / BSD `-f`)은 `perm()`, 포트 조회(`ss` / `lsof`)는 `port_listener_cmd()`,
> 홈·저장소 절대경로 마스킹은 `mask_home()` 이 담당한다. 스크립트 어디에도 특정 머신의
> 절대경로가 하드코딩되어 있지 않다.

### 왜 Docker Desktop 이 아니라 OrbStack 인가 (환경 B)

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

---

## 3) 수행 체크리스트

**터미널 · 권한**

- [x] 터미널 기본 조작 (위치/목록/이동/생성/복사/이름변경/삭제/내용확인/빈 파일) → [5번](#5-터미널-기본-조작)
- [x] 숨김 파일 포함 목록 확인 (`ls -a`) → [5번](#숨김-파일)
- [x] 절대경로 · 상대경로 차이 실증 + 선택 기준 정리 → [5번](#절대경로-vs-상대경로) · [16-3](#16-3-절대경로--상대경로는-언제-무엇을-고르는가)
- [x] **파일** 권한 변경 실험 (644 → 755 → 000, 변경 전/후 비교) → [6번](#실험-a--파일-권한-644--755)
- [x] **디렉토리** 권한 변경 실험 (755 → 644 → 000, 변경 전/후 비교) → [6번](#실험-b--디렉토리-권한-755--644--000)
- [x] 권한 숫자 표기 규칙 설명 → [16-4](#16-4-권한-숫자-표기는-어떤-규칙으로-결정되는가)

**Docker**

- [x] 설치 및 점검 (`docker --version`, `docker info`) → [9번](#설치-및-데몬-확인)
- [x] 기본 운영 (`images` / `ps` / `ps -a` / `logs` / `stats`) → [9번](#운영-명령--logs--stats) · [`logs/04`](logs/04-docker-check.log)
- [x] `hello-world` 실행 → [9번](#hello-world-실행--이미지가-없으면-자동으로-받아온다)
- [x] `ubuntu` 컨테이너 실행 + 내부 명령 (`ls` / `echo` / `cat`) → [9번](#ubuntu-컨테이너-실행--컨테이너는-주-프로세스를-감싼-것이다)
- [x] attach / exec 차이 관찰·정리 → [9번](#attach-와-exec-의-차이-종료--유지)
- [x] 이미지/컨테이너 목록 확인 **및 정리** (`rm` / `rmi` / `volume rm`) → [10번](#10-이미지컨테이너-목록-확인-및-정리)
- [x] Dockerfile 기반 커스텀 이미지 빌드 → [8번](#8-커스텀-이미지-설계) · [`logs/06`](logs/06-docker-build-run.log)
- [x] 포트 매핑 동작 검증 (호스트 8080 / 8081 / 8083) → [11번](#11-포트-매핑-및-접속-증거)
- [x] 포트 충돌 재현 및 진단 순서 검증 → [12번](#12-포트-충돌-진단--실패-경로-재현)
- [x] 바인드 마운트 반영 검증 (호스트 변경 전/후) → [13번 A](#a-바인드-마운트--호스트-변경이-즉시-반영된다)
- [x] 볼륨 영속성 검증 (컨테이너 삭제 전/후) → [13번 B](#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다)
- [x] `ubuntu` 컨테이너 **대화형 진입 캡처** (`-it` / `exec` / `attach` 화면) → [9번](#대화형-진입-캡처)
- [x] 포트 매핑 **브라우저 접속 캡처** (2회, 주소창 포함) → [11번](#브라우저-접속-캡처)

**Git / GitHub**

- [x] 사용자 정보 · 기본 브랜치 설정 (`git config --list`) → [14번](#14-git-설정-및-github-연동)
- [x] GitHub 저장소 연동 (push 성공 이력) → [14번](#연동이-실제로-동작한다는-증거)
- [x] Git 과 GitHub 의 역할 차이 정리 → [14번](#git-과-github-의-역할-차이)
- [x] **VS Code ↔ GitHub 연동 캡처** → [14번](#vs-code--github-연동-캡처)

**문서 / 설계 / 보안**

- [x] 디렉토리 구조 구성 기준 설명 → [4번](#4-저장소-구조와-구성-기준)
- [x] 포트/볼륨 재현 방식 설명 → [15번](#15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법)
- [x] 핵심 기술 원리 4문답 → [16번](#16-핵심-기술-원리)
- [x] 심층 인터뷰 3문답 → [17번](#17-심층-인터뷰-답안)
- [x] 트러블슈팅 2건 이상 기록 (현재 5건) → [18번](#18-트러블슈팅)
- [x] 민감정보 마스킹 (로그·문서 전체) → [20번](#20-보안--개인정보-처리)

**보너스**

- [x] Docker Compose 기초 / 멀티 컨테이너 / 운영 명령 / 환경변수 → [13번 하단](#보너스-docker-compose-검증-결과)
- [x] GitHub SSH 키 설정 및 동작 확인 → [14번 하단](#보너스-ssh-키-인증-설정)

---

## <a id="4-저장소-구조와-구성-기준"></a>4) 저장소 구조와 구성 기준

### 구성 기준 — 무엇을 기준으로 폴더를 나눴는가

기준은 하나다. **"수명과 생산자가 다른 것은 섞지 않는다."**
파일마다 *누가 만드는가* 와 *언제 바뀌는가* 가 다르고, 이 둘이 다르면 함께 두었을 때
한쪽을 지우거나 되돌릴 수 없게 된다.

| 디렉토리 | 무엇이 들어가는가 | 누가 만드는가 | 언제 바뀌는가 | 재생성 가능? |
|---|---|---|---|---|
| `scripts/` | 실행 절차 (검증 방법 자체) | 사람 | 절차를 바꿀 때만 | ❌ 원본 |
| `logs/` | 실행 결과 (증거) | 스크립트 | 실행할 때마다 | ✅ 재실행하면 재생성 |
| `docker/` | 이미지 재료 (빌드 입력) | 사람 | 이미지를 바꿀 때만 | ❌ 원본 |
| `docs/img/` | GUI 캡처 (자동화 불가한 증거) | 사람 (수동) | 화면이 바뀔 때만 | ❌ 원본 |
| `README.md` · `DETAILS.md` | 설명 (판단과 근거) | 사람 | 결론이 바뀔 때 | ❌ 원본 |

여기서 나오는 실질적인 규칙이 셋 있다.

1. **`scripts/` 와 `logs/` 를 짝지어 1:1 로 맞췄다.** `scripts/06-....sh` → `logs/06-....log`.
   번호가 곧 수행 순서이고, 로그 파일명만 봐도 어떤 스크립트가 만든 것인지 알 수 있다.
   평가자가 "이 출력은 어떻게 나온 건가" 를 물었을 때 파일명 하나로 답이 끝난다.
2. **`logs/` 는 언제든 버려도 되는 것으로 취급한다.** 손으로 친 명령을 캡처만 남기면 재현이 안 되지만,
   스크립트는 그대로 다시 돌릴 수 있다. 그래서 증거를 "캡처" 가 아니라 "**재실행 가능한 스크립트 + 그 출력**"
   으로 만들었다. 각 스크립트는 실행할 때마다 샌드박스를 새로 만들어서 몇 번을 돌려도 같은 결과가 나온다.
3. **빌드 입력(`docker/`)과 빌드 결과(이미지)를 분리했다.** 이미지는 저장소에 넣지 않는다.
   `docker/` 안의 재료만 있으면 언제든 같은 이미지를 다시 만들 수 있기 때문이다
   ([16-1](#16-1-이미지와-컨테이너의-차이--빌드--실행--변경) 의 "빌드" 축과 같은 이야기다).

`docker/` 내부도 같은 기준으로 한 번 더 나눴다. `Dockerfile`(빌드 절차) / `nginx/`(설정) /
`site/`(콘텐츠) 를 분리한 이유는, **콘텐츠만 바뀔 때 설정을 건드리지 않아도 되게** 하기 위해서다.
바인드 마운트 실습에서 `site/` 만 통째로 컨테이너에 연결할 수 있는 것도 이 분리 덕분이다
([13번 A](#a-바인드-마운트--호스트-변경이-즉시-반영된다)).

### 트리

```
codyssey-mission1/
├── README.md                          ← 요약본 (평가자가 처음 읽는 문서)
├── DETAILS.md                         ← 상세 기록 (이 문서)
├── .gitignore                         ← 민감정보 차단 (Public 저장소이므로 최초 커밋)
├── scripts/                           ← 재현용 실행 스크립트 (원본)
│   ├── _common.sh                     ← 공용 헬퍼 (로그 포맷, OS 차이 흡수, Docker 점검, 대기)
│   ├── setup-workstation.sh           ← 비고정석 머신 초기 세팅 (입실)
│   ├── exit.sh                        ← 퇴실 정리 (토큰·기록·컨테이너 일괄 제거)
│   ├── 01-terminal-basics.sh          ✅ 터미널 기본 조작
│   ├── 02-permissions.sh              ✅ 권한 실습
│   ├── 03-git-config.sh               ✅ Git 설정 확인
│   ├── 04-docker-check.sh             ✅ 설치·점검, hello-world, 운영 명령
│   ├── 05-docker-containers.sh        ✅ 컨테이너 생명주기, exec/attach
│   ├── 06-docker-build-run.sh         ✅ 커스텀 이미지 빌드, 포트 매핑
│   ├── 07-docker-mount-volume.sh      ✅ 바인드 마운트, 볼륨 영속성
│   ├── 08-docker-compose.sh           ✅ (보너스) Compose 멀티 컨테이너
│   ├── 09-claude-setup.sh             ➕ 선택 — 평가 항목 아님 (개발 보조 도구)
│   ├── 10-port-conflict.sh            ✅ 포트 충돌 재현 및 진단 순서  ← 실패 경로
│   └── 11-docker-cleanup.sh           ✅ 이미지/컨테이너 목록 확인 및 정리
├── logs/                              ← 실행 결과 원본 (명령 + 출력, 재생성 가능)
│   ├── 01-terminal-basics.log         (220줄)
│   ├── 02-permissions.log             (215줄)
│   ├── 03-git-config.log              (55줄)
│   ├── 04-docker-check.log            (228줄)
│   ├── 05-docker-containers.log       (194줄)
│   ├── 06-docker-build-run.log        (230줄)
│   ├── 07-docker-mount-volume.log     (182줄)
│   ├── 08-docker-compose.log          (264줄)
│   ├── 10-port-conflict.log           (203줄)
│   └── 11-docker-cleanup.log          (229줄)
├── docker/                            ← 커스텀 이미지 재료 (빌드 입력)
│   ├── Dockerfile                     ← 커스텀 포인트 5개 (라벨/환경변수/설정/콘텐츠/헬스체크)
│   ├── docker-compose.yml             ← 보너스: 멀티 컨테이너
│   ├── nginx/default.conf.template    ← 환경변수로 포트를 주입하는 설정 템플릿
│   └── site/index.html                ← 정적 콘텐츠 (바인드 마운트 실습 대상)
└── docs/
    ├── EVALUATION.md                  ← 평가 항목별 답안 (근거 링크 모음)
    └── img/                           ← 스크린샷 (포트 매핑 접속 증거 등)
```

### 실습 산출물은 저장소 밖에 만든다

스크립트가 만드는 실습 파일은 **저장소 안에 만들지 않는다.**

| 산출물 | 위치 | 이유 |
|---|---|---|
| 터미널 실습 파일 | `$HOME/codyssey/practice` | 저장소를 더럽히지 않는다 |
| 권한 실습 파일 | `/tmp/codyssey/permission-practice` | 홈은 `700` 이라 다른 사용자가 진입 못 해 실험이 안 된다 ([TS#2](#ts2)) |
| 컨테이너 · 볼륨 | Docker 관리 영역, 이름은 전부 `m1-` 접두어 | 같은 머신의 다른 작업물과 섞이지 않게 |

**`m1-` 접두어가 규칙인 이유:** 정리(`docker rm`)와 조회(`docker ps --filter`)를
`name=^m1-` 하나로 통일하기 위해서다. 접두어가 없으면 "내가 만든 것" 을 사람이 기억해야 하고,
공용 머신에서는 반드시 남의 컨테이너를 지우는 사고로 이어진다.
[10번](#10-이미지컨테이너-목록-확인-및-정리) 과 `exit.sh` 가 같은 접두어 기준으로 동작한다.

---

## <a id="5-터미널-기본-조작"></a>5) 터미널 기본 조작

**실행:** `bash scripts/01-terminal-basics.sh 2>&1 | tee logs/01-terminal-basics.log`
**전체 로그:** [`logs/01-terminal-basics.log`](logs/01-terminal-basics.log)

수행 항목: `pwd` / `ls -la` / `cd` / `mkdir -p` / `touch` / `cat` / `head` / `wc` / `cp` / `cp -r` / `mv` / `rm` / `rm -r` / `find`

| 요구 항목 | 사용한 명령 |
|---|---|
| 현재 위치 확인 | `pwd` |
| 목록 확인 (숨김 포함) | `ls`, `ls -a`, `ls -la` |
| 이동 | `cd <절대경로>`, `cd <상대경로>`, `cd ..` |
| 생성 | `mkdir -p`, `touch`(빈 파일) |
| 내용 확인 | `cat`, `head`, `wc -l` |
| 복사 | `cp`, `cp -r` |
| 이동 / 이름변경 | `mv` |
| 삭제 | `rm`, `rm -r` |
| 탐색 | `find` |

### <a id="절대경로-vs-상대경로"></a>절대경로 vs 상대경로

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

→ 그럼 실제로 **언제 무엇을 고르는가**는 [16-3](#16-3-절대경로--상대경로는-언제-무엇을-고르는가)에 정리했다.

### <a id="숨김-파일"></a>숨김 파일

```bash
$ ls
backup  src

$ ls -a
.  ..  .hidden_config  backup  src
```

이름이 `.` 으로 시작하면 기본 목록에서 빠진다. `-a` 를 붙여야 보인다.
`.git`, `.env`, `.gitignore` 같은 설정 파일이 전부 여기 해당한다.

---

## <a id="6-권한-실습-변경-전--변경-후"></a>6) 권한 실습 (변경 전 / 변경 후)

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

→ 숫자 표기가 결정되는 규칙 전체는 [16-4](#16-4-권한-숫자-표기는-어떤-규칙으로-결정되는가)에 정리했다.

### <a id="실험-a--파일-권한-644--755"></a>실험 A — 파일 권한: 644 → 755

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

### <a id="실험-b--디렉토리-권한-755--644--000"></a>실험 B — 디렉토리 권한: 755 → 644 → 000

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

## 7) Docker 파트 — 검증 항목과 재현 절차

**결과:** 스크립트 7개 전부 실행 완료. 아래 표의 로그가 `logs/` 에 있다. (실패 0건)

| 검증 항목 | 사용한 명령 | 결과 위치 |
|---|---|---|
| 설치·데몬 점검 | `docker --version`, `docker info` | [`logs/04`](logs/04-docker-check.log) · [9번](#설치-및-데몬-확인) |
| 이미지 목록·다운로드 | `docker images`, `docker pull ubuntu:22.04` | [`logs/04`](logs/04-docker-check.log) |
| `hello-world` 실행 | `docker run --name m1-hello hello-world` | [9번](#hello-world-실행--이미지가-없으면-자동으로-받아온다) |
| 컨테이너 목록·로그·리소스 | `docker ps -a`, `docker logs`, `docker stats --no-stream` | [`logs/04`](logs/04-docker-check.log) |
| 중지·재시작·삭제 | `docker stop` / `start` / `rm -f` | [`logs/04`](logs/04-docker-check.log) |
| ubuntu 컨테이너 내부 명령 | `docker exec m1-keeper ls /`, `echo`, `cat /etc/os-release` | [`logs/05`](logs/05-docker-containers.log) |
| 생명주기 · 격리 (`ps -ef` / PID 1) | `docker run -d ... sleep infinity`, `docker exec ... ps -ef` | [9번](#ubuntu-컨테이너-실행--컨테이너는-주-프로세스를-감싼-것이다) |
| attach vs exec 차이 | `docker exec` 후 `docker ps` 로 유지 확인 | [9번](#attach-와-exec-의-차이-종료--유지) |
| **목록 확인 및 정리** | `docker rm` / `rm -f` / `rmi` / `volume rm` / `system df` | [10번](#10-이미지컨테이너-목록-확인-및-정리) · [`logs/11`](logs/11-docker-cleanup.log) |
| 커스텀 이미지 빌드 | `docker build -t codyssey-web:1.0 .` | [8번](#8-커스텀-이미지-설계) · [`logs/06`](logs/06-docker-build-run.log) |
| 포트 매핑 (2회 + 환경변수) | `docker run -d -p 8080:8080` / `-p 8081:8080` / `-e NGINX_PORT=9000 -p 8083:9000` | [11번](#11-포트-매핑-및-접속-증거) |
| 헬스체크 | `docker inspect --format '{{.State.Health.Status}}'` | [11번](#헬스체크-통과-및-매핑-상태) |
| **포트 충돌 진단** | `docker ps --filter publish=`, `ss -ltnp` / `lsof -iTCP`, `docker port` | [12번](#12-포트-충돌-진단--실패-경로-재현) · [`logs/10`](logs/10-port-conflict.log) |
| 바인드 마운트 반영 | `docker run -v <호스트경로>:/usr/share/nginx/html` + 호스트 파일 수정 | [13번 A](#a-바인드-마운트--호스트-변경이-즉시-반영된다) |
| 볼륨 영속성 | `docker volume create m1-data` + 컨테이너 삭제 전/후 비교 | [13번 B](#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다) |
| (보너스) Compose | `docker compose up -d --build` / `ps` / `logs` / `down` | [13번 하단](#보너스-docker-compose-검증-결과) |

### 재현 절차

이 저장소를 클론한 뒤 아래 순서로 실행하면 같은 로그가 `logs/` 에 다시 생성된다.

```bash
bash scripts/setup-workstation.sh                                       # 초기 세팅 + Docker 점검

bash scripts/04-docker-check.sh        2>&1 | tee logs/04-docker-check.log
bash scripts/05-docker-containers.sh   2>&1 | tee logs/05-docker-containers.log
bash scripts/06-docker-build-run.sh    2>&1 | tee logs/06-docker-build-run.log
bash scripts/07-docker-mount-volume.sh 2>&1 | tee logs/07-docker-mount-volume.log
bash scripts/08-docker-compose.sh      2>&1 | tee logs/08-docker-compose.log   # 보너스
bash scripts/10-port-conflict.sh       2>&1 | tee logs/10-port-conflict.log    # 실패 경로
bash scripts/11-docker-cleanup.sh      2>&1 | tee logs/11-docker-cleanup.log   # 정리
```

포트가 이미 쓰이고 있으면 앞에 붙여서 바꿀 수 있다 — 자세한 설계는 [15번](#15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법).

```bash
PORT_A=9080 PORT_B=9081 PORT_C=9083 bash scripts/06-docker-build-run.sh
```

| 스크립트 | 검증하는 요구사항 |
|---|---|
| `04-docker-check.sh` | 설치·데몬 점검, `images`/`ps -a`/`logs`/`stats`, `hello-world`, 이미지와 컨테이너의 분리 |
| `05-docker-containers.sh` | `ubuntu` 컨테이너 실행·내부 명령, 생명주기, attach vs exec 차이 |
| `06-docker-build-run.sh` | 커스텀 이미지 빌드, 포트 매핑 2회, 헬스체크, 환경변수로 포트 변경 |
| `07-docker-mount-volume.sh` | 바인드 마운트 변경 전/후, 볼륨 영속성(컨테이너 삭제 전/후) |
| `08-docker-compose.sh` | (보너스) Compose 기동/상태/로그/종료, 컨테이너 간 통신 |
| `10-port-conflict.sh` | 포트 충돌 재현, 진단 3단계, 조치 2가지, 예방 3가지 |
| `11-docker-cleanup.sh` | 목록 확인, 컨테이너/이미지/볼륨 정리, 이미지와 컨테이너의 수명 차이 |

**스크립트로 자동화할 수 없어 손으로 남긴 증거가 3건 있다.**
대화형 입력과 GUI 캡처가 필요한 것들이며, 각 스크립트가 해당 지점에서 안내 문구를 출력한다.

| 증거 | 왜 자동화할 수 없는가 | 상태 |
|---|---|---|
| 대화형 진입 및 exec/attach 관찰 | 대화형 입력이 필요 | ✅ → [9번 하단](#대화형-진입-캡처) |
| 브라우저 접속 화면 | 주소창이 보이는 GUI 캡처가 요구사항 | ✅ → [11번 하단](#브라우저-접속-캡처) |
| VS Code ↔ GitHub 연동 | GUI 상태 캡처 | ✅ → [14번](#vs-code--github-연동-캡처) |

---

## <a id="8-커스텀-이미지-설계"></a>8) 커스텀 이미지 설계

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

---

## <a id="9-docker-설치점검-및-컨테이너-실행-실습"></a>9) Docker 설치·점검 및 컨테이너 실행 실습

**실행:** `bash scripts/04-docker-check.sh 2>&1 | tee logs/04-docker-check.log`
**전체 로그:** [`logs/04-docker-check.log`](logs/04-docker-check.log) (228줄) ·
[`logs/05-docker-containers.log`](logs/05-docker-containers.log) (194줄)

### <a id="설치-및-데몬-확인"></a>설치 및 데몬 확인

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

`_common.sh` 의 `require_docker()` 가 모든 Docker 스크립트 첫머리에서 이 둘을 나눠 확인하고,
데몬이 없으면 원인을 지목한 뒤 중단한다.

```bash
[중단] docker CLI 는 있지만 데몬에 연결할 수 없습니다.
       CLI 는 데몬에 명령을 전달하는 역할이라, 데몬이 없으면 동작하지 않습니다.
```

### <a id="hello-world-실행--이미지가-없으면-자동으로-받아온다"></a>hello-world 실행 — 이미지가 없으면 자동으로 받아온다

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

### <a id="운영-명령--logs--stats"></a>운영 명령 — logs / stats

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

### <a id="ubuntu-컨테이너-실행--컨테이너는-주-프로세스를-감싼-것이다"></a>ubuntu 컨테이너 실행 — 컨테이너는 '주 프로세스'를 감싼 것이다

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

### <a id="attach-와-exec-의-차이-종료--유지"></a>attach 와 exec 의 차이 (종료 / 유지)

| | `docker exec <컨테이너> <명령>` | `docker attach <컨테이너>` |
|---|---|---|
| 동작 | **새 프로세스를 추가로** 띄운다 | 이미 돌고 있는 **주 프로세스의 표준입출력에 연결**한다 |
| 붙는 대상 | 내가 지정한 새 명령 (PID 1 이 아니다) | **PID 1 자체** |
| 그 세션을 끝내면 | 컨테이너는 계속 실행된다 | 주 프로세스를 끝내면(`exit` / `Ctrl+D`) **컨테이너도 끝난다** |
| 살려둔 채 나오기 | `exit` 로 그냥 나오면 됨 | `Ctrl+P`, `Ctrl+Q` (TTY 로 띄운 컨테이너에서만) |
| 용도 | 운영 중인 서비스 들여다보기 (안전) | 주 프로세스의 출력을 직접 다뤄야 할 때 |

한 줄 요약: **`exec` 는 "옆문으로 들어가기", `attach` 는 "운전석에 앉기".**

```bash
$ docker exec m1-keeper ls / >/dev/null      # exec 로 실행한 명령이 끝난 뒤
$ docker ps --filter "name=m1-keeper" --format "table {{.Names}}\t{{.Status}}"
NAMES       STATUS
m1-keeper   Up Less than a second            ← 컨테이너는 그대로 살아 있다
```

#### `Ctrl+C` 는 컨테이너를 죽이지 않는다 — 확인한 결과

attach 상태에서 `Ctrl+C` 를 누르면 컨테이너가 종료된다고 알고 있었는데, **실제로 해보니 아니었다.**
`docker attach` 는 `--sig-proxy`(기본 켜짐)로 SIGINT 를 컨테이너 PID 1 에 전달하지만,
**PID 1 은 핸들러를 등록하지 않은 시그널을 커널이 아예 전달하지 않는다.**

```bash
$ docker run -d --name m1-sigtest ubuntu:22.04 sleep infinity
$ docker kill --signal=INT m1-sigtest        # attach 에서 Ctrl+C 와 같은 신호
$ docker ps -a --filter "name=m1-sigtest" --format "{{.Names}}: {{.Status}}"
m1-sigtest: Up 3 seconds                     ← 죽지 않았다

$ docker run -dit --name m1-sigtest2 ubuntu:22.04 bash
$ docker kill --signal=INT m1-sigtest2
m1-sigtest2: Up 3 seconds                    ← TTY 가 있어도 마찬가지

# SIGTERM 도 같다 (docker stop 이 처음 보내는 신호)
$ docker kill --signal=TERM m1-att2
m1-att2: Up 3 seconds                        ← 무시된다
```

**이것은 위 [종료 코드 137](#중지--재시작--삭제--종료-코드-137-의-의미) 과 같은 원리다.**
`docker stop` 이 `sleep` 컨테이너에서 10초를 기다렸다가 `Exited (137)` 로 끝나는 이유가 바로 이것 —
SIGTERM 이 무시되어 SIGKILL(무시 불가)까지 가야 죽는다.

그래서 **attach 로 컨테이너를 끝내는 정확한 방법은 `Ctrl+C` 가 아니라 주 프로세스를 끝내는 것**이다.
`-it` 로 띄운 `bash` 에 attach 해서 `exit` 또는 `Ctrl+D` 를 입력하면 bash(=PID 1)가 종료되고
컨테이너도 함께 끝난다. "attach 는 운전석에 앉는 것" 의 진짜 의미가 이것이다 —
**시그널을 보내는 것이 아니라, 그 프로세스의 입력을 직접 쥐는 것.**

> `sleep infinity` 처럼 표준입력을 읽지 않는 주 프로세스에 attach 하면
> 화면에 아무것도 안 나오고 입력도 먹지 않는다. 이때 빠져나오려면 `Ctrl+P`, `Ctrl+Q` 를 쓴다
> (그 컨테이너를 `-t` 없이 띄웠다면 이마저 동작하지 않으므로 다른 터미널에서 처리해야 한다).
> **attach 는 붙일 대상을 골라서 써야 하는 명령**이다.

### <a id="대화형-진입-캡처"></a>대화형 진입 캡처

아래 3단계는 대화형 입력이 필요해 스크립트로 자동화할 수 없어 **직접 실행하고 캡처했다.**
(`05` 스크립트 8번 섹션이 같은 절차를 출력한다)

```bash
# [1] 대화형 진입 — exit 로 나오면 주 프로세스(bash)가 끝나므로 컨테이너도 종료된다
$ docker run -it --name m1-interactive ubuntu:22.04 bash
  root@<id>:/# ls
  root@<id>:/# echo "hello from container"
  root@<id>:/# exit
$ docker ps -a --filter "name=m1-interactive"     # → Exited 확인

# [2] exec 로 진입 후 나오기 — 컨테이너는 유지된다
$ docker run -dit --name m1-keeper ubuntu:22.04 bash
$ docker exec -it m1-keeper bash
  root@<id>:/# echo "exec 로 들어온 세션"
  root@<id>:/# exit
$ docker ps --filter "name=m1-keeper"             # → 여전히 Up

# [3] attach — 주 프로세스에 직접 붙는다
$ docker attach m1-keeper
  root@<id>:/#                                    # PID 1 인 bash 의 프롬프트다
  root@<id>:/# exit                               # 주 프로세스를 끝낸다
$ docker ps -a --filter "name=m1-keeper"          # → Exited 로 바뀐다
                                                  #   (Ctrl+C 로는 죽지 않는다 — 위 참조)

# [4] 정리
$ docker rm -f m1-keeper m1-interactive
```

**[2] 와 [3] 의 차이가 이 실습의 요점이다.** 둘 다 `exit` 를 입력했는데
[2]는 컨테이너가 살아 있고 [3]은 종료된다. `exec` 의 `exit` 는 **추가로 띄운 bash** 를 끝내고,
`attach` 의 `exit` 는 **PID 1 인 bash** 를 끝내기 때문이다.

#### 결과 ① 대화형 진입 — `exit` 하면 컨테이너도 끝난다

![대화형 진입](docs/img/interactive-run.png)

`docker run -it` 로 들어가 `ls` 와 `echo` 를 실행하고 `exit` 로 나온 뒤,
`docker ps -a` 가 `Exited (0)` 을 보여준다. 주 프로세스인 bash 가 끝나서 컨테이너도 끝난 것이다.

#### 결과 ② exec vs attach — 같은 `exit` 인데 결과가 갈린다

![exec vs attach](docs/img/exec-vs-attach.png)

**이 한 장이 exec 와 attach 의 차이 전부다.**

| | 입력 | 직후 `docker ps` | 해석 |
|---|---|---|---|
| `docker exec -it m1-keeper bash` → `exit` | 같은 `exit` | `m1-keeper  Up 17 seconds` | **추가로 띄운 bash** 만 끝났다 |
| `docker attach m1-keeper` → `exit` | 같은 `exit` | 목록이 **비었다** (`docker ps -a` 로는 `Exited (0)`) | **PID 1 인 bash** 가 끝나 컨테이너도 끝났다 |

`docker ps` 가 헤더만 남고 `docker ps -a` 에서야 `Exited (0)` 이 나오는 것까지 한 화면에 담겨 있다 —
[앞서 확인한](#이미지와-컨테이너는-분리되어-있다) "종료 ≠ 삭제" 가 여기서도 그대로 보인다.

> 캡처에는 프롬프트를 `PS1='$ '` 로 바꿔 홈 경로와 계정명이 찍히지 않게 했다.
> Public 저장소이므로 로그 마스킹([20번](#20-보안--개인정보-처리))과 같은 기준을 스크린샷에도 적용했다.

```markdown
![대화형 진입](docs/img/interactive-run.png)
![exec vs attach](docs/img/exec-vs-attach.png)
```

---

## <a id="10-이미지컨테이너-목록-확인-및-정리"></a>10) 이미지/컨테이너 목록 확인 및 정리

**실행:** `bash scripts/11-docker-cleanup.sh 2>&1 | tee logs/11-docker-cleanup.log`
**전체 로그:** [`logs/11-docker-cleanup.log`](logs/11-docker-cleanup.log) (229줄) · 환경 C

정리 명령은 `04`~`08` 각 스크립트 끝에도 있지만 흩어져 있어서 "무엇이 지워지고 무엇이 남는가" 를
한 화면에서 볼 수 없다. 이 스크립트는 **정리만 따로 모아** 목록의 변화로 보여준다.

### 목록 확인 — `ps` 와 `ps -a` 는 다른 질문에 답한다

```bash
$ docker ps --filter "name=^m1-clean" --format "table {{.Names}}\t{{.Status}}"
NAMES              STATUS
m1-clean-running   Up 1 second (health: starting)

$ docker ps -a --filter "name=^m1-clean" --format "table {{.Names}}\t{{.Status}}"
NAMES              STATUS
m1-clean-exited    Exited (0) Less than a second ago      ← ps 에는 없었다
m1-clean-running   Up 1 second (health: starting)
```

**종료는 삭제가 아니다.** `ps` 는 "지금 돌고 있는 것", `ps -a` 는 "만들어진 적 있는 것" 을 보여준다.

### 컨테이너 정리 — 실행 중인 것은 `rm` 이 거부한다

```bash
$ docker rm m1-clean-exited
m1-clean-exited                       ← 종료된 것은 바로 지워진다

$ docker rm m1-clean-running
Error response from daemon: cannot remove container "/m1-clean-running":
container is running: stop the container before removing or force remove
(exit code: 1)

$ docker stop m1-clean-running && docker rm m1-clean-running
m1-clean-running
m1-clean-running

$ docker ps -a --filter "name=^m1-clean" --format "table {{.Names}}\t{{.Status}}"
NAMES     STATUS                      ← 헤더만 남았다 = 모두 정리됨
```

돌고 있는 컨테이너를 그냥 지울 수 없게 막아둔 것은 **실수로 서비스를 내리는 것을 방지**하는 장치다.
정말 지우려면 의도를 명시해야 한다 — `stop` 후 `rm`, 또는 `rm -f`.

### 컨테이너를 다 지워도 이미지는 남는다

```bash
$ docker images codyssey-web
REPOSITORY     TAG   IMAGE ID       CREATED         SIZE
codyssey-web   1.0   e87eec5b7f2b   2 minutes ago   48.2MB

$ docker run -d --name m1-clean-again codyssey-web:1.0
30f342c721a4...                       ← 지운 뒤에도 같은 이미지로 다시 띄웠다
```

이미지는 컨테이너보다 오래 산다. 이것이 [16-1](#16-1-이미지와-컨테이너의-차이--빌드--실행--변경)의 근거다.

### 이미지 정리 (1) — 사용 중인 이미지는 삭제가 거부된다

```bash
$ docker rmi codyssey-web:1.0
Error response from daemon: conflict: unable to remove repository reference
"codyssey-web:1.0" (must force) - container 30f342c721a4 is using its referenced image e87eec5b7f2b
(exit code: 1)
```

**정리 순서가 강제된다:** 컨테이너 → 이미지. 반대로는 안 된다.
컨테이너가 이미지의 읽기 전용 레이어를 참조하고 있기 때문이다.

### 이미지 정리 (2) — 태그 삭제와 이미지 삭제는 다르다

```bash
$ docker tag codyssey-web:1.0 codyssey-web:cleanup-demo
$ docker images codyssey-web --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}"
REPOSITORY     TAG            IMAGE ID       SIZE
codyssey-web   1.0            e87eec5b7f2b   48.2MB
codyssey-web   cleanup-demo   e87eec5b7f2b   48.2MB     ← IMAGE ID 가 같다

$ docker rmi codyssey-web:cleanup-demo
Untagged: codyssey-web:cleanup-demo               ← Deleted 가 없다

$ docker images codyssey-web --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}"
REPOSITORY     TAG       IMAGE ID
codyssey-web   1.0       e87eec5b7f2b            ← 본체는 남았다
```

`IMAGE ID` 가 같다는 것은 **디스크에 실체가 하나뿐이고 이름표만 둘**이라는 뜻이다.
그래서 `rmi` 가 "이미지 삭제" 가 아니라 "태그 제거(`Untagged`)" 로 끝났다.
`Deleted` 줄이 나와야 실제로 레이어가 지워진 것이다.

### <a id="볼륨-정리--컨테이너와-따로-관리된다"></a>볼륨 정리 — 컨테이너와 따로 관리된다

```bash
$ docker volume create m1-clean-vol
m1-clean-vol
$ docker volume ls --filter "name=m1-" --format "table {{.Driver}}\t{{.Name}}"
DRIVER    VOLUME NAME
local     m1-clean-vol

$ docker volume rm m1-clean-vol
m1-clean-vol
$ docker volume ls --filter "name=m1-clean-vol" --format "table {{.Driver}}\t{{.Name}}"
DRIVER    VOLUME NAME                            ← 헤더만 = 삭제됨
```

볼륨은 컨테이너를 지워도 남기 때문에([13번 B](#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다))
**따로 지워야 한다.** "컨테이너를 다 지웠는데 디스크가 안 줄어든다" 의 원인이 대개 이것이다.

### 정리의 근거 — `docker system df`

```bash
$ docker system df
TYPE            TOTAL     ACTIVE    SIZE      RECLAIMABLE
Images          28        8         146.9GB   107.5GB (73%)
Containers      9         5         247.8GB   24.15GB (9%)
Local Volumes   1         1         208MB     0B (0%)
Build Cache     345       0         38.78GB   38.78GB
```

무엇을 지울지 정하려면 무엇이 자리를 차지하는지부터 봐야 한다.
`RECLAIMABLE` 이 "지우면 회수되는 용량" 이다. 이 명령은 읽기 전용이라 안전하게 먼저 돌려볼 수 있다.

### <a id="일부러-실행하지-않은-명령--prune-계열"></a>일부러 실행하지 않은 명령 — `prune` 계열

```bash
docker image prune -f          # 태그 없는(dangling) 이미지 전부
docker container prune -f      # 중지된 컨테이너 전부
docker volume prune -f         # 어디에도 연결되지 않은 볼륨 전부
docker system prune -a         # 위 전부 + 사용되지 않는 이미지까지
```

이 명령들은 **"이 저장소가 만든 것" 을 넘어 머신 전체를 건드린다.** 위 `system df` 가 보여주듯
이 머신에는 이미지 28개·컨테이너 9개가 있고 대부분 이 실습과 무관하다. 교육장 PC 는 공용이므로
실행하지 않고 안내만 했다. 이 저장소가 실제로 쓰는 정리 형태는 **대상을 이름으로 좁힌 것**이다.

```bash
docker rm -f $(docker ps -aq --filter "name=^m1-")
docker volume rm $(docker volume ls -q --filter "name=^m1-")
docker rmi codyssey-web:1.0
```

퇴실 시 일괄 정리는 [`scripts/exit.sh`](scripts/exit.sh) 가 같은 원칙으로 수행한다 → [19번](#퇴실-정리--exitsh)

---

## <a id="11-포트-매핑-및-접속-증거"></a>11) 포트 매핑 및 접속 증거

**실행:** `bash scripts/06-docker-build-run.sh 2>&1 | tee logs/06-docker-build-run.log`
**전체 로그:** [`logs/06-docker-build-run.log`](logs/06-docker-build-run.log) (230줄)

### <a id="커스텀-이미지-빌드-성공"></a>커스텀 이미지 빌드 성공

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

> 같은 빌드를 환경 C(Linux, Docker 27.1.1)에서도 재현했다. `FROM` 이 동일한 다이제스트
> (`sha256:65645c7b...`)를 가리키고 최종 크기도 48.2MB 로 같다 →
> [`logs/10-port-conflict.log`](logs/10-port-conflict.log) 0번 섹션.
> 태그를 고정한 것이 실제로 값을 한 지점이다.

### 포트 매핑 2회 — 같은 이미지, 다른 호스트 포트

컨테이너 내부 포트는 **둘 다 8080** 이지만 호스트 포트가 다르므로 충돌하지 않는다.
왜 포트 매핑이 필요한지는 [16-2](#16-2-컨테이너-내부-포트로-왜-직접-접속할-수-없는가)에 정리했다.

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

### <a id="헬스체크-통과-및-매핑-상태"></a>헬스체크 통과 및 매핑 상태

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

여기서 `-p 8083:9000` 의 양변이 **둘 다 바뀌었다**는 점이 중요하다.
왼쪽(호스트 8083)은 실행 시점에, 오른쪽(컨테이너 9000)은 환경변수로 정해졌다 —
어느 쪽도 이미지에 고정되어 있지 않다.

### <a id="브라우저-접속-캡처"></a>브라우저 접속 캡처

두 창을 나란히 띄워 한 장에 담았다. **왼쪽 `localhost:8080`, 오른쪽 `localhost:8081`** 이며
주소창의 포트가 다르고 **응답 내용은 완전히 같다.**

![포트 8080 / 8081 접속](docs/img/port-8080-8081.png)

이 한 장이 증명하는 것:

| 보이는 것 | 무엇을 뜻하는가 |
|---|---|
| 주소창의 `:8080` / `:8081` | `-p` 로 지정한 **호스트 포트**로 실제 접속됐다 |
| 두 페이지의 내용이 동일 | **같은 이미지**에서 만들어진 컨테이너다 |
| 그런데 컨테이너는 별개 | 내부 포트는 둘 다 8080 인데 충돌하지 않았다 ([16-2](#16-2-컨테이너-내부-포트로-왜-직접-접속할-수-없는가)) |
| 페이지의 "확인 포인트" 문구 | 콘텐츠 자체가 확인 방법을 안내하도록 만들어 뒀다 |

두 컨테이너가 실제로 서로 다른 인스턴스라는 것은 화면으로는 구분되지 않으므로
응답 헤더 `X-Served-By` 로 [위에서](#포트-매핑-2회--같은-이미지-다른-호스트-포트) 따로 확인했다.

**재현:** 컨테이너를 띄운 뒤 브라우저로 두 주소를 연다.

```bash
docker run -d -p 8080:8080 --name m1-web-8080 codyssey-web:1.0
docker run -d -p 8081:8080 --name m1-web-8081 codyssey-web:1.0
# → http://localhost:8080/  ,  http://localhost:8081/
```

> **캡처에서 마스킹한 것:** 브라우저 프로필 아이콘에 계정 이름이 표시되어 회색 블록으로 가렸다
> (주소창·본문은 원본 그대로다). Public 저장소이므로 로그 마스킹([20번](#20-보안--개인정보-처리))과
> 같은 기준을 스크린샷에도 적용했다.

> **8083(환경변수)은 브라우저 캡처를 만들지 않았다.** `APP_ENV` 는 **페이지 본문이 아니라
> HTTP 응답 헤더**(`X-App-Env`)에 실리기 때문이다. 정적 HTML 은 환경변수를 읽지 못하므로
> 브라우저 화면만으로는 확인할 수 없고, 개발자도구 Network 탭을 열어야 한다.
> 이 항목은 [위의 `curl -D -` 출력](#환경변수로-컨테이너-내부-포트-변경-설정과-코드의-분리)으로
> 이미 검증되어 있고, 평가지가 요구하는 "포트 매핑 접속" 은 위 8080·8081 캡처로 충족된다.

---

## <a id="12-포트-충돌-진단--실패-경로-재현"></a>12) 포트 충돌 진단 — 실패 경로 재현

**실행:** `bash scripts/10-port-conflict.sh 2>&1 | tee logs/10-port-conflict.log`
**전체 로그:** [`logs/10-port-conflict.log`](logs/10-port-conflict.log) (203줄) · 환경 C

"호스트 포트가 이미 사용 중" 은 실습에서 가장 자주 만나는 실패다.
우연히 만나서 포트를 바꿔 넘어가는 대신, **의도적으로 재현해서 진단 순서를 로그로 남겼다.**
나머지 스크립트가 성공 경로를 증명한다면, 이 스크립트는 실패 경로를 증명한다.
→ 진단 순서의 근거와 설명은 [17-1](#17-1-호스트-포트가-이미-사용-중일-때-어떤-순서로-진단하는가)

### 실패 재현 — 같은 호스트 포트로 두 번째 컨테이너

```bash
$ docker run -d -p 8080:8080 --name m1-web-hold codyssey-web:1.0     # 먼저 8080 을 점유
$ curl -s http://localhost:8080/healthz
ok

$ docker run -d -p 8080:8080 --name m1-web-conflict codyssey-web:1.0
docker: Error response from daemon: driver failed programming external connectivity
on endpoint m1-web-conflict (227cc16e0f2a...):
Bind for 0.0.0.0:8080 failed: port is already allocated.
(exit code: 125)
```

**주목할 부분이 둘 있다.**

1. 에러 문구가 `Bind for 0.0.0.0:8080 failed` 다. **호스트 쪽 8080** 이 문제이지
   컨테이너 내부 포트는 아무 문제가 없다. 이름은 같아도 다른 층위의 포트다.
2. 실패했는데도 컨테이너 **객체는 남는다.** 다음 시도에서 이름 충돌이 나므로 지워야 한다.

```bash
$ docker ps -a --filter "name=m1-web-conflict" --format "table {{.Names}}\t{{.Status}}"
NAMES             STATUS
m1-web-conflict   Created            ← 실행은 못 했지만 만들어지긴 했다
```

### 진단 1단계 — 도커가 쓰고 있는가

```bash
$ docker ps -a --filter publish=8080 --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
NAMES         STATUS                           PORTS
m1-web-hold   Up 1 second (health: starting)   80/tcp, 0.0.0.0:8080->8080/tcp, :::8080->8080/tcp
```

`--filter publish=<포트>` 는 "그 포트를 호스트로 공개한 컨테이너" 를 직접 찾아준다.
여기서 이름이 나오면 원인은 도커 안에 있고, **이름으로 내가 띄운 것인지 판단**할 수 있다.
가장 흔한 원인이므로 가장 먼저 본다.

### 진단 2단계 — 도커 밖의 호스트 프로세스인가

```bash
$ ss -ltnp 'sport = :8080'                     # Linux
State  Recv-Q Send-Q Local Address:Port Peer Address:Port Process
LISTEN 0      4096         0.0.0.0:8080      0.0.0.0:*
LISTEN 0      4096            [::]:8080         [::]:*
```

**출력을 잘못 읽기 쉬운 지점이 있다.** `Process` 칸이 비어 있다.
이것은 "아무도 안 쓴다" 가 아니라 "**내 권한으로는 못 본다**" 는 뜻이다.
소켓 소유 프로세스 이름은 소유자(또는 root)만 볼 수 있는데, `docker-proxy` 는 root 소유다.
이름까지 보려면 `sudo ss -ltnp` 가 필요하다.

**그래서 1단계(`docker ps --filter publish`)를 먼저 두었다.** 권한 없이도 답이 나오고,
대부분의 경우 거기서 끝나기 때문이다. macOS 에서는 `lsof -nP -iTCP:8080 -sTCP:LISTEN` 을 쓰며,
스크립트의 `port_listener_cmd()` 가 OS 를 판별해 알맞은 명령을 고른다.

### 진단 3단계 — 바인드 주소까지 본다

```bash
$ docker port m1-web-hold
8080/tcp -> 0.0.0.0:8080
8080/tcp -> [::]:8080
```

같은 포트 번호라도 **어느 주소에 바인드했는지**에 따라 충돌 여부가 갈린다.
`0.0.0.0:8080` 과 `127.0.0.1:8080` 은 다른 바인드다.

### 조치 A — 호스트 포트만 바꾼다

```bash
$ docker rm -f m1-web-conflict
$ docker run -d -p 8090:8080 --name m1-web-alt codyssey-web:1.0
$ curl -s http://localhost:8090/healthz
ok

$ docker ps --filter "name=^m1-web" --format "table {{.Names}}\t{{.Ports}}"
NAMES         PORTS
m1-web-alt    80/tcp, 0.0.0.0:8090->8080/tcp, :::8090->8080/tcp
m1-web-hold   80/tcp, 0.0.0.0:8080->8080/tcp, :::8080->8080/tcp
```

**컨테이너 내부 포트가 둘 다 8080 인데 공존한다.** 충돌한 것은 호스트 포트뿐이었고,
`-p` 는 매핑이므로 **왼쪽만 바꾸면 된다.** 이미지도 설정도 건드릴 필요가 없다.

### 조치 B — 원래 포트를 비우고 다시 쓴다

```bash
$ docker rm -f m1-web-hold
$ ss -ltnp 'sport = :8080'
State Recv-Q Send-Q Local Address:Port Peer Address:Port Process
                                              ← 비었다 = 포트가 풀렸다
$ docker run -d -p 8080:8080 --name m1-web-retry codyssey-web:1.0
$ curl -s http://localhost:8080/healthz
ok
```

선점한 쪽이 **내가 만든 것이고 더 이상 필요 없을 때만** 이 조치를 쓴다.
남의 프로세스를 죽이는 것은 조치가 아니라 사고다.

### 예방 3가지

| 방법 | 명령 | 무엇을 해결하는가 |
|---|---|---|
| 공개 범위를 좁힌다 | `-p 127.0.0.1:8091:8080` | 같은 네트워크의 다른 기기에서 접근 불가. 공용 네트워크에서 안전 |
| 도커가 포트를 고르게 한다 | `-P` | 충돌 자체가 발생하지 않음. 대신 주소가 매번 바뀜 |
| 스크립트가 포트를 변수로 받는다 | `PORT_A=9080 bash scripts/06-...` | 기본 포트가 막혀도 스크립트를 고칠 필요 없음 |

```bash
$ docker run -d -p 127.0.0.1:8091:8080 --name m1-web-localonly codyssey-web:1.0
$ docker port m1-web-localonly
8080/tcp -> 127.0.0.1:8091            ← 0.0.0.0 이 아니다 = 외부에서 접근 불가

$ docker run -d -P --name m1-web-randport codyssey-web:1.0
$ docker port m1-web-randport
80/tcp   -> 0.0.0.0:32768
8080/tcp -> 0.0.0.0:32769             ← 도커가 빈 포트를 골랐다
```

`-P` 는 편하지만 **주소가 매번 바뀌므로** 브라우저로 확인할 때는 `docker port` 로 먼저 조회해야 한다.
문서에 주소를 적어둘 수 없다는 뜻이라, 재현성이 중요한 이 미션에서는 기본 선택지가 아니다.
그래서 이 저장소는 세 번째 방법(환경변수)을 택했다 → [15번](#15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법)

---

## <a id="13-바인드-마운트-반영--볼륨-영속성"></a>13) 바인드 마운트 반영 + 볼륨 영속성

**실행:** `bash scripts/07-docker-mount-volume.sh 2>&1 | tee logs/07-docker-mount-volume.log`
**전체 로그:** [`logs/07-docker-mount-volume.log`](logs/07-docker-mount-volume.log) (182줄)

### <a id="a-바인드-마운트--호스트-변경이-즉시-반영된다"></a>A. 바인드 마운트 — 호스트 변경이 즉시 반영된다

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

### <a id="b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다"></a>B. 볼륨 영속성 — 컨테이너를 지워도 데이터가 남는다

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

→ 실무에서 이를 어떻게 예방하는지는 [17-2](#17-2-컨테이너-삭제-후-데이터가-사라지는-것을-어떻게-막는가)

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

**운영 명령 4종** (`up` / `ps` / `logs` / `down`) 도 같은 로그에 남아 있다.
`down` 후 `ps` 가 비는 것까지 확인해 "상태 확인 루틴" 을 한 번에 볼 수 있게 했다.

**Compose 를 쓰는 이유:** 같은 구성을 `docker run` 으로 만들면 명령이 길어지고, "지난번에 어떤
옵션으로 띄웠는지" 를 사람이 기억해야 한다. Compose 는 그 실행 설정을 **파일로 고정해 버전관리
대상**으로 만든다. 즉 실행 방법 자체가 문서가 되고, 팀원 누구나 `docker compose up -d` 한 줄로
같은 환경을 얻는다. ([`docker-compose.yml`](docker/docker-compose.yml) 상단 주석에 대응하는
`docker run` 명령을 적어 비교해 뒀다)

---

## <a id="14-git-설정-및-github-연동"></a>14) Git 설정 및 GitHub 연동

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
origin	git@github.com:jwyssey/codyssey-mission1.git (fetch)      ← 환경 B (SSH)
origin	git@github.com:jwyssey/codyssey-mission1.git (push)
```

> 위 로그는 **환경 B(macOS)** 에서 남긴 것이다. 환경 C(Linux 호스트)에서는 SSH 를 쓸 수 없어
> origin 이 HTTPS 로 되어 있다 → [환경별 인증 방식](#환경별-인증-방식-정리)

### <a id="연동이-실제로-동작한다는-증거"></a>연동이 실제로 동작한다는 증거

이 저장소의 커밋 이력 자체가 push 성공 기록이다.

```bash
$ git log --oneline -3
f946d26 feat: Docker 파트 실행 완료 (04~08) 및 결과 문서화
d31964d feat: 퇴실 정리 스크립트(exit.sh) 추가 — 토큰·기록·컨테이너 일괄 제거
1446dcb feat: Claude Code 세팅 스크립트(09) 추가 — 선택 항목, 퇴실 정리 포함

$ git status -sb
## main...origin/main            ← 원격과 동일한 상태 (push 완료)
```

### <a id="vs-code--github-연동-캡처"></a>VS Code ↔ GitHub 연동 캡처

VS Code 통합 터미널에서 원격 연동 상태를 한 화면에 확인한 것이다.

![VS Code ↔ GitHub 연동](docs/img/github-sync.png)

| 명령 | 출력 | 무엇을 증명하는가 |
|---|---|---|
| `git log --oneline -3` | `1bf3724 (HEAD -> main, origin/main)` | 로컬 `main` 과 원격 `origin/main` 이 **같은 커밋**을 가리킨다 |
| `git status -sb` | `## main...origin/main` | 추적 브랜치가 설정되어 있고 앞서거나 뒤처진 것이 없다 |
| `git push` | `Everything up-to-date` | 보낼 것이 없다 = **직전 push 가 성공했다** |
| `git ls-remote origin refs/heads/main` | `1bf3724946... refs/heads/main` | **GitHub 서버에 직접 조회**한 값이 로컬과 일치한다 |

마지막 줄이 핵심이다. `git ls-remote` 는 로컬 캐시가 아니라 **원격에 매번 새로 물어보는** 명령이므로,
이 출력이 나왔다는 것 자체가 GitHub 인증과 연결이 성립했다는 뜻이다.

### 왜 "계정 아이콘 로그인" 대신 이 증거를 썼는가

처음에는 VS Code 계정(Accounts) 메뉴에 GitHub 계정이 등록된 화면을 남기려 했으나,
**계정 메뉴에 GitHub 항목 자체가 나타나지 않았다.**

```
[warning] [GitHubBranchProtectionProvider] Failed to update repository branch protection:
          No GitHub authentication session available.
                  ← ~/.vscode-server/data/logs/.../vscode.github/GitHub.log
```

원인은 **VS Code 가 GitHub 계정을 요구하는 확장이 있을 때만 로그인 항목을 노출**하기 때문이다.
이 환경에는 Copilot 이나 GitHub Pull Requests 같은 확장이 설치되어 있지 않아 요청 주체가 없었다.
그럼에도 `git push` 는 성공하는데, VS Code 의 **Git 확장이 `GIT_ASKPASS` 로 자격증명을 그때그때
건네주기** 때문이다(통합 터미널에서 `echo $GIT_ASKPASS` 로 확인 가능).

```bash
$ echo $GIT_ASKPASS
~/.vscode-server/cli/servers/<버전>/server/extensions/git/dist/askpass.sh
```

계정을 등록시키려면 **설정 동기화(Settings Sync)를 켜야** 하는데, 그러면 이 머신의 VS Code 설정이
개인 GitHub 계정으로 올라가고 세션이 머신에 남는다. 교육장 PC 는 비고정석이므로
[퇴실 정리 원칙](#퇴실-정리--exitsh)과 정면으로 충돌한다.

**그래서 "계정이 등록되어 있다" 대신 "연동이 실제로 동작한다" 를 증거로 삼았다.**
로그인 없이는 `push` 도 `ls-remote` 도 성립하지 않으므로, 증명력은 오히려 이쪽이 강하다.
공용 머신에 자격증명을 덜 남긴다는 점에서 이 저장소의 보안 방침과도 일관된다.

> 인증 방식이 환경마다 다르다는 점도 이 과정에서 드러났다 → [환경별 인증 방식](#환경별-인증-방식-정리)

### <a id="git-과-github-의-역할-차이"></a>Git 과 GitHub 의 역할 차이

**Git** 은 내 컴퓨터에서 도는 **로컬 버전관리 시스템**이다. 네트워크 없이도 `commit`, `branch`, `log`, `diff` 가
전부 동작한다. **GitHub** 는 그 저장소를 올려두고 여러 사람이 접근하게 해주는 **원격 협업 플랫폼**이며,
Pull Request, Issue, Actions 처럼 Git 자체에는 없는 협업 기능을 얹은 서비스다.
즉 Git 없이도 GitHub 는 의미가 없고, GitHub 없이도 Git 은 완전히 동작한다.

| | Git | GitHub |
|---|---|---|
| 무엇 | 분산 버전관리 **도구** | Git 저장소 **호스팅 서비스** |
| 어디서 도는가 | 내 컴퓨터 | 원격 서버 |
| 네트워크 | 없어도 전부 동작 | 필수 |
| 대체 가능성 | Mercurial 등 | GitLab, Bitbucket 등 |
| 이 미션에서 | `commit`, `branch`, `log` | `push`, 저장소 공개, 제출 |

### <a id="보너스-ssh-키-인증-설정"></a>(보너스) SSH 키 인증 설정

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

### <a id="환경별-인증-방식-정리"></a>환경별 인증 방식 — 같은 저장소, 다른 자격증명

작업 환경이 셋으로 갈리면서([2번](#2-실행-환경)) **같은 저장소에 세 가지 방식으로 접근**하게 됐다.
의도한 것은 아니지만, 결과적으로 인증 방식의 차이를 실제로 비교해 볼 수 있었다.

| 환경 | 프로토콜 | 자격증명 | 머신에 남는 것 |
|---|---|---|---|
| A — Dev Container | SSH | 전용 개인키 + `includeIf` 로 계정 분리 | 개인키 파일 (`exit.sh` 가 파기) |
| B — macOS + OrbStack | SSH | 위와 동일 | 개인키 파일 |
| C — Linux 호스트 | **HTTPS** | VS Code Git 확장의 `GIT_ASKPASS` | **없음** (세션은 로컬 VS Code 쪽) |

**환경 C 에서 SSH 를 쓰지 못한 이유는 권한이었다.**

```bash
$ ls -ld ~/.ssh
drwxr-xr-x 2 root root  ~/.ssh                ← root 소유

$ ssh -T git@github.com
Failed to add the host to the list of known hosts (~/.ssh/known_hosts).
git@github.com: Permission denied (publickey).
```

`~/.ssh` 가 root 소유라 일반 사용자가 **키를 만들 수도, `known_hosts` 를 기록할 수도** 없다.
고치려면 `sudo chown` 으로 **시스템 전역 인증 경로의 소유권을 바꿔야** 하는데,
공용 머신에서 다음 사용자에게까지 영향이 가므로 하지 않았다.
대신 origin 을 HTTPS 로 두고 VS Code 가 자격증명을 제공하게 했다.

```bash
$ git remote set-url origin https://github.com/jwyssey/codyssey-mission1.git
```

**세 방식의 트레이드오프**

| | SSH 키 | HTTPS + PAT | HTTPS + 편집기 제공 |
|---|---|---|---|
| 만료 | 없음 (그래서 회수가 중요) | 있음 (스코프·기간 지정) | 편집기 세션에 종속 |
| 머신에 남는 것 | 개인키 파일 | 토큰 (캐시 또는 디스크) | 없음 |
| 설정 비용 | 키 생성 + GitHub 등록 | 토큰 발급 | 없음 |
| 공용 머신 적합성 | 낮음 (파일이 남는다) | 중간 (캐시 만료에 의존) | **높음** |

이번처럼 **비고정석 공용 머신**에서는 세 번째가 가장 안전하다 — 파기할 것이 애초에 없다.
반대로 CI 나 서버처럼 사람이 없는 환경에서는 편집기가 없으므로 첫째·둘째만 선택지가 된다.
[퇴실 정리](#퇴실-정리--exitsh)가 SSH 개인키와 토큰 캐시를 모두 대상으로 삼는 이유가 이것이다.

> **주의 — `includeIf` 는 경로 기반이다.** 저장소를 다른 경로로 클론하면 이 설정이 적용되지 않고
> 커밋 작성자가 비게 된다. 위 `gitdir:` 경로를 실제 클론 위치로 맞추거나,
> 저장소 안에서 `git config user.name` / `user.email` 을 직접 지정해야 한다.
> `scripts/setup-workstation.sh` 가 이 확인을 대신한다.

---

## <a id="15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법"></a>15) 설계 원칙 — 포트/볼륨을 재현 가능하게 만든 방법

> 평가 항목 2: "포트/볼륨 설정을 어떤 방식으로 재현 가능하게 정리했는지 설명할 수 있는가?"

원칙은 하나다. **환경에 따라 달라지는 값은 이미지에 굽지 않고, 실행 시점에 주입한다.**
그리고 그 주입 방법을 **파일에 적어 버전관리 대상으로 만든다.**

### 값이 결정되는 3개의 층

| 층 | 무엇이 정해지는가 | 바꾸려면 | 이 저장소의 예 |
|---|---|---|---|
| **이미지** (빌드 시점) | 바뀌지 않는 것 | 재빌드 필요 | 베이스 이미지, 정적 콘텐츠 원본, `HEALTHCHECK` |
| **컨테이너** (실행 시점) | 환경마다 다른 것 | 옵션만 바꾸면 됨 | `-p` 호스트 포트, `-e NGINX_PORT`, `-v` 마운트 |
| **스크립트/Compose** (호출 시점) | 사람이 고르는 것 | 변수만 바꾸면 됨 | `PORT_A`, `HOST_PORT` 환경변수 |

**포트를 이 3개 층 어디에도 하드코딩하지 않았다.** `Dockerfile` 은 `ENV NGINX_PORT=8080` 으로
기본값만 두고, 실제 값은 nginx 설정 템플릿이 컨테이너 기동 시 `envsubst` 로 치환한다
([8번](#8-커스텀-이미지-설계)). 그래서 같은 이미지로 8080/8081/9000 을 전부 띄울 수 있었다.

### <a id="포트--스크립트가-전부-환경변수로-받는다"></a>포트 — 스크립트가 전부 환경변수로 받는다

```bash
PORT_A=9080 PORT_B=9081 PORT_C=9083 bash scripts/06-docker-build-run.sh
PORT_M=9084                         bash scripts/07-docker-mount-volume.sh
HOST_PORT=9082                      bash scripts/08-docker-compose.sh
PORT_X=9090 PORT_ALT=9091           bash scripts/10-port-conflict.sh
```

각 스크립트는 `PORT_A="${PORT_A:-8080}"` 형태로 **기본값을 두되 덮어쓸 수 있게** 선언한다.
평가자의 머신에서 8080 이 이미 쓰이고 있어도 **스크립트를 고칠 필요가 없다** —
이것이 "재현 가능하다" 의 실질적인 의미다. 포트가 막혔을 때의 진단 절차는 [12번](#12-포트-충돌-진단--실패-경로-재현)에 있다.

### 볼륨 — 이름을 고정하고, 접두어로 소유를 표시한다

| 방식 | 어디에 쓰는가 | 재현 방법 |
|---|---|---|
| **바인드 마운트** | 개발 중 소스 반영 | 호스트 경로를 **스크립트가 계산**한다 (`REPO_ROOT`) — 하드코딩 없음 |
| **명명 볼륨** | 영속 데이터 | 이름을 `m1-data` 로 고정 — 어느 머신에서도 같은 이름 |
| **Compose 볼륨** | 서비스 구성 | `docker-compose.yml` 에 선언 — 파일이 곧 문서 |

바인드 마운트의 호스트 경로는 재현성의 최대 적이다. 남의 머신에서는 존재하지 않기 때문이다.
그래서 **스크립트가 자기 위치에서 저장소 루트를 계산**한다.

```bash
# scripts/_common.sh
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKER_DIR="$REPO_ROOT/docker"
```

저장소를 어디에 클론해도 동작하고, 로그에 남는 절대경로는 `mask_home()` 이 `~` 또는 `<repo>` 로 줄인다
([20번](#20-보안--개인정보-처리)).

### 실행 방법 자체를 파일로 고정한다

재현성의 마지막 조각은 **"어떻게 띄웠는지" 를 사람이 기억하지 않는 것**이다.

| 층 | 파일 | 고정하는 것 |
|---|---|---|
| 이미지 | `docker/Dockerfile` | 베이스 이미지 태그(`1.27-alpine`), 빌드 절차 |
| 실행 설정 | `docker/docker-compose.yml` | 포트·환경변수·볼륨·네트워크 |
| 실행 절차 | `scripts/NN-*.sh` | 명령 순서와 검증 방법 |
| 실행 결과 | `logs/NN-*.log` | 그때 실제로 무엇이 출력됐는지 |

`docker-compose.yml` 상단 주석에는 **대응하는 `docker run` 명령**을 적어 두었다.
Compose 가 무엇을 대신해 주는지 한눈에 비교할 수 있게 하기 위한 것이다.

---

## <a id="16-핵심-기술-원리"></a>16) 핵심 기술 원리

> 평가 항목 3에 대한 답안. 각 항목은 위 실행 로그를 근거로 한다.

### <a id="16-1-이미지와-컨테이너의-차이--빌드--실행--변경"></a>16-1. 이미지와 컨테이너의 차이 — "빌드 / 실행 / 변경" 관점

| 관점 | 이미지 | 컨테이너 |
|---|---|---|
| **빌드** | `docker build` 로 **만들어진다.** Dockerfile 이 입력, 읽기 전용 레이어들이 결과 | 빌드되지 않는다. 이미지에서 **생성**될 뿐 (`docker run`) |
| **실행** | 실행되지 않는다. 디스크에 놓인 설계도 | 실행 주체. 이미지 레이어 위에 **쓰기 가능 레이어**를 얹고 프로세스를 띄운다 |
| **변경** | 불변(immutable). 바꾸려면 **재빌드**해서 새 이미지를 만든다 | 내부 변경은 자기 쓰기 레이어에만 쌓이고, **이미지에 반영되지 않는다** |

세 축을 관통하는 한 문장: **이미지는 "무엇을 실행할지" 이고, 컨테이너는 "실행 중인 그것" 이다.**
클래스와 인스턴스의 관계와 같다 — 하나의 이미지에서 여러 컨테이너가 나온다.

**근거 1 — 컨테이너를 다 지워도 이미지는 남는다** ([`logs/11`](logs/11-docker-cleanup.log))

```bash
$ docker rm m1-clean-running && docker images codyssey-web
codyssey-web   1.0   e87eec5b7f2b   48.2MB     ← 컨테이너를 지워도 그대로
$ docker run -d --name m1-clean-again codyssey-web:1.0   ← 같은 이미지로 다시 만들 수 있다
```

**근거 2 — 하나의 이미지, 여러 인스턴스** ([`logs/06`](logs/06-docker-build-run.log))

```bash
$ curl -s -D - -o /dev/null http://localhost:8080/ | grep X-Served-By
X-Served-By: ca80bfed6f54
$ curl -s -D - -o /dev/null http://localhost:8081/ | grep X-Served-By
X-Served-By: 45fcd98b3916      ← 같은 이미지인데 다른 컨테이너다
```

**근거 3 — 컨테이너 내부 변경은 이미지로 돌아가지 않는다** ([`logs/07`](logs/07-docker-mount-volume.log))

```bash
$ docker exec m1-novol-1 bash -c "echo '컨테이너 내부에만 저장' > /tmp/temp.txt"
$ docker rm -f m1-novol-1
$ docker run -d --name m1-novol-2 ubuntu:22.04 sleep infinity   # 같은 이미지
$ docker exec m1-novol-2 cat /tmp/temp.txt
cat: /tmp/temp.txt: No such file or directory      ← 변경은 이미지에 남지 않았다
```

**근거 4 — 참조 관계가 정리 순서를 강제한다** ([`logs/11`](logs/11-docker-cleanup.log))

```bash
$ docker rmi codyssey-web:1.0
Error ... container 30f342c721a4 is using its referenced image e87eec5b7f2b
```

컨테이너가 이미지 레이어를 참조하므로 **컨테이너 → 이미지** 순서로만 지울 수 있다.
이 방향성 자체가 "이미지가 먼저 있고 컨테이너가 그것에 의존한다" 는 구조의 증거다.

**그래서 실무에서 갈리는 것:** "컨테이너에 들어가서 고쳤는데 재배포하니 사라졌다" 는 이 구조를
모를 때 나오는 증상이다. 지속되어야 할 변경은 **재빌드(이미지)** 또는 **볼륨(데이터)** 중
하나로 가야 하며, 컨테이너 쓰기 레이어에 두면 안 된다.

### <a id="16-2-컨테이너-내부-포트로-왜-직접-접속할-수-없는가"></a>16-2. 컨테이너 내부 포트로 왜 직접 접속할 수 없는가

**왜 안 되는가 — 포트가 열리는 "곳"이 다르기 때문이다.**

컨테이너는 자기 **network namespace** 를 가진다. 그 안에 독립된 네트워크 인터페이스·IP·포트 공간이
따로 있다. 컨테이너가 `8080` 을 열었다는 것은 **컨테이너의 네트워크 스택에서** 8080 을 열었다는 뜻이지,
호스트의 8080 과는 아무 관계가 없다. 호스트에서 `localhost:8080` 을 치면 그것은 **호스트 namespace 의**
8080 이므로 서로 만나지 않는다.

[12번](#12-포트-충돌-진단--실패-경로-재현)의 에러 문구가 이 구분을 그대로 보여준다.

```
Bind for 0.0.0.0:8080 failed: port is already allocated.
       ↑ 호스트 쪽 8080 이 문제다. 컨테이너 내부 8080 은 아무 문제가 없었다.
```

같은 로그에서 컨테이너 내부 포트가 **둘 다 8080 인 컨테이너 두 개가 공존**한다.
내부 포트가 호스트 포트 공간과 별개이기 때문에 가능한 일이다.

```bash
NAMES         PORTS
m1-web-alt    0.0.0.0:8090->8080/tcp      ← 내부 8080
m1-web-hold   0.0.0.0:8080->8080/tcp      ← 내부 8080 (같은데 충돌 없음)
```

> **"리눅스에선 컨테이너 IP 로 직접 되던데요?"** — 맞다. Linux 호스트에서는 브리지 네트워크의
> 컨테이너 IP(예: `192.168.97.3`, [`logs/08`](logs/08-docker-compose.log))로 직접 갈 수 있는 경우가 있다.
> 하지만 그 IP 는 **재시작할 때마다 바뀌고**, macOS/Windows 처럼 리눅스 VM 을 거치는 환경에서는
> 호스트에서 라우팅되지 않는다(환경 B 가 그렇다). 즉 **우연히 되는 경로**이지 기댈 수 있는 방법이 아니다.

**왜 필요한가 — 포트 매핑이 해주는 일 4가지**

| | 무엇을 해결하는가 | 근거 |
|---|---|---|
| 1 | **안정적인 주소.** 컨테이너 IP 는 바뀌지만 호스트 포트는 내가 정한 값으로 고정된다 | [`logs/08`](logs/08-docker-compose.log) 의 IP 는 재기동마다 달라진다 |
| 2 | **같은 내부 포트를 여러 컨테이너가 동시에 쓸 수 있다.** 앱마다 포트를 바꿔 빌드할 필요가 없다 | 8080/8081 두 컨테이너 공존 |
| 3 | **공개 범위를 통제한다.** `-p 127.0.0.1:8091:8080` 이면 외부에서 접근 불가 | [12번 예방 1](#예방-3가지) |
| 4 | **명시적으로 열어야만 열린다.** 매핑하지 않은 포트는 호스트에서 닫혀 있다 (기본 안전) | 마운트 없이 띄운 컨테이너는 `-p` 없으면 접근 불가 |

2번이 특히 중요하다. 포트 매핑이 없다면 **컨테이너마다 다른 내부 포트를 쓰도록 이미지를 따로 빌드**해야
한다. 그러면 "같은 이미지를 여러 번 실행해도 같은 결과" 라는 재현성의 전제가 무너진다.
`-p <호스트>:<컨테이너>` 에서 **왼쪽만 환경에 맞춰 바꾸면 되는** 구조가 이 문제를 해결한다.

### <a id="16-3-절대경로--상대경로는-언제-무엇을-고르는가"></a>16-3. 절대경로 / 상대경로는 언제 무엇을 고르는가

기준은 **"이 경로를 해석하는 시점에 현재 위치를 내가 통제하는가"** 다.
통제할 수 있으면 상대경로, 없으면 절대경로다.

| 상황 | 선택 | 이유 |
|---|---|---|
| 스크립트가 참조하는 파일 | **절대경로** (계산해서) | 실행 위치를 호출자가 정하므로 통제 불가 |
| cron / systemd / CI 러너 | **절대경로** | 시작 디렉토리가 `/` 나 홈일 수 있다 |
| `docker run -v` 의 호스트 경로 | **절대경로 필수** | 데몬이 해석하므로 내 현재 위치와 무관 |
| 설정 파일 안의 경로 | **절대경로** | 그 파일을 누가 어디서 읽을지 모른다 |
| 저장소 안 파일끼리의 참조 | **상대경로** | 저장소가 통째로 옮겨져도 관계가 유지된다 |
| 문서 안의 링크 | **상대경로** | 클론 위치·GitHub 웹 양쪽에서 동작해야 한다 |
| 터미널에서 손으로 치는 명령 | **상대경로** | 현재 위치를 내가 알고 있다 |

**이 저장소의 실제 적용:**

```bash
# 절대경로 — 단, 하드코딩이 아니라 "계산" 한다
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
```

`bash scripts/06-...sh` 로 실행하든 `bash /어딘가/scripts/06-...sh` 로 실행하든
같은 곳을 가리킨다. **"절대경로를 쓰되 값은 런타임에 구한다"** 가 두 방식의 장점을 합치는 형태다.
하드코딩된 절대경로(`/Users/이름/...`)는 남의 머신에서 깨지므로 최악의 선택이다.

반대로 이 문서 안의 링크(`logs/04-docker-check.log`)는 전부 상대경로다.
저장소를 어디에 클론하든, GitHub 웹에서 보든 똑같이 동작해야 하기 때문이다.

> **실제로 겪은 함정:** 경로가 대소문자만 다를 때 Linux 는 별개 디렉토리로, macOS(APFS)는
> 같은 디렉토리로 해석한다. 절대경로를 썼는데도 **다른 대상을 가리킨** 사례를
> [트러블슈팅 #4](#ts4)에 기록했다.

### <a id="16-4-권한-숫자-표기는-어떤-규칙으로-결정되는가"></a>16-4. 권한 숫자 표기는 어떤 규칙으로 결정되는가

**규칙은 "3비트를 묶어 8진수 한 자리로 쓴다" 는 것 하나다.**

권한은 **대상 3그룹 × 동작 3종 = 9비트**다.

```
      user(소유자)   group(그룹)   others(그 외)
        r w x          r w x         r w x
비트값  4 2 1          4 2 1         4 2 1
```

각 그룹의 세 비트를 더하면 0~7 이 나오고, 세 그룹을 나란히 쓰면 세 자리 숫자가 된다.
`r=4, w=2, x=1` 인 이유는 **2진수 자릿값**이기 때문이다 — `rwx` = `111`₂ = `7`.

| 숫자 | 2진수 | 기호 | 의미 |
|---|---|---|---|
| 7 | 111 | `rwx` | 읽기+쓰기+실행 |
| 6 | 110 | `rw-` | 읽기+쓰기 |
| 5 | 101 | `r-x` | 읽기+실행 |
| 4 | 100 | `r--` | 읽기만 |
| 0 | 000 | `---` | 없음 |

```
755 = 7(rwx) 5(r-x) 5(r-x)   소유자는 다 되고, 나머지는 읽기+실행
644 = 6(rw-) 4(r--) 4(r--)   소유자만 수정, 나머지는 읽기만
600 = 6(rw-) 0(---) 0(---)   소유자만 접근 (SSH 개인키가 이것)
```

**왜 하필 755 와 644 가 관행이 되었는가 — `x` 의 의미가 다르기 때문이다.**

| 대상 | `r` | `w` | `x` |
|---|---|---|---|
| **파일** | 내용 읽기 | 내용 수정 | **실행** |
| **디렉토리** | 이름 목록 읽기 | 파일 생성/삭제 | **진입(경로 통과), 내부 항목 stat** |

- **디렉토리 → 755**: `x` 가 없으면 들어갈 수 없다. 남이 통과는 해야 하므로 `x` 를 준다.
- **일반 파일 → 644**: 실행할 것이 아니므로 `x` 를 주지 않는다. 불필요한 실행 권한은 공격면이다.
- **스크립트 → 755**: 실행해야 하므로 `x` 를 준다.

이 차이를 실제 출력으로 확인한 것이 [실험 B](#실험-b--디렉토리-권한-755--644--000) 다.
디렉토리를 `644`(= `rw-r--r--`, `x` 없음)로 만들자 **이름 목록은 읽히는데 상세 정보는 전부 `?`** 로 나왔다.
`r` 은 "디렉토리에 적힌 이름을 읽는" 권한이고, 이름으로 한 발 더 들어가 파일 정보를 얻으려면
`x` 가 필요하기 때문이다.

> **숫자만으로 결정되지 않는다.** 실제 접근 가능 여부는 **누가 접근하는가**(root 는 우회 —
> [TS#2](#ts2))와 **거기까지 가는 경로의 모든 디렉토리 권한**이 함께 작용한다.
> 홈 디렉토리가 `700` 이면 그 안의 파일이 `777` 이어도 남은 접근할 수 없다.

---

## <a id="17-심층-인터뷰-답안"></a>17) 심층 인터뷰 답안

### <a id="17-1-호스트-포트가-이미-사용-중일-때-어떤-순서로-진단하는가"></a>17-1. "호스트 포트가 이미 사용 중" 일 때 어떤 순서로 진단하는가

**전체 실행 로그:** [`logs/10-port-conflict.log`](logs/10-port-conflict.log) · 요약: [12번](#12-포트-충돌-진단--실패-경로-재현)

순서를 정한 원칙은 **"확률이 높고 권한이 덜 드는 것부터"** 다.

| 순서 | 무엇을 확인 | 명령 | 왜 이 순서인가 |
|---|---|---|---|
| 0 | 에러 문구를 정확히 읽는다 | — | `Bind for 0.0.0.0:8080` — **어느 쪽 포트**인지가 문구에 있다 |
| 1 | 도커가 쓰고 있는가 | `docker ps -a --filter publish=8080` | 가장 흔한 원인. `sudo` 불필요. 이름으로 내 것인지 판단 가능 |
| 2 | 도커 밖 프로세스인가 | `ss -ltnp 'sport = :8080'` (Linux)<br>`lsof -nP -iTCP:8080 -sTCP:LISTEN` (macOS) | 1에서 안 나오면 여기. 프로세스 이름을 보려면 `sudo` 필요 |
| 3 | 바인드 주소가 무엇인가 | `docker port <이름>` | `0.0.0.0` 인지 `127.0.0.1` 인지에 따라 충돌 여부가 갈린다 |
| 4 | 조치를 고른다 | 아래 | 남의 것이면 내 포트를 바꾸고, 내 것이면 비운다 |

**0단계를 따로 둔 이유:** 이 에러에서 가장 많이 하는 실수가 **컨테이너 내부 포트를 의심하는 것**이다.
문구가 `Bind for 0.0.0.0:8080` 이면 문제는 **호스트 쪽**이고, 컨테이너 내부 포트나 이미지는
아무 관련이 없다. 여기서 방향을 잘못 잡으면 Dockerfile 을 고치기 시작한다.

**2단계에서 실제로 걸린 함정:** `ss -ltnp` 의 `Process` 칸이 **비어 나왔다.**

```bash
$ ss -ltnp 'sport = :8080'
State  Recv-Q Send-Q Local Address:Port Peer Address:Port Process
LISTEN 0      4096         0.0.0.0:8080      0.0.0.0:*                 ← 이름이 없다
```

"아무도 안 쓴다" 로 읽으면 안 된다. **내 권한으로 못 보는 것**이다 —
`docker-proxy` 는 root 소유라 일반 사용자에게는 이름이 감춰진다. `sudo ss -ltnp` 가 필요하다.
**1단계를 먼저 두어야 하는 실질적 이유가 이것이다.** 권한 없이도 답이 나오고, 대개 거기서 끝난다.

**조치 선택 기준**

| 상황 | 조치 | 명령 |
|---|---|---|
| 선점한 것이 **남의 것**이거나 계속 필요 | 내 호스트 포트를 바꾼다 | `-p 8090:8080` (왼쪽만 변경) |
| 선점한 것이 **내 것**이고 불필요 | 비우고 다시 쓴다 | `docker rm -f <이름>` |
| 어느 쪽인지 모름 | **포트를 바꾼다** | 남의 프로세스를 죽이는 것은 조치가 아니라 사고 |

**실패한 컨테이너 객체를 지우는 것을 잊지 않는다.** 기동에 실패해도 `Created` 상태로 남아서,
다음 시도에서 이름 충돌(`Conflict. The container name ... is already in use`)이 난다.
포트 문제를 고쳤는데 다른 에러가 나서 혼란스러워지는 전형적인 지점이다.

```bash
$ docker ps -a --filter "name=m1-web-conflict" --format "table {{.Names}}\t{{.Status}}"
NAMES             STATUS
m1-web-conflict   Created        ← 지워야 한다
```

**애초에 안 만나려면** — [12번 예방 3가지](#예방-3가지) 참조.
이 저장소는 세 번째(스크립트가 포트를 환경변수로 받기)를 채택했다.
`-P`(도커가 자동 선택)는 충돌은 없애지만 주소가 매번 바뀌어 문서화가 불가능하므로,
재현성이 목표인 이 미션에는 맞지 않는다.

### <a id="17-2-컨테이너-삭제-후-데이터가-사라지는-것을-어떻게-막는가"></a>17-2. 컨테이너 삭제 후 데이터가 사라지는 것을 어떻게 막는가

**겪은 상황 (재현 실험):** [`logs/07`](logs/07-docker-mount-volume.log) 4번 섹션

```bash
$ docker exec m1-novol-1 bash -c "echo '컨테이너 내부에만 저장' > /tmp/temp.txt"
컨테이너 내부에만 저장
$ docker rm -f m1-novol-1
$ docker run -d --name m1-novol-2 ubuntu:22.04 sleep infinity    # 같은 이미지
$ docker exec m1-novol-2 cat /tmp/temp.txt
cat: /tmp/temp.txt: No such file or directory      ← 사라졌다
```

**왜 사라지는가:** 컨테이너의 쓰기 계층(writable layer)은 **컨테이너와 수명을 같이한다.**
`docker rm` 은 그 계층을 통째로 버린다. 이미지 레이어는 읽기 전용이라 애초에 거기 쓰이지도 않았다.
즉 "사라진 것" 이 아니라 **처음부터 임시 공간에 쓴 것**이다 ([16-1](#16-1-이미지와-컨테이너의-차이--빌드--실행--변경)).

**대안 4가지 — 상황에 따라 고른다**

| # | 방법 | 언제 쓰는가 | 명령 |
|---|---|---|---|
| 1 | **명명 볼륨** | 운영 데이터(DB 등). 위치를 Docker 가 관리 | `-v m1-data:/data` |
| 2 | **바인드 마운트** | 개발 중 소스 반영. 호스트에서 직접 편집해야 할 때 | `-v "$PWD/site":/usr/share/nginx/html` |
| 3 | **Compose 에 선언** | 구성이 둘 이상이거나 팀과 공유할 때 | `volumes:` 블록 |
| 4 | **외부 저장소** | 여러 호스트가 공유해야 할 때 | 오브젝트 스토리지 / 관리형 DB |

1번의 검증은 [13번 B](#b-볼륨-영속성--컨테이너를-지워도-데이터가-남는다) 에 있다 —
컨테이너를 `rm -f` 로 완전히 지운 뒤 새 컨테이너에 같은 볼륨을 붙여 내용을 그대로 읽었다.

**1번과 2번의 선택 기준**

| | 명명 볼륨 | 바인드 마운트 |
|---|---|---|
| 위치 | Docker 가 관리 (`/var/lib/docker/volumes/...`) | 내가 지정한 호스트 경로 |
| 이식성 | 높음 — 이름만 같으면 어느 머신에서든 동작 | 낮음 — 그 경로가 있어야 한다 |
| 호스트에서 편집 | 불편 | 쉬움 |
| 적합한 용도 | **운영 데이터 보관** | **개발 중 소스 반영** |

**놓치기 쉬운 3가지**

1. **볼륨은 컨테이너를 지워도 안 지워진다 — 그래서 따로 지워야 한다.**
   "컨테이너를 다 지웠는데 디스크가 안 줄어든다" 의 원인이다.
   `docker volume ls` 로 확인하고 `docker volume rm` 으로 지운다 ([10번](#볼륨-정리--컨테이너와-따로-관리된다)).
2. **`docker rm -v` 나 `docker compose down -v` 는 볼륨까지 지운다.** 반대 방향의 사고다.
   `-v` 를 습관적으로 붙이면 지켜야 할 데이터를 날린다.
3. **볼륨이 있다고 백업이 되는 것은 아니다.** 볼륨은 같은 호스트의 디스크에 있다.
   호스트가 죽으면 같이 죽는다. 정말 중요한 데이터는 별도 백업이 필요하다.

```bash
# 볼륨 백업 (호스트로 tar 로 빼낸다)
docker run --rm -v m1-data:/data -v "$PWD":/backup ubuntu \
  tar czf /backup/m1-data.tar.gz -C /data .
```

**설계 원칙으로 정리하면:** 컨테이너는 **언제든 지워도 되는 것**으로 만들고,
지워지면 안 되는 것은 **처음부터 컨테이너 밖에 둔다.** 이 전제가 서면
"삭제 후 데이터 소실" 이라는 상황 자체가 성립하지 않는다.

### <a id="17-3-가장-어려웠던-지점"></a>17-3. 이 미션에서 가장 어려웠던 지점

**→ [트러블슈팅 #3 — Dev Container 안에서 Docker 실습을 할 수 있는가](#ts3)**

**왜 이것이 가장 어려웠는가:** 나머지 문제들은 명령을 고치면 해결됐지만,
이것은 **"어디서 작업할 것인가" 라는 전제 자체를 다시 정해야 하는 문제**였다.
그리고 판단을 잘못하면 그 위에 쌓은 모든 로그를 버려야 했다.

**가설 → 확인 → 조치 요약**

| 단계 | 내용 |
|---|---|
| **증상** | Dev Container 안에 `docker` 명령도 `/var/run/docker.sock` 도 없다 |
| **가설 1** | CLI 만 설치하면 된다 |
| **확인 1** | ❌ CLI 는 데몬에 명령을 전달할 뿐이다. 붙을 데몬이 없으면 아무것도 못 한다 |
| **가설 2** | 컨테이너 안에 엔진을 설치한다 (DinD) |
| **확인 2** | ❌ `grep CapEff /proc/self/status` → `CAP_SYS_ADMIN` 없음. `iptables` 없음, `/dev/net/tun` 없음 → **구조적으로 불가능** |
| **가설 3** | 호스트 소켓을 연결해 CLI 만 쓴다 (DooD) |
| **확인 3** | ⚠️ 설치는 되지만 `-v` 경로가 **호스트 기준**으로 해석된다 → 바인드 마운트 실습이 의도대로 동작하지 않는다 |
| **조치** | Docker 파트를 **호스트에서** 수행. Docker 가 필요 없는 파트(`01`~`03`)는 Dev Container 에서 마무리하고 로그만 옮김 |

**핵심은 가설 3을 "되는데 안 쓴 것" 이라는 점이다.** DooD 는 동작은 한다.
하지만 이번 미션의 핵심 검증 항목이 **바인드 마운트**인데, DooD 에서는
`-v $(pwd)/site:/usr/share/nginx/html` 의 경로를 데몬이 **호스트 파일시스템에서** 찾는다.
컨테이너 안의 그 경로가 아니라. 결과적으로 빈 디렉토리가 마운트되어
"변경이 반영된다" 를 증명할 수 없다. **"실행이 되는가" 가 아니라 "검증하려는 것을 검증할 수 있는가"**
로 기준을 바꾼 것이 이 판단의 요점이다.

**결과적으로 얻은 것:** 환경을 나눈 덕분에 같은 스크립트를
**Dev Container(A) · macOS+OrbStack(B) · Linux 호스트(C)** 세 곳에서 돌려보게 됐고,
그 과정에서 OS 의존 버그를 두 건 잡았다 — `stat` 옵션 차이(GNU/BSD),
그리고 macOS 대소문자 미구분으로 저장소를 지울 뻔한 건([TS#4](#ts4)).
한 환경에서만 돌렸다면 둘 다 못 잡았을 것이다.

**배운 점 (일반화):** 도구가 안 될 때 "설치 방법" 부터 찾는 것은 순서가 틀렸다.
먼저 **왜 안 되는지 구조를 확인**하고(권한 집합·필요 커널 기능), 그 다음에
**우회로가 내 목적을 훼손하지 않는지**를 본다. 이번엔 우회로가 있었지만
목적(바인드 마운트 검증)과 충돌해서 쓰지 않았다.

---

## <a id="18-트러블슈팅"></a>18) 트러블슈팅

총 5건. 이 중 **#3 이 가장 어려웠던 지점**이며 [17-3](#17-3-가장-어려웠던-지점)에 별도로 정리했다.

| # | 문제 | 원인 유형 |
|---|---|---|
| [#1](#ts1) | SSH 키를 등록했는데 `Permission denied (publickey)` | 증상과 원인의 층위가 다름 |
| [#2](#ts2) | 권한을 `000` 으로 바꿨는데도 파일이 읽혔다 | 실행 주체(root)의 특권 |
| [#3](#ts3) | Dev Container 안에서 Docker 실습이 가능한가 ⭐ | 환경의 구조적 제약 |
| [#4](#ts4) | 퇴실 스크립트가 저장소를 지울 뻔했다 | OS 간 파일시스템 차이 |
| [#5](#ts5) | `docker stats --filter` 는 존재하지 않는다 | 명령별 인터페이스 차이 |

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

### <a id="ts3"></a>#3. Dev Container 안에서 Docker 실습을 할 수 있는가 ⭐

> **이 미션에서 가장 어려웠던 지점.** 판단 근거와 일반화는 [17-3](#17-3-가장-어려웠던-지점)에 정리했다.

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
이후 포트 충돌·정리 파트는 **같은 데브컨테이너의 호스트 머신(환경 C)** 에서 수행해,
같은 스크립트가 macOS 와 Linux 양쪽에서 동작하는 것까지 확인했다.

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

## <a id="19-재현-방법"></a>19) 재현 방법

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
bash scripts/05-docker-containers.sh
bash scripts/06-docker-build-run.sh
bash scripts/07-docker-mount-volume.sh
bash scripts/08-docker-compose.sh     # 보너스
bash scripts/10-port-conflict.sh      # 실패 경로 (포트 충돌 진단)
bash scripts/11-docker-cleanup.sh     # 목록 확인 및 정리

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

### <a id="퇴실-정리--exitsh"></a>퇴실 정리 — `exit.sh`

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
  ([10번](#일부러-실행하지-않은-명령--prune-계열)에서 `prune` 을 쓰지 않은 것과 같은 원칙이다)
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
  포트 조회도 마찬가지로 `10-port-conflict.sh` 의 `port_listener_cmd()` 가
  Linux 는 `ss`, macOS 는 `lsof` 를 고른다.
- **절대경로를 하드코딩하지 않았다.** 저장소 위치는 스크립트 자신의 경로에서 계산하므로
  어디에 클론해도 동작한다 → [15번](#15-설계-원칙--포트볼륨을-재현-가능하게-만든-방법)
- `02-permissions.sh` 는 실행 주체에 따라 검증 방식이 갈린다. 일반 사용자로 실행하면 본인 계정으로
  검증하고, root 로 실행하면 `useradd`/`runuser` 로 실습용 사용자를 만든다 (root 는 권한 검사를
  우회하므로 — [트러블슈팅 #2](#ts2)). macOS 에서는 보통 일반 사용자이므로 전자에 해당한다.
- 실습은 `$HOME/codyssey/practice` 와 `/tmp/codyssey/permission-practice` 안에서만 이뤄지며,
  실행할 때마다 해당 디렉토리를 새로 만든다. 저장소 파일이나 시스템 파일은 건드리지 않는다.
- Docker 스크립트가 만드는 컨테이너·볼륨은 모두 `m1-` 접두어를 쓴다. 기존에 돌고 있는 다른
  컨테이너를 건드리지 않기 위한 것이며, 정리도 이 접두어 기준으로만 한다.
- **포트가 막혀 있으면 환경변수로 바꿔 실행한다.** 스크립트를 수정할 필요가 없다 →
  [15번](#포트--스크립트가-전부-환경변수로-받는다) · 진단 절차는 [12번](#12-포트-충돌-진단--실패-경로-재현)

---

## <a id="20-보안--개인정보-처리"></a>20) 보안 · 개인정보 처리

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
- **저장소를 홈 밖에 클론한 경우도 처리한다.** 환경 C 에서 저장소가 `$HOME` 밖의 마운트에 있었고,
  그 마운트 이름에 실명이 들어가 있어 `$HOME` 치환만으로는 가려지지 않았다.
  `mask_home()` 이 저장소 루트가 홈 밖이면 그 경로를 `<repo>` 로 먼저 치환하도록 했다.
  홈 안이면 `~` 치환으로 이미 가려지므로 기존 로그와 표기를 맞춘다.
- **`claude auth status` 출력도 마스킹한다.** 이 명령은 로그인 이메일·조직 ID·조직명을 JSON 으로
  그대로 뱉는다. 확인하려는 것은 "로그인됐는가 / 어떤 방식인가" 이지 계정 자체가 아니므로,
  `09-claude-setup.sh` 의 `mask_auth()` 가 해당 필드와 이메일 형태 문자열을 치환한 뒤 출력한다.
  홈 디렉토리 절대경로도 `~` 로 줄여서 출력한다.
- SSH **개인키는 저장소에 포함하지 않는다.** `.gitignore` 에 `id_ed25519*` 를 넣어 차단했고,
  문서에는 공개키 지문과 인증 성공 출력만 남겼다.
- **머신에 남는 자격증명은 퇴실 스크립트로 회수한다.** 저장소에 올리지 않는 것만으로는 부족하다.
  PAT 은 메모리 캐시에, Claude Code 토큰은 로그인 키체인에, SSH 개인키는 파일로 **그 머신에** 남고
  다음 사용자에게 그대로 넘어간다. `scripts/exit.sh` 가 이 세 가지를 한 번에 파기하고,
  정리 후 남은 것을 같은 기준으로 다시 출력해 눈으로 확인시킨다. → [19번](#퇴실-정리--exitsh)
- **스크린샷에도 로그와 같은 마스킹 기준을 적용했다.** 캡처는 자동 마스킹이 걸리지 않으므로
  촬영 단계에서 처리해야 한다.
  - **터미널 캡처** — 기본 프롬프트에는 `사용자@호스트:/절대/경로$` 가 줄마다 박힌다.
    이 저장소의 클론 경로에는 실명이 들어가 있어 `PS1='$ '` 로 프롬프트를 비운 뒤 촬영했다.
    `mask_home()` 이 로그에서 하는 일([위 항목](#20-보안--개인정보-처리))을 화면에서 손으로 한 것이다.
  - **브라우저 캡처** — 프로필 아이콘에 계정 이름이 표시되어 회색 블록으로 가렸다.
    주소창과 응답 화면은 증거 자체이므로 원본 그대로 뒀다. 북마크바는 숨기고 탭은 하나만 남겼다.
  - **VS Code 캡처** — 통합 터미널의 명령·출력만 잘라 담았다. 탐색기 패널의 저장소 절대경로나
    다른 저장소 탭이 함께 찍히지 않도록 영역을 좁힌 것이다.
