-- ---------------------------------------------------------------------------
-- migration paths, step 1 of 2 (province wide, after streams_habitat_linear is loaded)
-- build the bounds: for each species, habitat source and stream that habitat
-- drains through, the highest point on that stream that is on a migration path
-- ---------------------------------------------------------------------------
-- Every habitat segment becomes one bound for each stream it drains through:
--   * its own stream: itself and everything below it (lower local code, or the
--     same local code, the same blue line key and a measure at or below its own)
--   * each parent stream (each wscode ancestor): everything below the
--     confluence of the tributary leading to it, which is the next level of the
--     habitat segment's wscode.
-- Only the highest bound on each stream matters, so the bounds are reduced to
-- one per species, source and wscode.

begin;

truncate bcfishpass.streams_migration_bounds;

insert into bcfishpass.streams_migration_bounds (
  wscode,
  species_code,
  source,
  bound,
  blue_line_key,
  measure
)

with habitat_codes as (
  -- streams_habitat_linear codes: 1 modelled, 2 modelled and known, 3 known
  -- (negative codes - known non habitat, mining altered - are not habitat here)
  select h.segmented_stream_id, x.species_code, x.code
  from bcfishpass.streams_habitat_linear h
  cross join lateral (values
    ('CH', greatest(h.spawning_ch, h.rearing_ch)),
    ('CM', h.spawning_cm),
    ('CO', greatest(h.spawning_co, h.rearing_co)),
    ('PK', h.spawning_pk),
    ('SK', greatest(h.spawning_sk, h.rearing_sk)),
    ('ST', greatest(h.spawning_st, h.rearing_st))
  ) as x(species_code, code)
  where x.code in (1, 2, 3)
),

habitat_sources as (
  select segmented_stream_id, species_code, 'modelled' as source from habitat_codes where code in (1, 2)
  union all
  select segmented_stream_id, species_code, 'known' as source from habitat_codes where code in (2, 3)
),

habitat as (
  select
    h.species_code,
    h.source,
    s.blue_line_key,
    s.wscode_ltree,
    s.localcode_ltree,
    s.downstream_route_measure
  from habitat_sources h
  inner join bcfishpass.streams s on h.segmented_stream_id = s.segmented_stream_id
  where s.wscode_ltree is not null
    and s.localcode_ltree is not null
),

bounds as (
  -- own stream
  select
    species_code,
    source,
    wscode_ltree as wscode,
    localcode_ltree as bound,
    blue_line_key,
    downstream_route_measure as measure
  from habitat
  union all
  -- parent streams: ancestor wscode, bounded by the confluence position
  select
    h.species_code,
    h.source,
    subpath(h.wscode_ltree, 0, n) as wscode,
    subpath(h.wscode_ltree, 0, n + 1) as bound,
    null::integer as blue_line_key,
    null::double precision as measure
  from habitat h
  cross join lateral generate_series(1, nlevel(h.wscode_ltree) - 1) as n
)

-- highest bound per species, source and stream. On a tie, the own-stream bound (with a measure) wins.
select distinct on (species_code, source, wscode)
  wscode,
  species_code,
  source,
  bound,
  blue_line_key,
  measure
from bounds
order by species_code, source, wscode, bound desc, measure desc nulls last;

commit;

analyze bcfishpass.streams_migration_bounds;
