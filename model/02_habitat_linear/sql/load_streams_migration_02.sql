-- ---------------------------------------------------------------------------
-- migration paths, step 2 of 2 (per watershed group, after step 1)
-- find the segments of watershed group :wsg that are on a migration path
-- ---------------------------------------------------------------------------
-- A segment is on a path if it is below the bound on its stream (lower local
-- code than the bound for its wscode), or at or below the uppermost habitat on
-- its blue line key (see step 1).
-- The combined columns (salmon, salmon_st) come from the per-species results:
-- the paths from several habitat sets are the union of the paths from each set.

begin;

delete from bcfishpass.streams_migration m
using bcfishpass.streams s
where m.segmented_stream_id = s.segmented_stream_id
  and s.watershed_group_code = :'wsg';

insert into bcfishpass.streams_migration (
  segmented_stream_id,
  migration_ch,
  migration_cm,
  migration_co,
  migration_pk,
  migration_sk,
  migration_st,
  migration_salmon,
  migration_salmon_st
)

with on_path as (
  -- below the bound on a stream the habitat drains through
  select
    b.species_code,
    b.source,
    s.segmented_stream_id
  from bcfishpass.streams s
  inner join bcfishpass.streams_migration_bounds b on s.wscode_ltree = b.wscode
  where s.watershed_group_code = :'wsg'
    and s.localcode_ltree < b.bound
  union all
  -- at or below the uppermost habitat on the same blue line key
  select
    m.species_code,
    m.source,
    s.segmented_stream_id
  from bcfishpass.streams s
  inner join bcfishpass.streams_migration_measures m on s.blue_line_key = m.blue_line_key
  where s.watershed_group_code = :'wsg'
    and s.downstream_route_measure <= m.measure
),

flags as (
  select
    segmented_stream_id,
    bool_or(species_code = 'CH' and source = 'modelled') as ch_m,
    bool_or(species_code = 'CH' and source = 'known')    as ch_k,
    bool_or(species_code = 'CM' and source = 'modelled') as cm_m,
    bool_or(species_code = 'CM' and source = 'known')    as cm_k,
    bool_or(species_code = 'CO' and source = 'modelled') as co_m,
    bool_or(species_code = 'CO' and source = 'known')    as co_k,
    bool_or(species_code = 'PK' and source = 'modelled') as pk_m,
    bool_or(species_code = 'PK' and source = 'known')    as pk_k,
    bool_or(species_code = 'SK' and source = 'modelled') as sk_m,
    bool_or(species_code = 'SK' and source = 'known')    as sk_k,
    bool_or(species_code = 'ST' and source = 'modelled') as st_m,
    bool_or(species_code = 'ST' and source = 'known')    as st_k,
    bool_or(species_code in ('CH', 'CM', 'CO', 'PK', 'SK') and source = 'modelled') as salmon_m,
    bool_or(species_code in ('CH', 'CM', 'CO', 'PK', 'SK') and source = 'known')    as salmon_k,
    bool_or(species_code in ('CH', 'CM', 'CO', 'PK', 'SK', 'ST') and source = 'modelled') as salmon_st_m,
    bool_or(species_code in ('CH', 'CM', 'CO', 'PK', 'SK', 'ST') and source = 'known')    as salmon_st_k
  from on_path
  group by segmented_stream_id
)

-- 1 modelled only, 2 modelled and known, 3 known only, 0 neither
select
  segmented_stream_id,
  case when ch_m and ch_k then 2 when ch_k then 3 when ch_m then 1 else 0 end,
  case when cm_m and cm_k then 2 when cm_k then 3 when cm_m then 1 else 0 end,
  case when co_m and co_k then 2 when co_k then 3 when co_m then 1 else 0 end,
  case when pk_m and pk_k then 2 when pk_k then 3 when pk_m then 1 else 0 end,
  case when sk_m and sk_k then 2 when sk_k then 3 when sk_m then 1 else 0 end,
  case when st_m and st_k then 2 when st_k then 3 when st_m then 1 else 0 end,
  case when salmon_m and salmon_k then 2 when salmon_k then 3 when salmon_m then 1 else 0 end,
  case when salmon_st_m and salmon_st_k then 2 when salmon_st_k then 3 when salmon_st_m then 1 else 0 end
from flags;

commit;
