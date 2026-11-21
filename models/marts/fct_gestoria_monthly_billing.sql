with months_active as (

    select
        g.gestoria_id,
        g.plan_code,
        unnest(generate_series(
            date_trunc('month', g.signed_up_on),
            date_trunc('month', coalesce(
                g.churned_on,
                (select max(started_month) from {{ ref('fct_calls') }})
            )),
            interval 1 month
        ))::date as billing_month
    from {{ ref('dim_gestorias') }} as g

),

monthly_minutes as (

    select
        gestoria_id,
        started_month,
        sum(billable_minutes) as billable_minutes
    from {{ ref('fct_calls') }}
    group by gestoria_id, started_month

),

with_minutes as (

    select
        m.gestoria_id,
        m.billing_month,
        m.plan_code,
        coalesce(mm.billable_minutes, 0) as billable_minutes
    from months_active as m
    left join monthly_minutes as mm
        on  mm.gestoria_id   = m.gestoria_id
        and mm.started_month = m.billing_month

),

with_pricing as (

    select
        wm.gestoria_id,
        wm.billing_month,
        wm.plan_code,
        wm.billable_minutes,
        p.included_minutes,
        p.monthly_fee_eur,
        p.overage_eur_per_minute,
        greatest(wm.billable_minutes - p.included_minutes, 0) as overage_minutes
    from with_minutes as wm
    join {{ ref('stg_pricing') }} as p
        on  p.plan_code = wm.plan_code
        and wm.billing_month >= p.valid_from
        and wm.billing_month <  coalesce(p.valid_to, date '9999-12-31')

)

select
    gestoria_id,
    billing_month,
    plan_code,
    billable_minutes,
    included_minutes,
    overage_minutes,
    monthly_fee_eur,
    overage_eur_per_minute,
    overage_minutes * overage_eur_per_minute as overage_eur,
    monthly_fee_eur + overage_minutes * overage_eur_per_minute as total_billed_eur

from with_pricing