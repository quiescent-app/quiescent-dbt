with saves as (

    select * from {{ ref('gold__fact_save') }}

),

actions as (

    select
        user_id,
        saved_at::date as day,
        'save' as action,
        null as reading_id
    from saves

    union all

    select
        user_id,
        finished_on as day,
        'finish' as action,
        null as reading_id
    from saves
    where finished_on is not null

    union all

    select
        user_id,
        unnest(active_days) as day,
        'open' as action,
        reading_id
    from {{ ref('silver__visits') }}

    union all

    select
        user_id,
        annotated_at::date as day,
        case when has_note then 'note' else 'highlight' end as action,
        null as reading_id
    from {{ ref('silver__annotations') }}

)

select
    user_id,
    date_trunc('week', day)::date as week,
    count(*) filter (where action = 'save') as saves,
    count(distinct reading_id) as readings_opened,
    count(*) filter (where action in ('highlight', 'note')) as highlights,
    count(*) filter (where action = 'note') as notes,
    count(*) filter (where action = 'finish') as readings_finished
from actions
group by all
