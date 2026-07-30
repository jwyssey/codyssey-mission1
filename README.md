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

**환경 B — Docker 파트** (macOS)

| 항목 | 값 | 확인 방법 |
|---|---|---|
| OS | ⏳ 실행 후 기록 | `sw_vers` |
| 쉘 | ⏳ | `echo $SHELL` |
| Docker | ⏳ | `docker --version` |
| Docker Compose | ⏳ | `docker compose version` |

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
- [ ] Docker 설치 및 점검 (`docker --version`, `docker info`)
- [ ] Docker 기본 운영 (`images` / `ps -a` / `logs` / `stats`)
- [ ] `hello-world` 실행
- [ ] `ubuntu` 컨테이너 진입 + attach / exec 차이 관찰
- [ ] Dockerfile 기반 커스텀 이미지 빌드
- [ ] 포트 매핑 접속 증거 (2회, 주소창 포함)
- [ ] 바인드 마운트 반영 검증 (호스트 변경 전/후)
- [ ] 볼륨 영속성 검증 (컨테이너 삭제 전/후)
- [x] Git 사용자 정보 · 기본 브랜치 설정 (`git config --list`)
- [x] GitHub 저장소 연동
- [x] 트러블슈팅 2건 이상 기록
- [x] **(보너스)** GitHub SSH 키 설정 및 동작 확인
- [ ] **(보너스)** Docker Compose 기초 / 멀티 컨테이너 / 환경변수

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
│   ├── 04-docker-check.sh             ⏳ 호스트에서 실행 대기
│   ├── 05-docker-containers.sh        ⏳
│   ├── 06-docker-build-run.sh         ⏳
│   ├── 07-docker-mount-volume.sh      ⏳
│   ├── 08-docker-compose.sh           ⏳ (보너스)
│   └── 09-claude-setup.sh             ➕ 선택 — 평가 항목 아님
├── logs/                              ← 실행 결과 원본 (명령 + 출력)
│   ├── 01-terminal-basics.log
│   ├── 02-permissions.log
│   └── 03-git-config.log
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

## 7) Docker 파트 — 실행 대기 중

Docker 를 쓰는 항목(7~11, 보너스)은 **재료와 검증 스크립트를 모두 준비해 두고 실행만 남긴 상태**다.
이 저장소를 클론한 뒤 아래 순서로 실행하면 각 로그가 `logs/` 에 생성된다.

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

**손으로 해야 하는 부분**은 두 가지다. 스크립트로 자동화할 수 없어 각 스크립트가 안내 문구를 출력한다.

1. **대화형 진입 및 attach 관찰** — `docker run -it ubuntu bash`, `docker attach` 후 `Ctrl+C`.
   대화형 입력이 필요하므로 직접 실행하고 화면을 캡처한다. (`05` 스크립트 8번 섹션이 안내)
2. **브라우저 접속 캡처** — 주소창(포트 포함)과 응답 화면이 함께 보이도록 캡처해
   `docs/img/` 에 저장하고 아래 10번 항목에서 참조한다. (`06` 스크립트 10번 섹션이 안내)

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

## 9) Docker 설치 및 점검 결과

⏳ 실행 후 `logs/04-docker-check.log` 발췌를 여기에 기록.

## 10) 포트 매핑 및 접속 증거

⏳ 실행 후 `logs/06-docker-build-run.log` 발췌 + `docs/img/` 브라우저 캡처를 여기에 첨부.

## 11) 바인드 마운트 반영 + 볼륨 영속성

⏳ 실행 후 `logs/07-docker-mount-volume.log` 의 변경 전/후 비교를 여기에 기록.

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
