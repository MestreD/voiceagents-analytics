select gestoria_id, billing_month, count(*) as cnt   
from {{ ref('fct_gestoria_monthly_billing') }} 
group by gestoria_id, billing_month 
having cnt > 1