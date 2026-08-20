#!/bin/bash
# Скрипт создания namespaces и ролей (RBAC) в кластере Kubernetes

# Останавливать скрипт при ошибках
set -e

echo "=== Шаг 2: Создание пространств имен и ролей RBAC ==="

# 1. Создание пространств имен (Namespaces) для разделения доменов компании
echo "Создание namespaces 'sales' и 'tenants'..."
kubectl create namespace sales --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace tenants --dry-run=client -o yaml | kubectl apply -f -

# 2. Создание ClusterRole для разработчиков (namespace-developer)
# Разработчик может изменять прикладные ресурсы, но права будут ограничены пространством имен через RoleBinding
echo "Создание ClusterRole 'namespace-developer'..."
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: namespace-developer
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log", "pods/status", "services", "endpoints", "configmaps", "secrets", "persistentvolumeclaims"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["apps"]
  resources: ["deployments", "statefulsets", "replicasets", "daemonsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: [""]
  resources: ["events"]
  verbs: ["get", "list", "watch"]
EOF

# 3. Создание ClusterRole для ИБ-Аудиторов (security-auditor)
# Аудитор имеет права просмотра на все ресурсы кластера во всех API-группах (включая секреты)
echo "Создание ClusterRole 'security-auditor'..."
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: security-auditor
rules:
- apiGroups: ["*"]
  resources: ["*"]
  verbs: ["get", "list", "watch"]
EOF

# 4. Создание ClusterRole для техподдержки (support-read-only)
# Доступ только на просмотр прикладных ресурсов. Доступ к secrets и certificates заблокирован (их нет в списке)
echo "Создание ClusterRole 'support-read-only'..."
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: support-read-only
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log", "services", "endpoints", "configmaps"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["apps"]
  resources: ["deployments", "statefulsets", "replicasets"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses"]
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["events"]
  verbs: ["get", "list", "watch"]
EOF

echo "Пространства имен и роли RBAC успешно созданы!"
