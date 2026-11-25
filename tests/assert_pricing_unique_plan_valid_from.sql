select plan_code, valid_from, count(*) as cnt  
from {{ ref('stg_pricing') }} 
group by plan_code, valid_from  
having cnt > 1