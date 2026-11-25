select plan_code, count(*) as cnt  
from {{ ref('stg_pricing') }} 
where valid_to is null
group by plan_code
having cnt > 1