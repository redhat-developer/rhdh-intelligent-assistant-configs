#!/usr/bin/env bash
#
#
# Copyright Red Hat
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

set -euo pipefail

base_url="${1:-http://localhost:8080}"
config=$(curl -fsS "${base_url%/}/v1/config" | jq -e '.configuration')

failures=0

check_config() {
  if jq -e "$2" <<< "$config" >/dev/null; then
    echo "PASS: $1"
  else
    echo "FAIL: $1" >&2
    failures=$((failures + 1))
  fi
}

check_config "notebooks is the default FAISS vector store" '
  .vector_store.default_provider == "notebooks"
  and any(.vector_store.providers[]?; .id == "notebooks" and .type == "faiss")
'
check_config "RHDH profile has a default prompt" '
  .customization.custom_profile.path == "/app-root/rhdh-profile.py"
  and ((.customization.custom_profile.prompts.default // "") | length > 0)
'
check_config "mcp-integration-tools is configured" '
  any(.mcp_servers[]?; .name == "mcp-integration-tools")
'
check_config "feedback is enabled" '.user_data_collection.feedback_enabled == true'
check_config "compaction is enabled" '.compaction.enabled == true'
check_config "question validation shield loaded with the smoke-test model" '
  any(.shields[]?;
    .name == "lightspeed_question_validity"
    and .provider_id == "question_validity"
    and .config.model_id == "smoke-test/placeholder")
'

if (( failures > 0 )); then
  echo "Lightspeed Core config checks failed: ${failures}." >&2
  exit 1
fi

echo "Lightspeed Core loaded the expected smoke-test configuration."
