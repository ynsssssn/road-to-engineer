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
-- 검사 범위: 최근 30일에 결제·환불이 있었던 "주문"
--   행을 날짜로 자르면 원 결제가 30일 밖이고 환불만 30일 안인 주문이
--   음수로 잡힙니다. 첫 운영 실행의 225건이 전부 이 오탐이었습니다.
--   그래서 최근 움직임이 있는 주문을 먼저 고르고 전체 이력으로 합산합니다.
--
-- severity : warn (1차 도입) — 관찰 후 error 승격 검토
-- ---------------------------------------------------------------------------

with recent_orders as (

    select distinct order_id
    from {{ ref('fact_payment') }}   -- 운영 결제 fact 모델 (이름 일반화)
    where order_id != 0
      and created_at >= dateadd(day, -30, current_date())

)

select
      p.order_id
    , count(*)                as payment_rows
    , min(p.created_at)       as first_payment_at
    , max(p.created_at)       as last_payment_at
    , sum(p.paid_price)       as net_paid
    , sum(p.point_price)      as net_point
    , sum(p.coupon_price)     as net_coupon
    , sum(p.total_paid_price) as net_total
from {{ ref('fact_payment') }} p
join recent_orders r on p.order_id = r.order_id
group by p.order_id
having sum(p.total_paid_price) < 0
