-- [SECURITY NOTICE] 사내 정책상, 이 모델이 실제로 쓰는 컬럼만 남기고
-- 나머지 원본 컬럼은 제외했습니다.

select
    id                          as payment_id,
    parent_payment_id,          -- 취소 건이 참조하는 원 결제 ID (원 결제 건에는 0)
    subscription_order_id,
    user_id,
    wash_id,                    -- relationships 테스트 참조용
    payment_type,               -- 0: 결제, 1/2: 취소
    paid_price,
    point_price,
    approved_at,                -- 정산 비교 시 기준이 되는 결제 승인 시각
    created_at,
    created_date
from {{ source('service_db', 'subscription_payment') }}
where succeeded = 1
