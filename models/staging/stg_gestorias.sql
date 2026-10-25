select
	gestoria_id,
	gestoria_name,
	city,
	region,
	plan_code,
	seats,
	signed_up_on,
	churned_on,
	churned_on is not null as is_churned 
from
	{{source('raw', 'gestorias')}}