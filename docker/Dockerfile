# 미션1 — 커스텀 웹 서버 이미지
#
# 선택한 방식: (A) 웹 서버 베이스 이미지 활용 + 정적 콘텐츠/설정 교체
# 베이스 이미지: nginx:1.27-alpine
#   - alpine 계열을 고른 이유: 이미지 크기가 작아 빌드/전송이 빠르고,
#     이 미션에서 필요한 기능(정적 파일 서빙)에 데비안 계열의 추가 패키지가 필요하지 않다.
#   - 태그를 latest 가 아니라 1.27-alpine 으로 고정한 이유: latest 는 언제 바뀔지 모르므로
#     "몇 번 실행해도 같은 환경"이라는 이번 미션의 목표와 어긋난다.

FROM nginx:1.27-alpine

# ── 커스텀 포인트 1) 메타데이터 라벨 ──────────────────────────────────
# 목적: 이미지가 무엇인지 이미지 자체에 기록해 둔다. `docker inspect` 로 확인 가능하며,
#       나중에 이미지가 쌓였을 때 출처를 추적하는 근거가 된다.
LABEL org.opencontainers.image.title="codyssey-mission1-web" \
      org.opencontainers.image.description="코디세이 입학연수 미션1 커스텀 웹 서버" \
      org.opencontainers.image.authors="jwyssey"

# ── 커스텀 포인트 2) 환경 변수 ────────────────────────────────────────
# 목적: 설정을 코드에서 분리한다. 포트를 이미지에 하드코딩하지 않고 실행 시점에
#       `-e NGINX_PORT=9000` 으로 바꿀 수 있다. (보너스 과제: 환경 변수 활용)
ENV APP_ENV=dev \
    NGINX_PORT=8080

# ── 커스텀 포인트 3) 기본 설정 제거 후 자체 설정 주입 ─────────────────
# 목적: 베이스 이미지의 기본 서버 블록(80 포트)을 없애고 내 설정만 남긴다.
#       템플릿을 쓰는 이유는 nginx 설정 파일이 환경 변수를 직접 읽지 못하기 때문이다.
#       nginx 공식 이미지는 시작 시 /etc/nginx/templates/*.template 을 envsubst 로 치환해
#       /etc/nginx/conf.d/ 에 생성해 준다. 즉 컨테이너가 뜨는 순간 포트가 결정된다.
RUN rm -f /etc/nginx/conf.d/default.conf
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template

# ── 커스텀 포인트 4) 정적 콘텐츠 교체 ────────────────────────────────
# 목적: 베이스 이미지의 기본 환영 페이지를 내 페이지로 바꾼다.
#       바인드 마운트 실습에서는 이 경로를 호스트 디렉토리로 덮어써서
#       "이미지에 굽힌 내용" vs "실행 시 연결한 내용"의 차이를 확인한다.
COPY site/ /usr/share/nginx/html/

# ── 커스텀 포인트 5) 헬스체크 ────────────────────────────────────────
# 목적: 컨테이너가 "실행 중"인 것과 "정상 응답 중"인 것은 다르다.
#       docker ps 의 STATUS 에 (healthy) 가 붙어 상태를 눈으로 확인할 수 있다.
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- "http://127.0.0.1:${NGINX_PORT}/healthz" >/dev/null 2>&1 || exit 1

# EXPOSE 는 문서화 목적이다. 실제 외부 공개는 실행 시 -p 로 이뤄진다.
# (NGINX_PORT 를 바꿔 실행하면 이 값과 달라질 수 있다)
EXPOSE 8080
