#!/bin/bash

az account set --subscription="$SUBSCRIPTION" 2>&1

echo "KUBECONFIG=$KUBECONFIG"
kubectl config current-context
az account show --query '{user:user,tenantId:tenantId}' -o json
kubectl get nodes

# enable connected cluster
az connectedk8s connect -n "$CLUSTERNAME" -g "$RESOURCEGROUP" -l "$REGION" 2>&1
