# Monocular RTAB-Map SLAM for Duckietown

Monocular [RTAB-Map](https://introlab.github.io/rtabmap/) SLAM for a Duckiebot. This container
**builds a map** of a Duckietown from a single camera and, at run time, **localizes against
that map** — publishing the loop-closure-corrected pose that the navigation stack drives on.

It is the SLAM companion to
[**duckietown-graph-navigation**](https://github.com/NilsKlute/duckietown-graph-navigation)
(the graph-based navigation pipeline). In SLAM mode that stack does not localize on its own —
it subscribes to `/rtabmap/localization_pose`, which **this** container produces. The two run
side by side.

> **Status:** research code from a Master's course project (Autonomous Vision Group,
> University of Tübingen, SS 2026). Wired for the **virtual** Duckiebot (`myduckiebot`) in the
> Duckiematrix simulator; loop closures are added by hand (see [Limitations](#limitations)).

---

## Why monocular RTAB-Map

A single Duckiebot camera gives no metric scale, and pure monocular visual odometry drifts
badly on planar, low-parallax driving. So this pipeline:

- **turns RTAB-Map's own visual odometry off** and feeds it **external wheel odometry**
  (`deadreckoning_node/odom`) for metric scale, while
- **keeping RTAB-Map's visual bag-of-words loop closures** to correct accumulated drift.

RTAB-Map decouples local tracking from global loop closure, which is what makes this split
possible. (Monocular VINS-Mono was also evaluated but failed to recover scale under planar
driving — hence RTAB-Map + wheel odometry.)

---

## How it works

```
camera (RGB) ─┐
              ├─► rtabmap ──► /rtabmap/localization_pose ──► navigation stack (graph planner)
wheel odom ───┘   (+ TF, corrected odometry)
```

- **Monocular RGB only** — no depth, no visual odometry. Scale comes from wheel odometry.
- **`camera_frame_id_patcher.py`** — the virtual camera publishes an empty `header.frame_id`,
  which breaks tf lookups; this relay fills in a real frame name and republishes
  (`…/image/raw` → `…/image/raw_framed`).
- The map is a single RTAB-Map database at `/home/duckie/output/pose_graph/rtabmap.db`.

### Topics

| Direction | Topic | Notes |
|---|---|---|
| in | `/myduckiebot/camera_node/image/raw` (+ `camera_info`) | patched to `…_framed` for tf |
| in | `/myduckiebot/deadreckoning_node/odom` | wheel odometry, provides metric scale |
| out | `/rtabmap/localization_pose` | corrected pose consumed by the navigation stack |
| out | TF + corrected odometry | `publish_tf_odom` |

---

## Prerequisites

Standard Duckietown project (distro **`ente`**, ROS Noetic). Follow the official docs for
setup — see the [Duckietown manual](https://docs.duckietown.com/). Key dependency:
`ros-noetic-rtabmap-ros` (installed in the image; see [`dependencies-apt.txt`](dependencies-apt.txt)).

You also need a running Duckiebot providing the camera and `deadreckoning_node/odom` topics —
in practice, the virtual `myduckiebot` brought up by the
[navigation stack](https://github.com/NilsKlute/SLAM_and_EKF_Navigation_Duckietown#in-simulation).

## Build

```bash
git clone https://github.com/NilsKlute/duckietown-rtabmap-slam.git
cd duckietown-rtabmap-slam
dts devel build -f
```

---

## Usage

Two launchers — one to **build** a map, one to **localize** against it.

### 1. Mapping (`default` launcher)

Drive the town while this records a map. It starts a fresh database each run
(`--delete_db_on_start`) and writes to `/home/duckie/output/pose_graph/rtabmap.db`.

```bash
dts devel run -R myduckiebot
```

Drive a few laps (teleop in the Duckiematrix), revisiting places so RTAB-Map has chances to
close loops.

### 2. Close loops by hand

Monocular RTAB-Map can't geometrically verify loop closures without metric 3D points, so
open the recorded database in **`rtabmap-databaseViewer`** on the host, add/confirm loop
closures at revisited landmarks, and save. Keep the corrected `rtabmap.db`.

### 3. Localization (`localization` launcher)

With the corrected database in place, run localization mode — it loads the existing map,
matches the live camera + wheel odometry against it, and publishes the corrected pose. It does
**not** rebuild the database.

```bash
dts devel run -R myduckiebot -L localization
```

Now start the navigation stack in SLAM mode ([see its README](https://github.com/NilsKlute/SLAM_and_EKF_Navigation_Duckietown#running-it)); it will consume `/rtabmap/localization_pose`.

### 4. Export a pose graph for the planner

The navigation planner plans over a `.g2o` pose graph, not the raw database. Export it with:

```bash
packages/duckiebot_rtabmap/scripts/export_pose_graph.sh /home/duckie/output/pose_graph/rtabmap.db
```

Copy the resulting `.g2o` into the navigation repo
(`packages/navigation/config/graph_planner_node/manual_SLAM_loop_*.g2o`).

---

## Limitations

- **Manual loop closure.** Monocular tracking has no metric 3D points for geometric
  verification, so loop closures are added by hand in `rtabmap-databaseViewer`.
- **Simulation-wired.** Topics and frames are hardcoded for the virtual `myduckiebot`; the
  `camera_frame_id_patcher` is a sim workaround. Real-robot use needs topic/frame changes.
- **Map handling is a work in progress.** The corrected `rtabmap.db` is currently baked into
  the image as a temporary workaround for volume-mount passthrough (see the note in the
  [`Dockerfile`](Dockerfile)); a clean mount-based flow is the intended fix.

---

## Credits

SLAM mapping & localization by **Nils Klute**, part of a three-person course project — see the
[navigation repository](https://github.com/NilsKlute/SLAM_and_EKF_Navigation_Duckietown) for
the full team, technical report, and results.

Built from the Duckietown [`template-ros`](https://github.com/duckietown/template-ros); uses
[RTAB-Map](https://github.com/introlab/rtabmap). Governed by the **Duckietown Software Terms of
Use v2.0** (see [`LICENSE.pdf`](LICENSE.pdf)); acknowledges the Duckietown Project as its terms
require. Not affiliated with or endorsed by Duckietown.
