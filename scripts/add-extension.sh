#!/bin/bash
set -x
source .env

RELEASE_NAMESPACE="${RELEASE_NAMESPACE:-arc-osm-system}"
EXTENSION_NAME="${EXTENSION_NAME:-osm}"
EXTENSION_SETTINGS=$1
RELEASE_TRAIN="${RELEASE_TRAIN:-staging}"
API_VERSION="${API_VERSION:-2021-05-01}"

az account set --subscription="$SUBSCRIPTION"

az rest --method get --headers "{\"Authorization\": \"Bearer $ACCESS_TOKEN\"}" --uri "$ARC_API_URL/subscriptions/$SUBSCRIPTION/extensionTypeRegistrations/microsoft.openservicemesh/versions/$EXTENSION_TAG?api-version=$API_VERSION" -o json

az rest --method get --headers "{\"Authorization\": \"Bearer $ACCESS_TOKEN\"}" --uri "$ARC_API_URL/subscriptions/$SUBSCRIPTION/extensionTypeRegistrations/microsoft.openservicemesh/packageConfigurations/microsoft.openservicemesh20220214?api-version=2021-05-01" -o json

az rest --method get --headers "{\"Authorization\": \"Bearer $ACCESS_TOKEN\"}" --uri "$ARC_API_URL/subscriptions/$SUBSCRIPTION/extensionTypeRegistrations/microsoft.openservicemesh?api-version=2021-05-01" -o json

REGISTRATION=$(az rest --method get --headers "{\"Authorization\": \"Bearer $ACCESS_TOKEN\"}" --uri "$ARC_API_URL/subscriptions/$SUBSCRIPTION/extensionTypeRegistrations/microsoft.openservicemesh?api-version=2021-05-01" -o json)

echo "CI subscription: $SUBSCRIPTION"

for field in adminSubscriptions internalTestSubscriptions; do
  if echo "$REGISTRATION" | jq -e --arg sub "$SUBSCRIPTION" --arg field "$field" '(.[$field] // []) | index($sub) != null' >/dev/null; then
    echo "$field: MATCH"
  else
    echo "$field: NO MATCH"
  fi
done

# confirm
helm ls --all --all-namespaces

if [[ -z "$EXTENSION_SETTINGS" ]]; then
   az k8s-extension create \
      --cluster-name $CLUSTERNAME \
      --resource-group $RESOURCEGROUP \
      --cluster-type connectedClusters \
      --extension-type Microsoft.openservicemesh \
      --scope cluster \
      --release-train $RELEASE_TRAIN \
      --name $EXTENSION_NAME \
      --release-namespace $RELEASE_NAMESPACE \
      --version $EXTENSION_TAG \
      --auto-upgrade-minor-version false \
      --config Azure.enableMonitoring=true \
      --verbose
else
   az k8s-extension create \
      --cluster-name $CLUSTERNAME \
      --resource-group $RESOURCEGROUP \
      --cluster-type connectedClusters \
      --extension-type Microsoft.openservicemesh \
      --scope cluster \
      --release-train $RELEASE_TRAIN \
      --name $EXTENSION_NAME \
      --release-namespace $RELEASE_NAMESPACE \
      --version $EXTENSION_TAG \
      --auto-upgrade-minor-version false \
      --config Azure.enableMonitoring=true \
      --configuration-settings-file $EXTENSION_SETTINGS \
      --verbose
fi

if [[ $? -ne 0 ]]; then
   echo "Failed to add OSM extension to cluster $CLUSTERNAME in resource group $RESOURCEGROUP"
   kubectl events -n $RELEASE_NAMESPACE
   exit 1
else
   echo "Successfully added OSM extension to cluster $CLUSTERNAME in resource group $RESOURCEGROUP"
fi
