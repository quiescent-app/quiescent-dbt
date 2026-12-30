select
    id as annotation_id,
    user_id,
    resource_id as reading_id,
    highlight_length,
    note_length,
    note_length is not null as has_note,
    created_at at time zone 'UTC' as annotated_at
from {{ ref('bronze__reader_annotations') }}
where resource_id in (select readings.reading_id from {{ ref('silver__readings') }} as readings)
