select *
from {{ ref('metrics__report') }} as report
where regexp_matches(to_json(report)::varchar, '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-')
