#!/bin/bash
# This script copies the version from docker-compose.yml to config.json.

app_name=$1
old_version=$2

# find all docker-compose files under apps/$app_name (there should be only one)
docker_compose_files=$(find apps/$app_name/$old_version -name docker-compose.yml)

for docker_compose_file in $docker_compose_files
do
	# Assuming that the app version will be from the first docker image
	first_service=$(yq '.services | keys | .[0]' $docker_compose_file)

	image=$(yq .services.$first_service.image $docker_compose_file)

	# Use the default value when the image is set as ${VAR:-<image>:<version>}
	if [[ "$image" =~ ^\$\{[A-Za-z_][A-Za-z0-9_]*:-(.+)\}$ ]]; then
	  image=${BASH_REMATCH[1]}
	fi

	# Fall back to the IMAGE set in scripts/init.sh when the compose file uses a variable (e.g. ${IMAGE})
	init_script=apps/$app_name/$old_version/scripts/init.sh
	if [[ "$image" != *":"* && -f "$init_script" ]]; then
	  image=$(grep -m1 -E '^IMAGE=' "$init_script" | cut -d "=" -f2- | tr -d "\"'")
	fi

	# Only apply changes if the format is <image>:<version>
	if [[ "$image" == *":"* ]]; then
	  version=$(cut -d ":" -f2- <<< "$image")

	  # Trim the "v" prefix
	  trimmed_version=${version/#"v"}

      target_version=$trimmed_version
      if [[ "$app_name" == "vllm" ]]; then
        case "$image" in
          vllm/vllm:*|vllm/vllm-openai:*|1panel/vllm:*) target_version="nvidia-$trimmed_version" ;;
          intel/llm-scaler-vllm:*) target_version="intel-$trimmed_version" ;;
          quay.io/ascend/vllm-ascend:*) target_version="ascend-$trimmed_version" ;;
          1panel/vllm-gb10-dual-node:*)
            target_version="nvidia-$trimmed_version"
            sed -i "s|^DSPARK_VLLM_IMAGE=.*|DSPARK_VLLM_IMAGE=$image|" "apps/$app_name/$old_version/.env" || exit 1
            ;;
        esac
      fi

      # AI Gateway variants share one image tag; keep the PostgreSQL directory suffix.
      if [[ "$app_name" == "ai-gateway" && "$old_version" == *-postgres ]]; then
        target_version="$trimmed_version-postgres"
      fi

      # InfluxDB 3 uses a "-core" image tag suffix (e.g. 3.12.0-core)
      if [[ "$app_name" == "influxdb" && "$trimmed_version" == *-core ]]; then
        target_version="${trimmed_version%-core}"
      fi

      if [[ "$app_name" == "searxng" ]]; then
        if [[ "$version" =~ ^([0-9]{4}\.[0-9]{1,2}\.[0-9]{1,2})-[0-9a-f]{8,40}$ ]]; then
          target_version="${BASH_REMATCH[1]}"
        else
          printf 'Invalid SearXNG image tag: %s\n' "$version" >&2
          exit 1
        fi
        if [[ "$target_version" == "$old_version" ]]; then
          continue
        fi
        if [[ -e "apps/$app_name/$target_version" ]]; then
          printf 'SearXNG version directory already exists: %s\n' "$target_version" >&2
          exit 1
        fi
      fi

      mv apps/$app_name/$old_version apps/$app_name/$target_version
    fi
done
