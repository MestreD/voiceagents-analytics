with gestorias as (

    select * from {{ ref('stg_gestorias') }}

),

pricing_ranked as (

    select
        plan_code,
        monthly_fee_eur,
        included_minutes,
        overage_eur_per_minute,
        row_number() over (partition by plan_code order by valid_from desc) as rn
    from {{ ref('stg_pricing') }}

),

pricing_actual as (

    select
        plan_code,
        monthly_fee_eur,
        included_minutes,
        overage_eur_per_minute
    from pricing_ranked
    where rn = 1

)

select
    g.*,
    p.monthly_fee_eur        as current_monthly_fee_eur,
    p.included_minutes       as current_included_minutes,
    p.overage_eur_per_minute as current_overage_eur_per_minute

from gestorias as g
left join pricing_actual as p
    on g.plan_code = p.plan_code