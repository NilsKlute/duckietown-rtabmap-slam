#!/usr/bin/env python3
# The duckiebot's camera driver publishes Image/CameraInfo with an empty
# header.frame_id, which breaks tf-based lookups (rtabmap needs a real frame name
# to find the camera's position in the tf tree). This relay fills it in and
# republishes, since there's no camera_node parameter to fix it at the source.
# This holds for BOTH the virtual myduckiebot AND the real roboduck - the real
# camera_node also publishes frame_id: '' - so the robot namespace is passed in
# via the private "~veh" param and every topic/frame is built from it.
import rospy
from sensor_msgs.msg import Image, CameraInfo


def make_relay(msg_type, out_topic, frame_id):
    pub = rospy.Publisher(out_topic, msg_type, queue_size=10)

    def callback(msg):
        msg.header.frame_id = frame_id
        pub.publish(msg)

    return callback


if __name__ == "__main__":
    rospy.init_node("camera_frame_id_patcher")
    veh = rospy.get_param("~veh", "myduckiebot")
    frame_id = "{}/camera_optical_frame".format(veh)

    rospy.Subscriber("/{}/camera_node/image/raw".format(veh), Image,
                      make_relay(Image, "/{}/camera_node/image/raw_framed".format(veh), frame_id),
                      queue_size=10)
    rospy.Subscriber("/{}/camera_node/camera_info".format(veh), CameraInfo,
                      make_relay(CameraInfo, "/{}/camera_node/camera_info_framed".format(veh), frame_id),
                      queue_size=10)
    rospy.spin()
