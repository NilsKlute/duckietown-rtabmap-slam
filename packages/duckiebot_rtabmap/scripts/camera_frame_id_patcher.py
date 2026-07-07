#!/usr/bin/env python3
# The virtual duckiebot's camera driver publishes Image/CameraInfo with an empty
# header.frame_id, which breaks tf-based lookups (rtabmap needs a real frame name
# to find the camera's position in the tf tree). This relay fills it in and
# republishes, since there's no camera_node parameter to fix it at the source.
import rospy
from sensor_msgs.msg import Image, CameraInfo

FRAME_ID = "myduckiebot/camera_optical_frame"


def make_relay(msg_type, out_topic):
    pub = rospy.Publisher(out_topic, msg_type, queue_size=10)

    def callback(msg):
        msg.header.frame_id = FRAME_ID
        pub.publish(msg)

    return callback


if __name__ == "__main__":
    rospy.init_node("camera_frame_id_patcher")
    rospy.Subscriber("/myduckiebot/camera_node/image/raw", Image,
                      make_relay(Image, "/myduckiebot/camera_node/image/raw_framed"),
                      queue_size=10)
    rospy.Subscriber("/myduckiebot/camera_node/camera_info", CameraInfo,
                      make_relay(CameraInfo, "/myduckiebot/camera_node/camera_info_framed"),
                      queue_size=10)
    rospy.spin()
