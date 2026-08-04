# 코디세이 미션1 — 개발 워크스테이션 구축

터미널 · Docker · Git/GitHub 를 세팅하고 **실행 결과로 검증**한 기록.
모든 명령은 입력과 출력을 함께 `logs/` 에 남겼고, 스크립트를 다시 돌리면 같은 결과가 나온다.
권한이 막히는 순간, 포트가 물려 실패하는 순간, 볼륨 없이 데이터가 사라지는 순간도 **의도적으로 재현**했다.

> 📄 전체 기록 → **[`DETAILS.md`](DETAILS.md)** · 평가 항목별 대응 → [`docs/EVALUATION.md`](docs/EVALUATION.md)

## 1. 실행 환경

Docker 는 호스트에서 돌려야 해서 환경이 셋으로 갈렸다 ([트러블슈팅 #3](#6-트러블슈팅)).
`sudo` 가 제한된 교육장이라 환경 B 는 **OrbStack** 을 썼다 — 사용자 권한만으로 리눅스 VM 을 띄우므로
`docker` CLI 사용법은 달라지지 않는다.

| | A — Dev Container | B — macOS + OrbStack | C — Linux 호스트 |
|---|---|---|---|
| 담당 | 터미널·권한·Git (`01`~`03`) | Docker 본편 (`04`~`08`) | 포트 충돌·정리 (`10`,`11`) |
| OS / 쉘 | Ubuntu 22.04.3 / bash 5.1.16 | macOS 15.7.4 / zsh 5.9 | Ubuntu 22.04.3 / bash 5.1.16 |
| Docker / Git | 사용 불가 / 2.34.1 | 28.5.2 / 2.53.0 | 27.1.1 / 2.34.1 |

## 2. 수행 체크리스트

| | 항목 | 근거 |
|---|---|---|
| ✅ | 터미널 기본 조작 · 절대/상대 경로 실증 | [`logs/01`](logs/01-terminal-basics.log) |
| ✅ | 파일·디렉토리 권한 변경 (전/후 비교) | [`logs/02`](logs/02-permissions.log) |
| ✅ | Docker 점검 · `hello-world` · `images`/`ps`/`logs`/`stats` | [`logs/04`](logs/04-docker-check.log) |
| ✅ | 컨테이너 내부 명령 · exec vs attach | [`logs/05`](logs/05-docker-containers.log) |
| ✅ | Dockerfile 커스텀 이미지 · 포트 매핑 (8080/8081/8083) | [`logs/06`](logs/06-docker-build-run.log) |
| ✅ | 바인드 마운트 반영 · 볼륨 영속성 | [`logs/07`](logs/07-docker-mount-volume.log) |
| ✅ | 포트 충돌 재현 및 진단 순서 | [`logs/10`](logs/10-port-conflict.log) |
| ✅ | 이미지·컨테이너 목록 확인 및 정리 | [`logs/11`](logs/11-docker-cleanup.log) |
| ✅ | Git 설정 · GitHub 연동 | [`logs/03`](logs/03-git-config.log) |
| ✅ | 트러블슈팅 5건 · 민감정보 마스킹 | [6](#6-트러블슈팅) · [7](#7-재현-방법--보안) |
| ✅ | **(보너스)** Compose 멀티 컨테이너 · 환경변수 · SSH 키 | [`logs/08`](logs/08-docker-compose.log) |

**구조 기준 — 수명과 생산자가 다른 것은 섞지 않는다.** `scripts/`(사람이 쓴 절차)와
`logs/`(스크립트가 만든 결과)를 번호로 1:1 짝지어, 증거를 캡처가 아니라 **재실행 가능한
스크립트 + 그 출력**으로 만들었다. 컨테이너·볼륨은 전부 `m1-` 접두어라 정리가 한 번에 끝난다.

## 3. 권한 — 변경 전 / 변경 후

`r`=4 `w`=2 `x`=1 을 user/group/others 별로 더해 한 자리씩 쓴다.
**파일의 `x`(실행)와 디렉토리의 `x`(진입)는 의미가 다르다.**

| 대상 | 권한 | 읽기 | 실행 / 진입 |
|---|---|---|---|
| 파일 `hello.sh` | `644` → `755` | ✅ → ✅ | ❌ `Permission denied`(126) → ✅ |
| 디렉토리 `secret_dir` | `755` → `644` | ✅ → ⚠️ **이름만** | ✅ → ❌ |

`644` 디렉토리가 핵심이다. `r` 이 있어 `ls` 로 이름은 보이지만, `x` 가 없어 그 이름으로 stat 하는 것이
막혀 `ls -l` 의 상세가 전부 `-????????? ? ? ? ? inside.txt` 로 나온다.
(root 는 `CAP_DAC_OVERRIDE` 로 검사를 우회하므로 실습용 일반 사용자로 검증했다.)

## 4. 커스텀 이미지 · 포트 매핑

베이스는 `nginx:1.27-alpine` — 태그를 `latest` 가 아니라 **고정**한 것이 핵심 선택이다.
커스텀 포인트 5개: `LABEL`(출처 기록), `ENV`(설정 분리), 설정 템플릿(`envsubst` 로 기동 시 포트 결정),
정적 콘텐츠 교체, `HEALTHCHECK`("실행 중" 과 "정상 응답 중" 의 구분).

```bash
$ docker build -t codyssey-web:1.0 .
$ docker run -d -p 8080:8080 --name m1-web-8080 codyssey-web:1.0
$ docker run -d -p 8081:8080 --name m1-web-8081 codyssey-web:1.0
$ docker ps --filter "name=^m1-web" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
NAMES         STATUS                   PORTS
m1-web-8080   Up 5 seconds (healthy)   0.0.0.0:8080->8080/tcp
m1-web-8081   Up 5 seconds (healthy)   0.0.0.0:8081->8080/tcp
```

![포트 8080 / 8081 접속](docs/img/port-8080-8081.png)

**내부 포트는 둘 다 8080 인데 충돌하지 않는다.** 컨테이너는 자기 network namespace 안에서 포트를 열어
호스트의 8080 과 별개이기 때문이다. 그래서 어느 포트를 어디로 이을지 `-p` 로 명시해야 한다.
응답 헤더 `X-Served-By` 가 달라 **별개 인스턴스 2개**임도 확인했다.
`-e NGINX_PORT=9000 -p 8083:9000` 으로 **재빌드 없이** 내부 포트도 바꿨다.

## 5. 바인드 마운트 · 볼륨 · attach

```bash
# 바인드 마운트 — 재빌드도 재시작도 없이 호스트 변경이 반영된다
$ curl -s localhost:8084/ | grep -o 'CONTENT VERSION [0-9]*'   → VERSION 1
$ sed -i 's/VERSION 1/VERSION 2/' docker/site/index.html        # 호스트 파일만 수정
$ curl -s localhost:8084/ | grep -o 'CONTENT VERSION [0-9]*'   → VERSION 2   ← 즉시 반영
$ curl -s localhost:8085/ | grep -o 'CONTENT VERSION [0-9]*'   → VERSION 1   ← 마운트 없는 대조군

# 볼륨 — 컨테이너를 삭제해도 데이터가 남는다
$ docker exec m1-vol-1 bash -c "echo '영속성 테스트 데이터' > /data/hello.txt"
$ docker rm -f m1-vol-1                                         # 컨테이너 완전 삭제
$ docker run -d --name m1-vol-2 -v m1-data:/data ubuntu:22.04 sleep infinity
$ docker exec m1-vol-2 cat /data/hello.txt                     → 영속성 테스트 데이터
```

마운트는 이미지를 고쳐 쓰는 것이 아니라 **그 경로를 호스트 디렉토리로 덮는 것**이다.
볼륨 없이 컨테이너 내부에만 쓴 데이터는 삭제와 함께 사라졌다(대조 실험) — 쓰기 계층은 컨테이너와
수명을 같이하므로, 남아야 하는 데이터는 반드시 볼륨이나 바인드 마운트에 둬야 한다.

**`exec` 와 `attach` 는 같은 `exit` 인데 결과가 갈린다.** `exec` 는 프로세스를 추가로 띄우고,
`attach` 는 PID 1 에 직접 붙는다. `Ctrl+C` 로는 종료되지 않는다 — PID 1 은 핸들러를 등록하지 않은
시그널을 전달받지 않기 때문이다(`docker kill --signal=INT` 로 확인).

![exec vs attach](docs/img/exec-vs-attach.png)

**GitHub 연동** — `git ls-remote` 는 원격에 매번 새로 조회하므로, 로컬 `HEAD` 와 값이 일치한다는 것이
인증·연동이 성립했다는 직접 증거다. (Git 은 네트워크 없이도 도는 로컬 버전관리 도구,
GitHub 는 그 저장소를 올려두고 PR·Issue 를 얹은 원격 협업 플랫폼이다.)

![GitHub 연동](docs/img/github-sync.png)

## 6. 트러블슈팅

5건 모두 **문제 → 가설 → 확인 → 조치 → 배운 점** 형식으로 기록했다 → [`DETAILS.md`](DETAILS.md#18-트러블슈팅)

| # | 문제 | 원인 → 조치 |
|---|---|---|
| 1 | SSH 키 등록 후에도 `Permission denied` | `GIT_SSH_COMMAND` 는 git 이 읽는 변수 → `ssh` 직접 호출엔 무의미 → 옵션을 `ssh` 에 직접 전달 |
| 2 | 권한 `000` 인데 파일이 읽힘 | root 가 `CAP_DAC_OVERRIDE` 로 검사 우회 → 일반 사용자로 검증 |
| 3 | **Dev Container 에서 Docker 실습 가능한가** ⭐ | DinD 는 `CAP_SYS_ADMIN` 부재, DooD 는 `-v` 가 호스트 기준이라 마운트 검증이 깨짐 → 호스트에서 수행 |
| 4 | 퇴실 스크립트가 저장소를 지울 뻔함 | macOS(APFS) 대소문자 미구분 → `~/codyssey` = `~/Codyssey` → 삭제 대상 축소 |
| 5 | `docker stats --filter` 가 없음 | 옵션만 지우면 **다른 프로젝트 이름이 노출** → `ps` 로 추려 인자로 전달 |

**⭐ 가장 어려웠던 지점은 #3.** 나머지는 명령을 고치면 됐지만 이건 "어디서 작업할 것인가" 라는 전제를
다시 정해야 했다. 핵심은 DooD 를 **"되는데 안 쓴 것"** 이라는 점 — 동작은 하지만 핵심 검증 항목인
바인드 마운트를 검증할 수 없다. **"실행이 되는가" 가 아니라 "검증하려는 것을 검증할 수 있는가"** 로
기준을 바꾼 것이 요점이다. 덕분에 세 환경에서 돌리게 되어 OS 의존 버그 2건도 잡았다.

## 7. 재현 방법 · 보안

```bash
git clone https://github.com/jwyssey/codyssey-mission1.git && cd codyssey-mission1
bash scripts/setup-workstation.sh                                          # 작성자·자격증명·Docker 점검
bash scripts/01-terminal-basics.sh 2>&1 | tee logs/01-terminal-basics.log  # 02~11 도 동일 형식
bash scripts/exit.sh --dry-run                                             # 퇴실 정리 — 먼저 확인
```

**포트가 이미 쓰여도 스크립트를 고칠 필요가 없다.** 호스트 포트를 전부 환경변수로 받으므로
`PORT_A=9080 PORT_B=9081 bash scripts/06-docker-build-run.sh` 처럼 앞에 붙이면 된다.
이것이 재현성의 실체다 — **환경마다 달라지는 값은 이미지에 굽지 않고 실행 시점에 주입하고,
그 주입 방법을 파일에 적어 버전관리 대상으로 만든다.** 저장소 경로도 스크립트가 스스로 계산한다.

**보안** — Public 저장소라 한 번 올라가면 되돌릴 수 없다는 전제로 처리했다.

- 최초 커밋으로 `.gitignore` 를 올려 `.env`·`*.pem`·`*.key`·토큰 파일 차단
- `_common.sh` 의 `mask_home()` 이 로그의 `$HOME` 을 `~`, 저장소가 홈 밖이면 `<repo>` 로 치환
- Docker 목록은 `--filter` 로 실습 대상만 — 그대로 두면 **다른 프로젝트 이름이 전부 노출**된다
- 캡처도 같은 기준: 터미널은 `PS1='$ '` 로 촬영, 브라우저는 프로필의 계정명을 마스킹
- 토큰·개인키는 저장소가 아니라 **그 머신에** 남는다 → `scripts/exit.sh` 가 회수한다
