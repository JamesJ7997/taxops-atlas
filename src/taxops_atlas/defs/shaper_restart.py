from dagster import (
    AssetSensor,
    AssetSelection,
    RunRequest,
    sensor,
    DagsterEventType,
)

# Define your selection criteria
my_assets_selection = (
    AssetSelection.groups("bronze_seeds") | 
    AssetSelection.key_prefixes("staging", "silver", "gold")
)

@sensor(job=restart_shaper_job) # Replace with your job name
def shaper_restart_sensor(context):
    # This sensor will track the selection. 
    # It checks if any assets in the selection have materialized 
    # since the last sensor tick.
    
    # We use a standard AssetSensor here
    pass 

# The cleaner way to write the sensor using the specific AssetSensor class
shaper_restart_sensor = AssetSensor(
    name="shaper_restart_sensor",
    asset_selection=my_assets_selection,
    job_name="restart_shaper_job", # The job containing the restart asset
    minimum_interval_seconds=60,   # Avoid over-triggering
)


# Keep your definitions separate
@asset(
    key_prefix=["utilities"],
    group_name="utilities",
    description="Restart Shaper container.",
)
def shaper_restart(context: AssetExecutionContext):
    import docker
    context.log.info("Restarting Shaper container")
    client = docker.from_env()
    container = client.containers.get("taxops_shaper")
    container.restart(timeout=10)
    context.log.info("✅ Shaper restarted")


# 2. Define the selection logic for the Job instead of the asset
selection = (
    AssetSelection.groups("bronze_seeds") | 
    AssetSelection.key_prefixes("staging", "silver", "gold")
)

# 3. Define a job that runs this restart logic whenever those assets update
restart_job = define_asset_job(
    name="restart_shaper_job",
    selection=selection, # This is where selection belongs
)

# 4. Use a Sensor to trigger the job when the selection changes
# (This is the standard, clean way to restart containers after pipeline runs)