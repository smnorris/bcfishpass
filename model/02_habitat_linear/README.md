# Linear habitat model

Identify stream with the potential to support spawning or rearing activity for select species, based on:

- connectivity (access model)
- gradient
- modelled channel width or modelled discharge
- local/traditional knowledge


## Parameters

Two parameter files control model processing:

- `parameters_habitat_method.csv` - lists the watershed groups to be processed, and whether discharge or channel width will be used to determine stream habitat potential for the given watershed group.

- `parameters_habitat_thresholds` - lists the species to be modelled and the gradient, channel width and/or discharge thresholds used to determine stream habitat potential.

Using files provided in subfolders in `parameters` as a guide, place parameters files in the root `parameters` folder and edit as required.


## Modify models / add models

To modify models beyond what is provided in the parameters files, edit `sql/model_habitat_<spp>.sql` as required.
To add a new model, create a new file for the species of interest `sql/model_habitat_<spp>.sql`	and adapt existing model queries as required.


## Add areas of known spawning/rearing

Stream known to support spawning/rearing can be noted in `bcfishpass/data/user_habitat_classification.csv` and will be coded as such in model output.


## Migration paths

`bcfishpass.streams_migration` holds the stream segments on the migration path from salmon and steelhead
spawning/rearing habitat (modelled or known) to the ocean, per species and for any salmon / any salmon or steelhead.
Codes: 1 path from modelled habitat only, 2 paths from modelled and known habitat, 3 path from known habitat only.

The load runs in two steps after `streams_habitat_linear` is loaded:

- `sql/load_streams_migration_01.sql` (province wide): builds two small staging tables:
  - `bcfishpass.streams_migration_bounds`: for each species, habitat source and stream that the habitat drains through,
    the highest point on that stream that is on a path. Each habitat segment gives one such point on its own stream
    (its local code) and one on each parent stream (the confluence of the tributary leading to it, taken from the
    segment's watershed code). Only the highest point per stream is kept.
  - `bcfishpass.streams_migration_measures`: for each species, habitat source and blue line key with habitat, the
    measure of the uppermost habitat segment.
- `sql/load_streams_migration_02.sql` (per watershed group): segments below the point on their stream, or at or below
  the measure on their blue line key, are on the path. These are the two tests `FWA_Downstream` applies.

Re-running step 2 for a single watershed group is valid only if step 1 is current.


## Run the models

	./habitat_linear.sh


## Outputs

See docs