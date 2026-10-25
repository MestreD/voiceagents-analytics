select
	plan_code,
	monthly_fee_eur,
	included_minutes,
	overage_eur_per_minute,
	valid_from,
	valid_to
from
	{{source('raw', 'pricing')}}