-- [SECURITY NOTICE] 운영 리포에 반영한 테스트를 포트폴리오용으로 옮긴 것입니다.
--                   모델명은 일반화했고, 사내 이슈 번호와 담당자 정보는 제외했습니다.

{{ config(severity = 'warn', tags = ['payment_quality']) }}

-- ---------------------------------------------------------------------------
-- [환불 로직 검증] 주문 단위로 묶은 순 결제액은 음수가 될 수 없습니다.
--
--   결제 fact 모델은 취소·환불 건의 금액을 * -1 로 적재하고,
--   원 결제 참조 키를 따라가 원 결제와 같은 주문으로 묶습니다.
--   따라서 한 주문의 금액 합은 0 이상이어야 합니다.
--
--   합이 음수라면 환불액이 원 결제액을 초과했거나,
--   원 결제가 같은 주문으로 묶이지 않은 것입니다.
--
-- 알려진 예외: 데이터 시작점 경계 효과 — 271건
--   모델의 base CTE 가 특정 시작일 이후 결제만 담기 때문에,
--   원 결제가 그 이전이고 환불이 그 이후인 주문은 환불만 적재되어
--   순액이 음수가 됩니다.
--   전수 확인 결과 2023년 269건 / 2024년 2건 / 2025년 이후 0건으로,
--   시작점 부근에서만 발생하고 신규 발생은 없습니다. (원인 규명 완료)
--
-- 검사 범위: 최근 30일 결제 건
--   위 예외가 과거 구간에 고정돼 있어, 매 실행마다 전체를 스캔하면
--   같은 271건이 반복 검출되어 신규 발생 신호가 묻힙니다.
--
-- severity : warn (1차 도입) — 관찰 후 error 승격 검토
-- ---------------------------------------------------------------------------

select
      order_id
    , count(*)              as payment_rows
    , min(created_at)       as first_payment_at
    , max(created_at)       as last_payment_at
    , sum(paid_price)       as net_paid
    , sum(point_price)      as net_point
    , sum(coupon_price)     as net_coupon
    , sum(total_paid_price) as net_total
from {{ ref('fact_payment') }}   -- 운영 결제 fact 모델 (이름 일반화)
where order_id != 0
  and created_at >= dateadd(day, -30, current_date())
group by order_id
having sum(total_paid_price) < 0
