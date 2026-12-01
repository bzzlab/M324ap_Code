#!/bin/bash
set -euo pipefail

# 1. Start the Docker daemon in the background
dockerd > /var/log/dockerd.log 2>&1 &

# 2. Wait until it answers (max ~30s)
for _ in $(seq 1 30); do
    docker info > /dev/null 2>&1 && break
    sleep 1
done
if ! docker info > /dev/null 2>&1; then
    echo "dockerd did not start:" >&2
    cat /var/log/dockerd.log >&2
    exit 1
fi

# 3. Make sure the (possibly freshly mounted) Jenkins home belongs to jenkins
mkdir -p "$JENKINS_HOME"
chown -R jenkins:jenkins "$JENKINS_HOME"

# 4. Run Jenkins in the foreground as user jenkins (PID 1 via exec)
exec runuser -u jenkins -- env HOME="$JENKINS_HOME" \
    java ${JAVA_OPTS:-} -jar /usr/share/java/jenkins.war --httpPort=8080
