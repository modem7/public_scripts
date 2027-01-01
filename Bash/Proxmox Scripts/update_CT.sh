#!/bin/bash
# update all containers

# list of container ids we need to iterate through
list=$(pct list) || { echo "[Error] Could not list containers" >&2; exit 1; }
containers=$(echo "$list" | tail -n +2 | cut -f1 -d' ')

updated=()
failed=()
skipped=()
shutdowns=()

function update_container() {
  local container=$1
  echo "[Info] Updating $container"
  # to chain commands within one exec we will need to wrap them in bash
  if pct exec "$container" -- bash -c "apt-get update && apt-get upgrade -y && apt-get autoremove -y"; then
    updated+=("$container")
  else
    echo "[Error] Update failed in $container" >&2
    failed+=("$container")
  fi
}

for container in $containers
do
  status=$(pct status "$container")
  if [ "$status" == "status: stopped" ]; then
    echo "[Info] Starting $container"
    if ! pct start "$container"; then
      echo "[Error] Could not start $container" >&2
      failed+=("$container")
      continue
    fi
    echo "[Info] Sleeping 5 seconds"
    sleep 5
    update_container "$container"
    echo "[Info] Shutting down $container"
    pct shutdown "$container" &
    shutdowns+=("$!:$container")
  elif [ "$status" == "status: running" ]; then
    update_container "$container"
  else
    echo "[Warning] Skipping $container ($status)" >&2
    skipped+=("$container")
  fi
done

not_stopped=()
for job in "${shutdowns[@]}"
do
  wait "${job%%:*}" || not_stopped+=("${job#*:}")
done

echo "[Summary] Updated: ${updated[*]:-none}"
echo "[Summary] Failed: ${failed[*]:-none}"
echo "[Summary] Skipped: ${skipped[*]:-none}"
echo "[Summary] Did not shut down: ${not_stopped[*]:-none}"

[ $((${#failed[@]} + ${#not_stopped[@]})) -eq 0 ]
