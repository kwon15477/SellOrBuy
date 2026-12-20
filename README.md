# 8thLayer Backend
8thLayer 백엔드는 경매 등록, 입찰, 주문/결제, 회원 권한 신청, OAuth 연동, 실시간 경매 알림을 제공하는 Spring Boot 기반 API 서버입니다.

### 시스템 구성도

![img.png](img.png)

## 프로젝트명
### **8든가 사든가**
- 사용자가 실시간 입찰을 통해 상품의 진정한 가치를 결정하고 거래할 수 있는 실시간 경매 플랫폼입니다. 기존 중고 거래의 비효율성을 기술적으로 해결하여 가장 합리적이고 역동적인 거래 경험을 제공합니다.

## 기술 스택

- Java 25
- Kotlin 2.3.0
- Spring Boot 4.0.5
- Spring Security, OAuth2 Client, JWT
- Spring Data JPA, Querydsl
- H2, MySQL
- Redis
- WebSocket(STOMP), SSE
- Springdoc OpenAPI
- AWS S3 SDK
- Gradle Kotlin DSL

## 주요 기능

- 사용자 회원가입, 로그인, 토큰 재발급, 로그아웃
- Google/Naver OAuth 로그인 및 계정 연동
- 경매 상품 등록, 조회, 수정, 삭제
- 입찰 생성 및 입찰 내역 조회
- SSE 또는 WebSocket 기반 실시간 경매 이벤트 전송
- 낙찰 이후 주문 조회, 배송지 입력, 결제, 운송장 등록
- PortOne 결제 검증 및 웹훅 처리
- 판매자/회원 권한 신청 및 관리자 심사
- 로컬 파일 업로드 또는 S3 이미지 저장소 연동

## 프로젝트 구조

```text
src/main/java/com/team8/backend
├── domain
│   ├── auction      # 경매, 이미지 업로드, 경매 스케줄러
│   ├── bid          # 입찰, 입찰 이벤트, 입찰 조회
│   ├── membership   # 회원 권한 신청 및 심사
│   ├── oauth        # OAuth 계정 연동
│   ├── order        # 주문, 결제, 배송, 주문 스케줄러
│   └── user         # 사용자, JWT/Refresh Token
└── global
    ├── config       # Querydsl, S3, Web, Realtime 설정
    ├── exception    # 공통 예외 처리
    ├── realtime     # 실시간 이벤트 추상화
    ├── security     # Spring Security, JWT, OAuth2
    ├── sse          # SSE 연결/발행
    └── websocket    # WebSocket/STOMP 설정
```

## 사전 준비

- JDK 25
- Gradle Wrapper 사용 권장
- 로컬 개발은 기본값으로 H2 파일 DB를 사용하므로 별도 DB 설치 없이 실행할 수 있습니다.
- Redis는 프로필과 무관하게 항상 필요합니다. 분산 락용 Redisson 클라이언트가 기동 시 `localhost:6379`(또는 `SPRING_DATA_REDIS_HOST`)에 연결합니다. `redis` 프로필은 Refresh Token 저장소와 Redis health 체크만 추가로 켭니다.
- Docker로 MySQL/Redis를 띄우려면 Docker(Compose v2)와 `make`가 필요합니다.
- 운영 또는 MySQL 연동 환경에서는 MySQL 접속 정보가 필요합니다.

## 로컬 실행

```bash
./gradlew bootRun --args='--spring.profiles.active=dev'
```

서버가 실행되면 기본 포트는 `8080`입니다.

- API 서버: `http://localhost:8080`
- Swagger UI: `http://localhost:8080/swagger-ui/index.html`
- H2 Console: `http://localhost:8080/h2-console`
- Actuator Health: `http://localhost:8080/actuator/health`

H2 콘솔 접속 정보:

```text
JDBC URL: jdbc:h2:./db_dev;MODE=MySQL
User Name: sa
Password:
```

## Docker Compose로 실행

로컬 인프라는 `infra/compose/`의 compose 파일과 루트 `Makefile`로 실행합니다. 프론트엔드는 컨테이너화하지 않으므로 `frontend/`에서 `npm run dev`(포트 `3000`)로 실행합니다.

### 1. 환경변수 파일 준비

```bash
cp infra/compose/.env.example infra/compose/.env
```

`infra/compose/.env`는 git에 올라가지 않습니다. 주요 값:

| 변수 | 설명 |
| --- | --- |
| `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`, `MYSQL_ROOT_PASSWORD` | MySQL 컨테이너 초기화 및 백엔드 접속 정보 |
| `JWT_SECRET` | 32자 이상 필수 |
| `PORTONE_API_KEY`, `PORTONE_API_SECRET` | 기본값이 없어 비어 있으면 기동 실패. 결제를 테스트하지 않으면 더미값 유지 |
| `AWS_S3_BUCKET`, `AWS_ACCESS_KEY`, `AWS_SECRET_KEY` | 빈 값이면 S3 클라이언트 생성이 실패하므로 더미값 유지. 이미지 업로드를 쓰려면 실제 값 입력 |
| `GOOGLE_OAUTH_*`, `NAVER_OAUTH_*` | 선택. 쓸 때만 주석을 풀고 채움 |
| `BACKEND_PORT` | `make up` 시 백엔드 호스트 포트 (기본 `8080`) |

### 2. DB/Redis만 Docker로 띄우고 백엔드는 IntelliJ에서 실행 (권장)

```bash
make dev
```

MySQL(`localhost:3306`)과 Redis(`localhost:6379`)가 뜹니다. 호스트에서 이미 6379를 쓰고 있으면 MySQL만 띄우고 기존 Redis를 사용합니다.

IntelliJ 실행 설정에서 Active profiles를 `dev,mysql,redis`로 지정하고 `BackendApplication`을 실행합니다. `mysql` 프로필(`application-mysql.yaml`)은 `DB_NAME`/`DB_USERNAME`/`DB_PASSWORD` 환경변수를 읽고, 없으면 `.env.example`과 같은 기본값(`sellorbuy`)을 씁니다. IntelliJ에서 실행할 때는 `infra/compose/.env`가 자동으로 읽히지 않으므로, 아래 변수를 실행 설정의 Environment variables에 넣어야 기동됩니다. 결제·이미지 업로드를 테스트하지 않으면 더미값이면 됩니다.

| 변수 | 비어 있을 때 |
| --- | --- |
| `PORTONE_API_KEY`, `PORTONE_API_SECRET` | 기본값이 없어 플레이스홀더 해석 실패로 기동 실패 |
| `AWS_ACCESS_KEY`, `AWS_SECRET_KEY` | 기본값이 빈 문자열이라 `S3Config`의 자격증명 생성에서 예외가 나 기동 실패 |

예: `PORTONE_API_KEY=dummy;PORTONE_API_SECRET=dummy;AWS_ACCESS_KEY=dummy;AWS_SECRET_KEY=dummy`

```bash
./gradlew bootRun --args='--spring.profiles.active=dev,mysql,redis'
```

### 3. 백엔드까지 전부 컨테이너로 실행

```bash
make up
```

백엔드 이미지를 빌드한 뒤 db + redis + backend를 띄우고 health check가 통과할 때까지 기다립니다. 백엔드는 `http://localhost:8080`(`127.0.0.1`에만 바인딩)이며 기본 프로필은 `dev,redis`입니다. db와 redis는 호스트 포트를 노출하지 않습니다.

### 주요 명령

```bash
make help       # 전체 명령 목록
make dev-down   # DB/Redis 내리기 (데이터 유지)
make dev-reset  # DB/Redis 볼륨 삭제
make down       # 전체 스택 내리기
make logs       # 백엔드 로그
make ps         # 컨테이너 상태
make all-down   # 모든 compose 스택 내리기
```

### 포트 충돌 주의

아래 조합은 같은 호스트 포트를 쓰므로 동시에 띄우지 않습니다. 다른 쪽을 먼저 내린 뒤 실행하세요.

| 실행 | 사용하는 호스트 포트 |
| --- | --- |
| `make dev` | 3306(MySQL), 6379(Redis) |
| `make perf` (k6) | 6379(Redis), 8080(백엔드), 8086, 3001 |
| `make up` 또는 IntelliJ 백엔드 | 8080 |

`make perf`는 6379나 8080이 이미 사용 중이면 안내 메시지를 출력하고 실패합니다.

## 테스트

```bash
./gradlew test
```

테스트 프로필은 인메모리 H2 DB와 `test-uploads` 디렉터리를 사용합니다. PortOne, S3 관련 값은 테스트 기본 더미 값이 설정되어 있습니다.

## 빌드

```bash
./gradlew clean bootJar
```

생성된 JAR 파일은 `build/libs/` 아래에 만들어집니다.

## Docker

```bash
docker build -t 8thlayer-backend .
docker run --rm -p 8080:8080 8thlayer-backend
```

프로덕션 프로필이나 외부 DB를 사용할 경우 `-e` 옵션으로 환경변수를 전달하세요. 로컬에서 MySQL/Redis와 함께 띄우려면 [Docker Compose로 실행](#docker-compose로-실행)을 참고하세요.

## 부하 테스트 (k6)

루트의 `docker-compose.k6.yml`로 MySQL, Redis, 백엔드(`prod,k6` 프로필), InfluxDB, Grafana, k6를 띄웁니다. 백엔드 컨테이너는 `backend/.env`를 `env_file`로 읽으므로 이 파일이 있어야 합니다. 시나리오는 `k6/scripts/`에 있습니다.

```bash
make perf                                   # backend + influxdb + grafana 기동
make perf-run                               # k6 실행 (기본 load-test.js)
make perf-run K6_SCRIPT=stress-test.js      # 다른 시나리오 실행
make perf-down                              # 내리기 (데이터 유지)
make perf-reset                             # 볼륨까지 삭제
```

k6 기본 시나리오는 `load-test.js`입니다. 예전 기본값이던 `image-upload-stress.js`는 이제 `K6_SCRIPT`로 지정해야 합니다. `make` 없이 compose를 직접 쓸 때도 같은 변수를 넘깁니다.

```bash
K6_SCRIPT=image-upload-stress.js docker compose -f docker-compose.k6.yml run --rm k6
```

Grafana는 Next.js 개발 서버(3000)와 겹치지 않도록 `http://localhost:3001`로 노출됩니다.

## 프로필

| 프로필 | 설명 |
| --- | --- |
| `dev` | 로컬 개발용. H2 콘솔 활성화, JPA `ddl-auto=update` |
| `test` | 테스트용. 인메모리 H2 DB, 테스트 업로드 디렉터리 사용 |
| `prod` | 운영용. MySQL 드라이버 사용, Actuator health만 노출 |
| `redis` | Redis 기반 Refresh Token 저장소, Redis health 활성화 (Redis 연결 자체는 항상 필요) |
| `mysql` | 로컬 Docker MySQL(`localhost:3306`) 접속. `dev,mysql,redis`처럼 함께 사용 |
| `k6` | 성능 테스트용 데이터 초기화/설정에 사용 |

여러 프로필은 쉼표로 함께 사용할 수 있습니다.

```bash
./gradlew bootRun --args='--spring.profiles.active=dev,redis'
```

## 환경변수

| 변수 | 기본값 | 설명 |
| --- | --- | --- |
| `SPRING_DATASOURCE_URL` | `jdbc:h2:./db_dev;MODE=MySQL` | DB URL |
| `SPRING_DATASOURCE_USERNAME` | `sa` | DB 사용자명 |
| `SPRING_DATASOURCE_PASSWORD` | 빈 값 | DB 비밀번호 |
| `GOOGLE_OAUTH_CLIENT_ID` | `google-client-id` | Google OAuth Client ID |
| `GOOGLE_OAUTH_CLIENT_SECRET` | `google-client-secret` | Google OAuth Client Secret |
| `NAVER_OAUTH_CLIENT_ID` | `naver-client-id` | Naver OAuth Client ID |
| `NAVER_OAUTH_CLIENT_SECRET` | `naver-client-secret` | Naver OAuth Client Secret |
| `NAVER_OAUTH_REDIRECT_URI` | `{baseUrl}/login/oauth2/code/{registrationId}` | Naver OAuth Redirect URI |
| `OAUTH_FRONTEND_CALLBACK_URL` | `http://localhost:3000/oauth/callback` | OAuth 성공 후 프론트엔드 콜백 URL |
| `JWT_SECRET` | 테스트용 기본 secret | JWT 서명 secret |
| `JWT_EXPRIRE_SECONDS` | `1800` | Access Token 만료 시간. 현재 설정 키 이름 기준 |
| `JWT_REFRESH_EXPIRE_SECONDS` | `1209600` | Refresh Token 만료 시간 |
| `IS_COOKIE_SECURE` | `false` | 쿠키 Secure 옵션 |
| `SPRING_DATA_REDIS_HOST` | `localhost` | Redis host |
| `SPRING_DATA_REDIS_PORT` | `6379` | Redis port |
| `AWS_S3_BUCKET` | 빈 값 | S3 버킷명 |
| `AWS_ACCESS_KEY` | 빈 값 | AWS Access Key |
| `AWS_SECRET_KEY` | 빈 값 | AWS Secret Key |
| `PORTONE_API_KEY` | 없음 | PortOne API Key |
| `PORTONE_API_SECRET` | 없음 | PortOne API Secret |

## API 엔드포인트 요약

상세 요청/응답 스펙은 로컬 실행 후 Swagger UI에서 확인할 수 있습니다.

| 영역 | 엔드포인트 |
| --- | --- |
| 사용자 | `POST /api/users/signup`, `POST /api/users/login`, `POST /api/users/refresh`, `POST /api/users/logout`, `GET /api/users/me`, `PUT /api/users/me` |
| OAuth | `GET /oauth2/authorization/{provider}`, `POST /api/oauth/{provider}/link/start` |
| 경매 | `GET /api/auctions`, `GET /api/auctions/{auctionId}`, `POST /api/auctions`, `PATCH /api/auctions/{auctionId}`, `DELETE /api/auctions/{auctionId}` |
| 입찰 | `POST /api/auctions/bids`, `POST /api/auctions/bids/atomic`, `GET /api/auctions/{auctionId}/bids`, `GET /api/bids/me` |
| 주문 | `GET /api/orders/{orderId}`, `GET /api/orders/me`, `POST /api/orders/{orderId}/shipping`, `POST /api/orders/{orderId}/pay`, `POST /api/orders/{orderId}/tracking`, `POST /api/orders/webhook` |
| 회원 권한 | `GET /api/membership`, `POST /api/membership/apply`, `PATCH /api/membership/{id}` |
| 실시간 | `GET /api/sse/auction/{auctionId}`, WebSocket `ws://localhost:8080/ws`, 구독 `/topic/auction/{auctionId}` |

## 인증

일부 조회 API와 Swagger, H2 Console, Health Check, SSE/WebSocket 연결은 인증 없이 접근할 수 있습니다. 그 외 `/api/**` 요청은 JWT 인증이 필요합니다.

로그인 성공 시 발급된 Access Token을 다음 형식으로 전달합니다.

```http
Authorization: Bearer {accessToken}
```

## 실시간 경매 알림

실시간 전송 방식은 `realtime.type`으로 선택합니다.

```yaml
realtime:
  type: sse
```

사용 가능한 값:

- `sse`
- `websocket`

SSE는 `GET /api/sse/auction/{auctionId}`로 연결합니다. WebSocket은 `ws://localhost:8080/ws`에 STOMP로 연결한 뒤 `/topic/auction/{auctionId}`를 구독합니다.

## 파일 업로드

기본 업로드 경로는 `uploads`입니다.

```yaml
file:
  upload-dir: uploads
```

S3를 사용하려면 AWS 관련 환경변수와 S3 설정을 채운 뒤 `S3ImageService`를 사용하는 프로필/설정을 적용해야 합니다.

## 운영 참고

- `prod` 프로필은 MySQL 드라이버를 사용합니다.
- `prod` 프로필의 JPA 설정은 현재 `ddl-auto=create`입니다. 운영 배포 전 데이터 보존 정책에 맞게 `validate` 또는 `none` 등으로 조정하는 것을 권장합니다.
- `prod` 프로필에서는 Springdoc API 문서가 비활성화됩니다.
- CORS 허용 origin은 기본적으로 `http://localhost:3000`입니다.
