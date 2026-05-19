# 안녕하세요! Tech와 Business를 동시에 다루는 김연성입니다. 📊

데이터 뒤에 숨겨진 고객의 심리를 읽고, 전사의 데이터 리터러시를 높이며, 안정적인 데이터 인프라를 구축하는 일에 열정을 가지고 있습니다. '단순한 분석'을 넘어 '현장의 문제 해결'과 '경영 지표 개선'으로 이어지는 End-to-End 데이터 파이프라인을 지향합니다.

## 🛠 Tech Stack
- **Languages & Analysis:** Python (TensorFlow, PyTorch, Prophet), SQL
- **Data Engineering & Cloud:** AWS (Lambda, RDS, Secrets Manager, ECR), Docker, Snowflake, Airbyte, Airflow
- **Visualization & BI:** Snowflake Intelligence, Google Sheets (GAS 연동)

---

## 🚀 Core Projects Highlights

### 1. 세탁 물량 수요 예측 자동화 파이프라인 구축 및 인프라 트러블슈팅 (laundry_forecast)
- **Background:** 현장 리소스 운영 효율화를 위해 날씨(기온, 강수량)와 과거 주문 데이터를 결합하여, 향후 60일간의 세탁 수요를 선제적으로 예측할 필요성 대두.
- **Action:**
  - **데이터 파이프라인 설계:** Snowflake(사내 데이터)와 기상청 API(날씨 데이터)를 연동.
  - **모델링:** 단순 과거 날씨를 넘어 Prophet을 이용해 미래 60일 기온을 예측하고, 전주 대비 1~3도 급변하는 시점을 포착하는 다중 임계값 Trigger 변수를 생성하여 최종 물량 예측 모델에 반영.
  - **자동화 & 배포:** Docker 컨테이너 기반으로 환경을 패키징하고, AWS Lambda와 EventBridge를 활용해 매일 새벽 서버리스(Serverless) 환경에서 구동되도록 구축.
  - **시각화:** Google Apps Script(GAS) Webhook을 통해 예측 결과를 Google Sheets에 전송하고 전사 공유.
- **Troubleshooting (엔지니어링 이슈 해결):**
  - **AWS Lambda 10초 부팅 제한(Init Timeout) 극복:** 무거운 라이브러리(`prophet`, `snowflake`) 로딩 시 10초를 초과해 람다가 강제 종료되는 문제를 확인하고, 메인 핸들러 내부에서 라이브러리를 호출하는 지연 로딩(Lazy Loading)을 적용하여 회피.
  - **Prophet & Lambda Read-Only 환경 충돌 해결:** 최신 Prophet의 C++ 컴파일러(`cmdstanpy`)가 Lambda의 읽기 전용 경로(`/var/task`)에 파일을 쓰려다 실패하는 크리티컬 이슈 발생. 임시 폴더(`/tmp`) 우회 등 여러 시도 끝에, Lambda 환경에서 가장 안정성이 검증된 **Python 3.8 + Prophet 1.1.1 + pystan 2.19.1.1** 조합으로 베이스 이미지를 전면 다운그레이드하여 디렉토리 쓰기 없이 메모리상에서 동작하도록 아키텍처 최적화.
  - **대시보드 데이터 보존 로직 구현:** 매일 60일 치 데이터가 덮어씌워지며 과거 예측값이 휘발되는 문제를 해결하기 위해, 빈 시트(`raw_data`)와 전사 대시보드를 분리. `XLOOKUP`으로 최신 값을 매핑하고, 매주 월요일 GAS 시간 기반 트리거를 통해 수식을 실제 데이터(Value)로 굳히는(Freeze) 로직을 구현하여 데이터 안전 누적.
- **Impact:** 현장 및 경영진이 향후 60일의 수요와 날씨에 따른 물량 급증(Trigger) 시점을 선제적으로 파악하여, 리소스 배치 및 의사결정을 자동화된 대시보드를 통해 수행할 수 있는 환경 제공.

### 2. 허수 지표 개선을 통한 재무적 경영 목표 달성 기여

### 3. 현장 서비스 품질 개선을 위한 VIP 유저 클러스터링 및 파이프라인 구축
- **Problem:** 현장 입고 근무자가 해당 고객의 VIP 여부나 특성을 인지할 수 있는 시스템 부재.
- **Action:**
  - K-Means 알고리즘을 활용하여 고객 특성에 맞춘 23개 군집 도출 (실루엣 스코어 최적화).
  - AWS Lambda와 Docker를 활용해 매월 1일 군집 모델이 자동 실행되도록 파이프라인 구축.
  - User 테이블에 결과를 적재하고, History 테이블을 만들어 유저별 군집 변화 트래킹.
- **Impact:** 직관에 의존하던 마케팅/현장 액션을 데이터 기반으로 전환하고, 현장 근무자가 고객의 특성을 즉각 인지할 수 있는 환경 제공.

### 4. 사내 데이터 리터러시 향상 및 Text-to-SQL 환경 구축 (Data Ops)
- **Background:** 사내 유일한 데이터 분석가로서 단순 쿼리 요청이 병목 현상을 일으켜 고도화된 분석 시간 부족.
- **Action:**
  - **SQL 스터디 주도 (4개월):** 회사 실제 데이터를 활용해 필수 필터링(status 등) 및 조인 방식 전수.
  - **확장성 있는 쿼리 제공:** 쿼리 전달 시, 조건(품목, 기간 등)만 수정하여 재사용할 수 있도록 주석 및 가이드 제공.
  - **데이터 명세서 및 Text-to-SQL:** RDB 관계도 및 유의사항을 명세화하고, Snowflake Intelligence에 Agent를 연동하여 자연어로 쿼리를 생성하는 환경 구축 (현재 사내 배포 테스트 중).
- **Impact:** 단순 데이터 요청 빈도 감소 및 "조건을 이렇게 바꾸면 되나요?"와 같이 구성원들의 주도적인 데이터 활용 문화 정착.

- **Action:**
  - K8s 로컬 클러스터 접근 불가 원인을 파악하고, Airbyte 재설치 및 환경 초기화 결단.
  - 기존 DAG 커넥션 정보가 유실된 상황에서, 데이터 용량(Raw count, Column 수)을 기준으로 부하를 균등 분할하여 DAG 재설계.
- **Impact:** 외부 지원 없이 신속하게 데이터를 복구하여 데이터 유실 방지. 단순 분석을 넘어 데이터 엔지니어링 파이프라인의 메커니즘을 내재화하는 계기 마련.
