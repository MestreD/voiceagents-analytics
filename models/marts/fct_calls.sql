select
    call_id,
    gestoria_id,
    started_at,
    started_at::date as started_date,
    date_trunc('month', started_at)::date as started_month,
    weekday(started_at) as day_of_week,
    hour(started_at) as started_hour,
    duration_seconds,
    cast(ceil(duration_seconds / 60.0) as int) as billable_minutes,
    detected_intent,
    language,
    was_resolved,
    transferred_to_human,
    caller_hash

from {{ ref('stg_calls') }}