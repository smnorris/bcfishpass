-- migration paths: segments on the path from salmon/steelhead habitat to the ocean
BEGIN;

  -- ---------------------------------------------------------------------------
  -- migration paths: output table
  -- ---------------------------------------------------------------------------
  create table bcfishpass.streams_migration (
    segmented_stream_id text primary key,
    migration_ch        integer not null default 0,
    migration_cm        integer not null default 0,
    migration_co        integer not null default 0,
    migration_pk        integer not null default 0,
    migration_sk        integer not null default 0,
    migration_st        integer not null default 0,
    migration_salmon    integer not null default 0,
    migration_salmon_st integer not null default 0
  );

  comment on table bcfishpass.streams_migration is
    'Stream segments on the migration path from spawning or rearing habitat (modelled or known) to the ocean, per species: the habitat segments and everything downstream of them. Codes: 0 not on a path; 1 on a path from modelled habitat only; 2 on paths from modelled and known habitat; 3 on a path from known habitat only. Segments with no row are not on a path. Rebuilt with each model run.';
  comment on column bcfishpass.streams_migration.segmented_stream_id is 'bcfishpass stream segment unique identifier';
  comment on column bcfishpass.streams_migration.migration_ch is 'On the migration path from Chinook spawning/rearing (see table comment for codes)';
  comment on column bcfishpass.streams_migration.migration_cm is 'On the migration path from Chum spawning (see table comment for codes)';
  comment on column bcfishpass.streams_migration.migration_co is 'On the migration path from Coho spawning/rearing (see table comment for codes)';
  comment on column bcfishpass.streams_migration.migration_pk is 'On the migration path from Pink spawning (see table comment for codes)';
  comment on column bcfishpass.streams_migration.migration_sk is 'On the migration path from Sockeye spawning/rearing (see table comment for codes)';
  comment on column bcfishpass.streams_migration.migration_st is 'On the migration path from Steelhead spawning/rearing (see table comment for codes)';
  comment on column bcfishpass.streams_migration.migration_salmon is 'On the migration path from spawning/rearing of any salmon species (CH, CM, CO, PK, SK) (see table comment for codes)';
  comment on column bcfishpass.streams_migration.migration_salmon_st is 'On the migration path from spawning/rearing of any salmon species or Steelhead (see table comment for codes)';


  -- ---------------------------------------------------------------------------
  -- migration paths: staging tables (rebuilt each run, so unlogged)
  -- ---------------------------------------------------------------------------
  create unlogged table bcfishpass.streams_migration_bounds (
    wscode         ltree not null,
    species_code   text not null,
    source         text not null,
    bound          ltree not null,
    primary key (wscode, species_code, source)
  );

  comment on table bcfishpass.streams_migration_bounds is
    'Staging for streams_migration: for each species, habitat source and stream (wscode) that habitat drains through, the highest point on that stream that is on a migration path. Segments on the stream with a lower local code are on the path.';
  comment on column bcfishpass.streams_migration_bounds.wscode is 'FWA watershed code of the stream the bound applies to';
  comment on column bcfishpass.streams_migration_bounds.species_code is 'Species code (CH, CM, CO, PK, SK, ST)';
  comment on column bcfishpass.streams_migration_bounds.source is 'Habitat source: modelled or known';
  comment on column bcfishpass.streams_migration_bounds.bound is 'Local code of the bound: segments on the stream with a lower local code are on the path';

  create unlogged table bcfishpass.streams_migration_measures (
    blue_line_key  integer not null,
    species_code   text not null,
    source         text not null,
    measure        double precision not null,
    primary key (blue_line_key, species_code, source)
  );

  comment on table bcfishpass.streams_migration_measures is
    'Staging for streams_migration: for each species, habitat source and blue line key with habitat, the downstream route measure of the uppermost habitat segment. Segments on the blue line key at or below the measure are on the path.';
  comment on column bcfishpass.streams_migration_measures.blue_line_key is 'FWA blue line key with habitat';
  comment on column bcfishpass.streams_migration_measures.species_code is 'Species code (CH, CM, CO, PK, SK, ST)';
  comment on column bcfishpass.streams_migration_measures.source is 'Habitat source: modelled or known';
  comment on column bcfishpass.streams_migration_measures.measure is 'Downstream route measure of the uppermost habitat segment on the blue line key';

COMMIT;
