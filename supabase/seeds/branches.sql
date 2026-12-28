-- Crispy Chicken branch directory seed.
-- 12 operating branches + Ajman marked as upcoming (inactive).
-- Service-area mappings are intentionally left empty until operations confirms coverage.
with source(name, emirate, active) as (
  values
    ('Hamdan', 'Abu Dhabi', true),
    ('Shabiya 11', 'Abu Dhabi', true),
    ('Khalidiyah', 'Abu Dhabi', true),
    ('Muroor', 'Abu Dhabi', true),
    ('Al Barsha', 'Dubai', true),
    ('Al Satwa', 'Dubai', true),
    ('Electra', 'Abu Dhabi', true),
    ('Al Rigga', 'Dubai', true),
    ('Al Majaz', 'Sharjah', true),
    ('Al Karama', 'Dubai', true),
    ('Dubai Silicon Oasis', 'Dubai', true),
    ('Khalifa City', 'Abu Dhabi', true),
    ('Ajman', 'Ajman', false)
)
insert into public.branches (name, emirate, active, service_areas)
select s.name, s.emirate, s.active, '{}'::text[]
from source s
where not exists (
  select 1 from public.branches b where lower(b.name) = lower(s.name)
);
