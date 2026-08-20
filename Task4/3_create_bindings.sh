#!/bin/bash
# Скрипт создания bindings (связывания пользователей с ролями) в кластере Kubernetes

# Останавливать скрипт при ошибках
set -e

echo "=== Шаг 3: Связывание пользователей с ролями (RoleBindings / ClusterRoleBindings) ==="

# 1. Привязка dev-user к роли разработчика строго в пространстве имен 'sales'
# Мы привязываем ClusterRole через RoleBinding, что автоматически ограничивает область действия прав только этим namespace
echo "Создание RoleBinding для dev-user в namespace 'sales'..."
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: dev-user-sales-developer-binding
  namespace: sales
subjects:
- kind: User
  name: dev-user
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: namespace-developer
  apiGroup: rbac.authorization.k8s.io
EOF

# 2. Привязка sec-user к ClusterRole безопасности на уровне всего кластера
echo "Создание ClusterRoleBinding для sec-user..."
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: sec-user-security-auditor-binding
subjects:
- kind: User
  name: sec-user
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: security-auditor
  apiGroup: rbac.authorization.k8s.io
EOF

echo "Связывание ролей и пользователей завершено успешно!"
