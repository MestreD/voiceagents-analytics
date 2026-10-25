select setseed(0.20261017);

create schema if not exists raw;

create or replace table raw.gestorias (
    gestoria_id int primary key,
    gestoria_name varchar(255) not null,
    city varchar(255) not null,
    region varchar(255) not null,
    plan_code varchar(255) not null,
    seats int not null,
    signed_up_on date not null,
    churned_on date
);

insert into raw.gestorias
with base as (
    select
        i as gestoria_id,
        ['Asesoria','Gestoria','Despacho','Consultoria','Grupo','Asesores','Gabinete'][
            1 + cast(floor(random() * 7) as int)] as pre,
        ['Iberica','Mediterraneo','Delta','Central','Atlantic','Norte','Progreso',
         'Castellana','Prisma','Lumen','Vertex','Aurora','Camino','Solera','Meridiano',
         'Nexo','Arco','Faro','Cima','Ribera','Alameda','Cruz','Vega','Puerto','Sierra'][
            1 + cast(floor(random() * 25) as int)] as nom,
        ['SL','SLU','SC','y Asociados','Consulting SL'][
            1 + cast(floor(random() * 5) as int)] as suf,
        1 + cast(floor(random() * 16) as int) as ciudad_idx,
        random() as r_plan,
        random() as r_alta,
        random() as r_churn,
        random() as r_dias_churn
    from generate_series(1, 50) as t(i)
),
con_plan as (
    select *,
        case when r_plan < 0.45 then 'basico'
             when r_plan < 0.85 then 'pro'
             else 'premium' end as plan_code
    from base
),
con_fechas as (
    select *,
        date '2025-01-01' + cast(floor(pow(r_alta, 2) * 454) as int) as signed_up_on
    from con_plan
)
select
    gestoria_id,
    pre || ' ' || nom || ' ' || suf as gestoria_name,
    ['Madrid','Barcelona','Valencia','Sevilla','Zaragoza','Malaga','Bilbao','Murcia',
     'Palma','Las Palmas','Valladolid','Vigo','Alicante','Cordoba','Terrassa','Pamplona'
    ][ciudad_idx] as city,
    ['Madrid','Catalunya','C. Valenciana','Andalucia','Aragon','Andalucia','Pais Vasco',
     'Murcia','Baleares','Canarias','Castilla y Leon','Galicia','C. Valenciana',
     'Andalucia','Catalunya','Navarra'
    ][ciudad_idx] as region,
    plan_code,
    case plan_code
        when 'basico'  then 1 + cast(floor(random() * 3)  as int)
        when 'pro'     then 3 + cast(floor(random() * 7)  as int)
        else                8 + cast(floor(random() * 18) as int)
    end as seats,
    signed_up_on,
    case
        when r_churn < 0.16
         and signed_up_on + 45 < date '2026-06-30'
        then signed_up_on + 45
             + cast(floor(r_dias_churn * (date '2026-06-30' - (signed_up_on + 45))) as int)
    end as churned_on
from con_fechas;

create or replace table raw.pricing (
    plan_code varchar(255) not null,
    monthly_fee_eur decimal(10, 2) not null,
    included_minutes int not null,
    overage_eur_per_minute decimal(10, 3) not null,
    valid_from date not null,
    valid_to date
);

insert into raw.pricing values
    ('basico',   49.00,  300, 0.110, date '2025-01-01', date '2025-09-01'),
    ('basico',   53.27,  345, 0.102, date '2025-09-01', null),
    ('pro',     149.00, 1200, 0.090, date '2025-01-01', date '2025-07-01'),
    ('pro',     160.75, 1200, 0.089, date '2025-07-01', date '2026-02-01'),
    ('pro',     182.16, 1200, 0.087, date '2026-02-01', null),
    ('premium', 399.00, 4000, 0.070, date '2025-01-01', date '2026-01-01'),
    ('premium', 444.34, 4000, 0.067, date '2026-01-01', null);

create or replace table raw.calls (
    call_id int primary key,
    gestoria_id int not null,
    started_at timestamp not null,
    duration_seconds int not null,
    detected_intent varchar(255),
    language varchar(100),
    was_resolved boolean not null,
    transferred_to_human boolean not null,
    caller_hash varchar(255) not null
);

insert into raw.calls
with dias_activos as (
    select
        g.gestoria_id,
        g.seats,
        g.signed_up_on,
        d.dia
    from raw.gestorias g
    cross join (
        select unnest(generate_series(date '2025-01-01', date '2026-06-30', interval 1 day))::date as dia
    ) d
    where d.dia >= g.signed_up_on
      and (g.churned_on is null or d.dia < g.churned_on)
),
volumen as (
    select
        gestoria_id,
        dia,
        greatest(0, cast(round(
            seats * 1.40
            * case when dayofweek(dia) in (0, 6) then 0.08 else 1.00 end
            * case when month(dia) in (1, 4, 7, 10) then 1.45
                   when month(dia) = 6                then 1.30
                   when month(dia) = 8                then 0.45
                   else 1.00 end
            * least(1.0, 0.35 + 0.05 * (date_diff('day', signed_up_on, dia) / 7.0))
            * (0.55 + random() * 0.90)
        ) as int)) as n_llamadas
    from dias_activos
),
expandido as (
    select
        v.gestoria_id,
        v.dia,
        unnest(generate_series(1, v.n_llamadas)) as n
    from volumen v
    where v.n_llamadas > 0
),
con_azar as (
    select
        gestoria_id,
        dia,
        row_number() over (order by dia, gestoria_id, n) as call_id,
        random() as r_hora,
        random() as r_intent,
        random() as r_res,
        random() as r_dur,
        random() as r_lang,
        random() as r_xfer,
        random() as r_caller
    from expandido
),
con_intent as (
    select *,
        case when r_intent < 0.26 then 'cita_previa'
             when r_intent < 0.47 then 'estado_tramite'
             when r_intent < 0.63 then 'documentacion'
             when r_intent < 0.75 then 'factura_pago'
             when r_intent < 0.86 then 'consulta_fiscal'
             when r_intent < 0.93 then 'alta_cliente'
             when r_intent < 0.97 then 'reclamacion'
             else 'otros' end as detected_intent
    from con_azar
),
con_resultado as (
    select *,
        r_res < case detected_intent
            when 'cita_previa'     then 0.93
            when 'estado_tramite'  then 0.88
            when 'documentacion'   then 0.74
            when 'factura_pago'    then 0.69
            when 'consulta_fiscal' then 0.31
            when 'alta_cliente'    then 0.58
            when 'reclamacion'     then 0.22
            else 0.40 end as was_resolved
    from con_intent
)
select
    call_id,
    gestoria_id,
    dia
      + interval 1 hour * (
            case when r_hora < 0.03 then 8  when r_hora < 0.12 then 9
                 when r_hora < 0.25 then 10 when r_hora < 0.39 then 11
                 when r_hora < 0.50 then 12 when r_hora < 0.57 then 13
                 when r_hora < 0.61 then 14 when r_hora < 0.67 then 15
                 when r_hora < 0.77 then 16 when r_hora < 0.88 then 17
                 when r_hora < 0.96 then 18 else 19 end)
      + interval 1 minute * cast(floor(r_intent * 60) as int)
      + interval 1 second * cast(floor(r_dur * 60) as int) as started_at,
    -- duracion: base por intencion, un 50% mas larga si no se resolvio,
    -- y dispersion aleatoria alrededor de esa base
    greatest(8, least(1800, cast(round(
        case detected_intent
            when 'cita_previa'     then 62   when 'estado_tramite'  then 78
            when 'documentacion'   then 112  when 'factura_pago'    then 95
            when 'consulta_fiscal' then 150  when 'alta_cliente'    then 185
            when 'reclamacion'     then 165  else 88 end
        * case when was_resolved then 1.0 else 1.5 end
        * (0.45 + r_dur * 1.30)
    ) as int))) as duration_seconds,
    detected_intent,
    case when r_lang < 0.82 then 'es' when r_lang < 0.96 then 'ca' else 'en' end as language,
    was_resolved,
    (not was_resolved) and r_xfer < 0.78 as transferred_to_human,
    'c' || cast(1000000000 + cast(floor(r_caller * 9000000000) as bigint) as varchar) as caller_hash
from con_resultado;