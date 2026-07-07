#!/bin/bash

# Fetch environment variables and paths set up by the Duckietown base container
source /environment.sh

# Initialize the internal Duckietown launchfile tracking systems
dt-launchfile-init

# YOUR CODE BELOW THIS LINE
# ----------------------------------------------------------------------------

echo "========================================================"
echo "Starting RTAB-Map SLAM Pipeline for localization in Duckietown..."
echo "========================================================"

# Launching rtabmap with dt-exec handles the blocking process cleanly
dt-exec roslaunch --wait duckiebot_rtabmap duckiebot_rtabmap_localization.launch

# ----------------------------------------------------------------------------
# YOUR CODE ABOVE THIS LINE

# Gracefully manage node spin-down routines on container exit
dt-launchfile-join