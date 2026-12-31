with visits as (

    select
        *,
        list_max(active_days) as last_active_on
    from {{ ref('silver__visits') }}

),

openings as (

    select
        reading_id,
        min(opened_at) as first_opened_at,
        max(progress_after) as furthest,
        first(last_active_on order by progress_after desc, last_active_on asc) as furthest_on
    from visits
    group by reading_id

),

reopenings as (

    select distinct visits.reading_id
    from visits
    inner join openings on visits.reading_id = openings.reading_id
    cross join unnest(visits.active_days) as days (active_on)
    where days.active_on - openings.first_opened_at::date between 1 and 7

),

first_annotations as (

    select
        reading_id,
        min(annotated_at) as first_annotated_at
    from {{ ref('silver__annotations') }}
    group by reading_id

)

select
    readings.reading_id,
    readings.user_id,
    readings.domain,
    readings.saved_at,
    openings.first_opened_at,
    coalesce(
        openings.first_opened_at < readings.saved_at + interval 7 days, false
    ) as is_opened_in_7_days,
    coalesce(
        first_annotations.first_annotated_at < openings.first_opened_at + interval 7 days, false
    ) as is_annotated_in_7_days,
    reopenings.reading_id is not null as is_reopened_in_7_days,
    -- Readers can also mark an article finished by hand, which leaves no date.
    case
        when openings.furthest = 100 or readings.shelf = 'finished' then openings.furthest_on
    end as finished_on
from {{ ref('silver__readings') }} as readings
left join openings on readings.reading_id = openings.reading_id
left join reopenings on readings.reading_id = reopenings.reading_id
left join first_annotations on readings.reading_id = first_annotations.reading_id
