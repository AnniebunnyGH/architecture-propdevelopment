#!/bin/bash
# Скрипт автоматического создания пользователей Kubernetes с использованием клиентских сертификатов X.509

# Останавливать скрипт при ошибках
set -e
export MSYS_NO_PATHCONV=1

echo "=== Шаг 1: Создание сертификатов для пользователей ==="

# Функция для создания пользователя
create_user_certs() {
    local USERNAME=$1
    local GROUPNAME=$2

    echo "--------------------------------------------------"
    echo "Создание учетных данных для пользователя: $USERNAME (группа: $GROUPNAME)"
    echo "--------------------------------------------------"

    # 1. Удаление старых файлов, если они есть
    rm -f "${USERNAME}.key" "${USERNAME}.csr" "${USERNAME}.crt"
    kubectl delete csr "${USERNAME}" --ignore-not-found=true

    # 2. Генерация приватного ключа
    echo "Генерация приватного ключа..."
    openssl genrsa -out "${USERNAME}.key" 2048

    # 3. Генерация запроса на подпись сертификата (CSR)
    # CN - имя пользователя (Username), O - группа (Group)
    echo "Создание запроса на подпись сертификата (CSR)..."
    openssl req -new -key "${USERNAME}.key" -out "${USERNAME}.csr" -subj "/CN=${USERNAME}/O=${GROUPNAME}"

    # 4. Кодирование CSR в base64 (поддержка macOS и Linux/GitBash)
    # Используем tr -d для удаления переносов строк во всех средах
    local CSR_BASE64=$(cat "${USERNAME}.csr" | base64 | tr -d '\r\n')

    # 5. Отправка CSR в кластер Kubernetes
    echo "Отправка CSR манифеста в Kubernetes..."
    cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: ${USERNAME}
spec:
  request: ${CSR_BASE64}
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - client auth
EOF

    # 6. Одобрение сертификата администратором
    echo "Одобрение CSR администратором кластера..."
    kubectl certificate approve "${USERNAME}"

    # Ожидание генерации сертификата контроллером
    sleep 2

    # 7. Выгрузка подписанного сертификата из Kubernetes
    echo "Скачивание подписанного сертификата..."
    kubectl get csr "${USERNAME}" -o jsonpath='{.status.certificate}' | base64 --decode > "${USERNAME}.crt"

    # 8. Добавление пользователя в локальный kubeconfig
    echo "Настройка kubeconfig credentials..."
    kubectl config set-credentials "${USERNAME}" \
      --client-key="${USERNAME}.key" \
      --client-certificate="${USERNAME}.crt" \
      --embed-certs=true

    # 9. Настройка контекста доступа для пользователя
    echo "Настройка контекста доступа (${USERNAME}-context)..."
    kubectl config set-context "${USERNAME}-context" \
      --cluster=minikube \
      --user="${USERNAME}"

    echo "Пользователь $USERNAME успешно настроен!"
}

# Создаем двух пользователей:
# 1. dev-user из группы разработчиков домена продаж (sales-group)
create_user_certs "dev-user" "sales-group"

# 2. sec-user из группы ИБ-аудиторов (security-group)
create_user_certs "sec-user" "security-group"

echo "=================================================="
echo "Создание пользователей завершено успешно!"
echo "Доступные контексты:"
echo "- dev-user-context (Разработчик)"
echo "- sec-user-context (ИБ-Аудитор)"
echo "=================================================="
