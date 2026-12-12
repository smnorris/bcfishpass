-- ---------------------------------------------------------------------------
-- migration paths, step 1 of 2 (province wide, after streams_habitat_linear is loaded)
-- build the bounds and measures that step 2 matches stream segments against
-- ---------------------------------------------------------------------------
-- A segment is on the migration path from a habitat segment if either:
--   * bounds: it is on a stream the habitat drains through, below the bound:
--       - the habitat's own stream: below the habitat segment's local code
--       - each parent stream (each wscode ancestor): below the confluence of
--         the tributary leading to it, which is the next level of the habitat
--         segment's wscode
--   * measures: it is on the habitat segment's blue line key, at or below the
--     habitat segment's measure (the habitat segment itself, segments split from
--     the same FWA segment, side channels sharing a wscode and local code, and
--     segments with local codes that do not fit their wscode)
-- These are the two tests FWA_Downstream applies. Only the highest bound per
-- stream and the highest measure per blue line key matter, so each is reduced
-- to one row per species and habitat source.

begin;

truncate bcfishpass.streams_migration_bounds;
truncate bcfishpass.streams_migration_measures;

create temporary table habitat on commit drop as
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
)

select
  h.species_code,
  h.source,
  s.blue_line_key,
  s.wscode_ltree,
  s.localcode_ltree,
  s.downstream_route_measure
from habitat_sources h
inner join bcfishpass.streams s on h.segmented_stream_id = s.segmented_stream_id;

-- bounds: highest bound per species, source and stream
insert into bcfishpass.streams_migration_bounds (
  wscode,
  species_code,
  source,
  bound
)

with bounds as (
  -- own stream
  select
    species_code,
    source,
    wscode_ltree as wscode,
    localcode_ltree as bound
  from habitat
  where wscode_ltree is not null
    and localcode_ltree is not null
  union all
  -- parent streams: ancestor wscode, bounded by the confluence position
  select
    h.species_code,
    h.source,
    subpath(h.wscode_ltree, 0, n) as wscode,
    subpath(h.wscode_ltree, 0, n + 1) as bound
  from habitat h
  cross join lateral generate_series(1, nlevel(h.wscode_ltree) - 1) as n
  where h.wscode_ltree is not null
)

select distinct on (species_code, source, wscode)
  wscode,
  species_code,
  source,
  bound
from bounds
order by species_code, source, wscode, bound desc;

-- measures: highest habitat measure per species, source and blue line key
insert into bcfishpass.streams_migration_measures (
  blue_line_key,
  species_code,
  source,
  measure
)
select
  blue_line_key,
  species_code,
  source,
  max(downstream_route_measure) as measure
from habitat
group by blue_line_key, species_code, source;

commit;

analyze bcfishpass.streams_migration_bounds;
analyze bcfishpass.streams_migration_measures;
