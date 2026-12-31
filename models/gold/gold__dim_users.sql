with users as (

    select * from {{ ref('silver__users') }}

),

first_saves as (

    select
        users.user_id,
        count(*) as saves
    from users
    inner join {{ ref('silver__readings') }} as readings
        on users.user_id = readings.user_id
    where readings.saved_at < users.signed_up_at + interval 7 days
    group by users.user_id

)

select
    users.user_id,
    users.signed_up_at,
    date_trunc('week', users.signed_up_at)::date as signup_week,
    coalesce(first_saves.saves >= 3, false) as is_activated
from users
left join first_saves on users.user_id = first_saves.user_id
