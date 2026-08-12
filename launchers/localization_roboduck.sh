#!/bin/bash

# Fetch environment variables and paths set up by the Duckietown base container
source /environment.sh

# Initialize the internal Duckietown launchfile tracking systems
dt-launchfile-init

# YOUR CODE BELOW THIS LINE
# ----------------------------------------------------------------------------

echo "========================================================"
echo "Starting RTAB-Map SLAM Pipeline for localization on the REAL robot (roboduck)..."
echo "========================================================"

# Off-board run over WiFi against roboduck's ROS master. The .local (mDNS) name and
# hostname-based advertising are both flaky here: they cause "could not contact
# master" and minutes-long reverse-handshake timeouts. Fix both by working in raw
# IPs:
#   1) Pin ROS_MASTER_URI to the master's IP - no mDNS on the contact path.
#   2) Advertise ourselves by IP: unset ROS_HOSTNAME (the entrypoint sets it to
#      'ThinkPad', which takes precedence over ROS_IP and roboduck can't resolve)
#      and set ROS_IP to our source IP toward the master, so the robot can open
#      reverse connections to us with no name resolution at all.
# Derived in python3 (this slim container lacks ip/ping); leaves env untouched if
# resolution fails. Sanity-check the printed ROS_IP is a real WiFi IP (10.x /
# 192.168.x), NOT 172.x/127.x - a 172.x would mean a Docker bridge the robot can't
# reach, and you'd need host networking.
if [ -n "${ROS_MASTER_URI:-}" ]; then
  eval "$(python3 -c "
import os, socket, sys
from urllib.parse import urlparse
try:
    u = urlparse(os.environ['ROS_MASTER_URI'])
    ip = socket.gethostbyname(u.hostname)
    port = u.port or 11311
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.connect((ip, port))
    print(f'export ROS_MASTER_URI=http://{ip}:{port}')
    print('unset ROS_HOSTNAME')
    print(f'export ROS_IP={s.getsockname()[0]}')
except Exception as e:
    sys.stderr.write(f'ROS net setup skipped: {e}\n')
")"
  echo "ROS_MASTER_URI=${ROS_MASTER_URI}  ROS_IP=${ROS_IP:-<unset>}  (ROS_HOSTNAME unset)"
fi

# Launching rtabmap with dt-exec handles the blocking process cleanly
dt-exec roslaunch --wait duckiebot_rtabmap duckiebot_rtabmap_localization_roboduck.launch

# ----------------------------------------------------------------------------
# YOUR CODE ABOVE THIS LINE

# Gracefully manage node spin-down routines on container exit
dt-launchfile-join
