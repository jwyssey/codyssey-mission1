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

| 항목 | 값 | 확인 방법 |
|---|---|---|
| OS | Ubuntu 22.04.3 LTS | `cat /etc/os-release` |
| 커널 | Linux 6.2.0-26-generic (x86_64) | `uname -srm` |
| 쉘 | bash 5.1.16 | `bash --version` |
| 터미널 | VS Code 통합 터미널 (Dev Container 내부) | — |
| Git | 2.34.1 | `git --version` |
| Docker | ⏳ *미측정 — 아래 주의사항 참조* | `docker --version` |

> **⚠️ 환경 관련 주의 (재현성)**
> 1~2단계(터미널·권한·Git)는 **VS Code Dev Container 내부**에서 수행했다.
> 이 컨테이너에는 Docker 엔진이 없고 `/var/run/docker.sock` 도 연결돼 있지 않아, Docker 파트는
> **호스트 환경에서 수행**한다. 컨테이너 안에 Docker 를 또 넣는 방식(DinD/DooD)을 택하지 않은 이유는
> [트러블슈팅 #3](#ts3) 에 정리했다.
> 실행 환경 표의 Docker 행은 호스트에서 측정한 값으로 갱신 예정.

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
├── README.md                      ← 평가 대상 본체 (이 문서)
├── .gitignore                     ← 민감정보 차단 (Public 저장소이므로 최초 커밋)
├── scripts/                       ← 재현용 실행 스크립트
│   ├── 01-terminal-basics.sh
│   ├── 02-permissions.sh
│   └── 03-git-config.sh
├── logs/                          ← 실행 결과 원본 (명령 + 출력)
│   ├── 01-terminal-basics.log
│   ├── 02-permissions.log
│   └── 03-git-config.log
├── docker/                        ← Dockerfile 및 웹 서버 소스 (예정)
└── docs/img/                      ← 스크린샷 (예정)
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

### 실험 B — 디렉토리 권한: 755 → 644 → 700

| | 권한 | `ls` (이름) | `ls -l` (상세) | `cd` | 내부 파일 `cat` |
|---|---|---|---|---|---|
| **변경 전** | `755` `drwxr-xr-x` | ✅ | ✅ | ✅ | ✅ |
| **변경 후** | `644` `drw-r--r--` | ✅ 이름만 | ❌ | ❌ | ❌ |
| **변경 후** | `700` `drwx------` | ❌ | ❌ | ❌ | ❌ |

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

## 7) Docker 설치 및 점검

⏳ **진행 예정** — 호스트 환경에서 수행. (`docker --version`, `docker info`)

## 8) 컨테이너 실행 실습 (attach vs exec)

⏳ **진행 예정** — `hello-world`, `ubuntu` 진입, 종료/유지 차이 관찰.

## 9) Dockerfile 기반 커스텀 이미지

⏳ **진행 예정** — 베이스 이미지 선택 근거 / 커스텀 포인트별 목적 / 빌드·실행 로그.

## 10) 포트 매핑 및 접속 증거

⏳ **진행 예정** — 서로 다른 호스트 포트 2개로 실행, 주소창 포함 브라우저 캡처.

## 11) 바인드 마운트 반영 + 볼륨 영속성

⏳ **진행 예정** — 호스트 변경 전/후 비교, 컨테이너 삭제 전/후 데이터 유지 증명.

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
가설 2(DinD)는 컨테이너를 `--privileged` 로 다시 띄워야 해서 devcontainer 설정 변경과 재빌드가 필요하고,
교육 환경의 권한 제한 취지와도 맞지 않는다.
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

## 14) 재현 방법

```bash
git clone git@github.com:jwyssey/codyssey-mission1.git
cd codyssey-mission1

bash scripts/01-terminal-basics.sh    # 터미널 기본 조작
bash scripts/02-permissions.sh        # 권한 실습 (root 면 실습용 사용자 자동 생성)
bash scripts/03-git-config.sh         # Git 설정 확인 (민감정보 마스킹 적용)
```

**환경 의존성 안내**

- `02-permissions.sh` 는 root 로 실행하면 `useradd` / `runuser` 로 실습용 사용자를 만든다.
  일반 사용자로 실행하면 그 과정 없이 본인 계정으로 검증하므로 두 경우 모두 동작한다.
- `stat -c` 는 GNU coreutils 문법이다. macOS 에서는 `stat -f "%A %Sp %N"` 로 바꿔야 한다.
- 실습은 `$HOME/codyssey/practice` 와 `/tmp/codyssey/permission-practice` 안에서만 이뤄지며,
  실행할 때마다 해당 디렉토리를 새로 만든다. 저장소 파일이나 시스템 파일은 건드리지 않는다.

---

## 15) 보안 · 개인정보 처리

- 최초 커밋으로 `.gitignore` 를 먼저 올려 `.env`, `*.pem`, `*.key`, 토큰 파일이
  실수로도 올라가지 않게 했다. Public 저장소는 한 번 올라가면 되돌릴 수 없기 때문이다.
- `git config --list` 출력에는 이 미션과 무관한 개인 계정 정보와 로컬 절대경로가 섞인다.
  `scripts/03-git-config.sh` 안의 `mask()` 가 다른 계정의 이메일·이름, 자격증명 헬퍼 경로,
  토큰 형태 문자열(`ghp_*`, `github_pat_*`)을 치환한 뒤 출력한다.
- 커밋 작성자 이메일은 어차피 모든 커밋 메타데이터에 남는 값이라 마스킹하지 않았다.
- SSH **개인키는 저장소에 포함하지 않는다.** `.gitignore` 에 `id_ed25519*` 를 넣어 차단했고,
  문서에는 공개키 지문과 인증 성공 출력만 남겼다.
