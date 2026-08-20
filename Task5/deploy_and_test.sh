#!/bin/bash
# Скрипт развертывания подов, сервисов и тестирования сетевых политик (NetworkPolicies)

# Останавливать скрипт при ошибках
set -e

echo "=== Шаг 1: Очистка старых ресурсов (если они есть) ==="
kubectl delete pod front-end-app back-end-api-app admin-front-end-app admin-back-end-api-app isolated-app --ignore-not-found=true
kubectl delete service front-end-app back-end-api-app admin-front-end-app admin-back-end-api-app isolated-app --ignore-not-found=true
kubectl delete networkpolicy non-admin-api-allow admin-api-allow isolated-deny-all --ignore-not-found=true

echo "=== Шаг 2: Развертывание подов и создание сервисов ==="
# Запуск подов с метками и экспонированием портов (автоматически создаются ClusterIP сервисы)
kubectl run front-end-app --image=nginx --labels role=front-end --expose --port 80
kubectl run back-end-api-app --image=nginx --labels role=back-end-api --expose --port 80
kubectl run admin-front-end-app --image=nginx --labels role=admin-front-end --expose --port 80
kubectl run admin-back-end-api-app --image=nginx --labels role=admin-back-end-api --expose --port 80

# Дополнительный 5-й под для тестирования полной изоляции
kubectl run isolated-app --image=nginx --labels role=isolated-service --expose --port 80

echo "Ожидание запуска всех подов (статус Running)..."
kubectl wait --for=condition=Ready pod/front-end-app pod/back-end-api-app pod/admin-front-end-app pod/admin-back-end-api-app pod/isolated-app --timeout=60s

echo "=== Шаг 3: Применение сетевых политик ==="
kubectl apply -f non-admin-api-allow.yaml
kubectl apply -f admin-api-allow.yaml
kubectl apply -f isolated-deny-all.yaml

echo "Ожидание применения политик..."
sleep 3

echo "=== Шаг 4: Тестирование доступности сетевого трафика ==="
echo "--------------------------------------------------"

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0;0m'

# Функция проверки связи с помощью временного пода alpine с нужной меткой
test_connection() {
    local SRC_ROLE=$1   # Метка отправителя (например, "front-end")
    local DST_SVC=$2    # Имя целевого сервиса (например, "back-end-api-app")
    local EXPECTED=$3   # Ожидаемый результат ("allow" или "deny")

    # Генерируем уникальное имя для тестового пода
    local TEST_POD_NAME="test-conn-${SRC_ROLE}-${RANDOM}"

    # Запускаем временный под alpine с меткой отправителя и выполняем wget
    # Используем --restart=Never и --rm для автоматической очистки пода
    if kubectl run "$TEST_POD_NAME" --rm -i --restart=Never --image=alpine --labels="role=${SRC_ROLE}" -- wget -qO- --timeout=2 "http://${DST_SVC}" > /dev/null 2>&1; then
        local RESULT="allow"
    else
        local RESULT="deny"
    fi

    if [ "$RESULT" = "$EXPECTED" ]; then
        echo -e "[ ${GREEN}OK${NC} ] Доступ с ролью '${SRC_ROLE}' к http://${DST_SVC}: ${RESULT} (Ожидалось: ${EXPECTED})"
    else
        echo -e "[ ${RED}FAIL${NC} ] Доступ с ролью '${SRC_ROLE}' к http://${DST_SVC}: ${RESULT} (Ожидалось: ${EXPECTED})"
    fi
}

# 1. Проверка разрешенных связей (внутри своих пар)
test_connection "front-end" "back-end-api-app" "allow"
test_connection "admin-front-end" "admin-back-end-api-app" "allow"

# 2. Проверка запрещенных связей (кросс-доступ)
test_connection "front-end" "admin-back-end-api-app" "deny"
test_connection "admin-front-end" "back-end-api-app" "deny"

# 3. Проверка полной изоляции нового сервиса (isolated-app)
test_connection "front-end" "isolated-app" "deny"
test_connection "admin-front-end" "isolated-app" "deny"

echo "--------------------------------------------------"
echo "Тестирование сетевых политик завершено!"
