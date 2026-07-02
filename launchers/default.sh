#!/bin/bash

# Fetch environment variables and paths set up by the Duckietown base container
source /environment.sh

# Initialize the internal Duckietown launchfile tracking systems
dt-launchfile-init

# YOUR CODE BELOW THIS LINE
# ----------------------------------------------------------------------------

# NOTE: DT_PROJECT_PATH points to the absolute directory of your template root inside the container.
# We pass the config file path dynamically as an argument to our custom roslaunch file.

echo "========================================================"
echo "Starting VINS-Fusion Pipeline for mapping Duckietown..."
echo "Configuration Path: ${CONFIG_PATH}"
echo "========================================================"

# Launching VINS with dt-exec handles the blocking process cleanly
dt-exec roslaunch --wait vins duckiebot_vins.launch

# ----------------------------------------------------------------------------
# YOUR CODE ABOVE THIS LINE

# Gracefully manage node spin-down routines on container exit
dt-launchfile-join