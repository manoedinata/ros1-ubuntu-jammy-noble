#!/bin/bash
set -e

# Check if ROS2 source list exists, if not add it
function main() {
    # Load OS information
    . /etc/os-release

    if [ $UBUNTU_CODENAME != "jammy" ] && [ $UBUNTU_CODENAME != "noble" ]; then
        echo "ERROR: This script only supports Ubuntu Jammy or Noble!"
        exit 1
    fi

    if [ ! -f /etc/apt/sources.list.d/ros2.sources ]; then
        echo "ERROR: ROS2 source list not found!"
        echo "Please read the instructions at: "
        echo
        echo "    https://docs.ros.org/en/humble/Installation/Alternatives/Ubuntu-Development-Setup.html#add-the-ros-2-apt-repository"
        echo
        echo "to add the ROS2 source list."
        exit 1
    fi

    if [ $(rosversion -d) == "noetic" ]; then
        echo "ROS Noetic is already installed!"
        exit 0
    fi

    sudo apt update
    sudo apt install -y python3-rosdep python3-rosinstall-generator python3-vcstools python3-vcstool build-essential cmake python3-pip

    # Initialize rosdep
    if [ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]; then
        sudo rosdep init
    fi
    rosdep update

    if [ ! -d ~/ros_catkin_ws ]; then
        mkdir -p ~/ros_catkin_ws/src
        cd ~/ros_catkin_ws

        # Generate the rosinstall file for Noetic Desktop Full
        rosinstall_generator desktop --rosdistro noetic --deps --tar >noetic-desktop.rosinstall

        # Download the sources
        vcs import src <noetic-desktop.rosinstall
    fi
    cd ~/ros_catkin_ws

    # Install dependencies
    if [ $UBUNTU_CODENAME == "jammy" ]; then
        sudo apt-get install -y libboost1.74-dev libboost-thread1.74.0 libboost-thread1.74-dev libboost-thread-dev \
            libboost-filesystem1.74* libgazebo-dev libgazebo11 liborocos-kdl-dev liborocos-kdl1.5
    elif [ $UBUNTU_CODENAME == "noble" ]; then
        sudo apt-get install -y libboost-thread1.74.0 libboost-thread-dev \
            libboost-filesystem1.74.0 liborocos-kdl-dev liborocos-kdl1.5
    fi

    rosdep install --from-paths ./src --ignore-packages-from-source --rosdistro noetic --os=ubuntu:focal -y \
        --skip-keys="libboost-dev libboost-thread libboost-filesystem-dev libboost-filesystem hddtemp liborocos-kdl libgazebo11-dev gazebo11"

    # Replace rosconsole to fix build issues
    rm -rf src/rosconsole

    if [ $UBUNTU_CODENAME == "jammy" ]; then
        BRANCH="noetic-jammy"
    elif [ $UBUNTU_CODENAME == "noble" ]; then
        BRANCH="noetic-noble"
    fi

    git clone --depth=1 -b $BRANCH https://github.com/manoedinata/rosconsole.git src/rosconsole

    # Build and install
    sudo ./src/catkin/bin/catkin_make_isolated -j16 \
        --install --install-space /opt/ros/noetic \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/opt/ros/noetic

    cd ~/
    sudo rm -rf ~/ros_catkin_ws

    echo "source /opt/ros/noetic/setup.bash" >>~/.bashrc
    source ~/.bashrc

    echo
    echo "ROS2 Noetic installation completed successfully!"
    echo "Enjoy!"
    echo
}

# Execute the main function
main
