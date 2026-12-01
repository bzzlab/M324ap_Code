#!/usr/bin/bash
# Attention:
# Change CRLF (Windows) to LF (Unix on AWS) in your Editor
#
# Usage: ./03_run.sh           # keep existing Jenkins data
#        ./03_run.sh --reset   # wipe Jenkins home and inner Docker data first
set -euo pipefail

# Set variable PARAMS
PARAMS='01_params.sh'
# check if PARAMS is set else exit
if [ ! -f "$PARAMS" ]; then
    echo "$PARAMS does not exist!"
    exit 1
fi
# import PARAMS
source "$PARAMS"

home_vol="${container3}_home"
docker_vol="${container3}_docker"

# remove old container (if any)
docker rm -f "$container3" > /dev/null 2>&1 || true

# optionally start from scratch (replaces 'rm -rf $HOME/jenkins_home')
if [[ "${1:-}" == "--reset" ]]; then
    echo "Remove old volumes .."
    docker volume rm -f "$home_vol" "$docker_vol" > /dev/null
fi

# run image (detached; Jenkins + dockerd are started by the entrypoint)
echo "run now container"
docker run -d --init --privileged --name "$container3" \
  --restart unless-stopped \
  -p 8083:8080 \
  -p 50003:50000 \
  -v "$home_vol":/var/jenkins_home \
  -v "$docker_vol":/var/lib/docker \
  "$image3"

# wait for Jenkins (max ~3 min) and show the initial admin password
echo "Waiting for Jenkins to start .."
for _ in $(seq 1 90); do
    if [ -z "$(docker ps -q -f name="^${container3}$")" ]; then
        echo "Container stopped unexpectedly:" >&2
        docker logs --tail 50 "$container3" >&2
        exit 1
    fi
    if docker exec "$container3" test -f /var/jenkins_home/secrets/initialAdminPassword 2> /dev/null; then
        break
    fi
    sleep 2
done

echo "Initial admin password:"
docker exec "$container3" cat /var/jenkins_home/secrets/initialAdminPassword || true
echo "Jenkins: http://<host>:8083"

# optional checks / shell:
#   docker exec -u jenkins "$container3" docker ps
#   docker exec -it "$container3" bash
