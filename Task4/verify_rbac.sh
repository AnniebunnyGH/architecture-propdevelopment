#!/bin/bash
# Скрипт автоматического тестирования правил RBAC с помощью kubectl auth can-i

echo "=== Запуск проверки прав доступа RBAC ==="
echo "Проверка будет выполняться от имени созданных контекстов."
echo "--------------------------------------------------"

# Цвета для вывода
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0;0m' # No Color

# Вспомогательная функция проверки
# Параметры: context, action, resource, namespace, expected_result
check_permission() {
    local CONTEXT=$1
    local ACTION=$2
    local RES=$3
    local NS=$4
    local EXPECTED=$5

    # Выполняем проверку
    local RESULT=$(kubectl auth can-i "${ACTION}" "${RES}" --namespace="${NS}" --context="${CONTEXT}" 2>&1 || true)
    
    if [ "$RESULT" = "yes" ] && [ "$EXPECTED" = "yes" ]; then
        echo -e "[ ${GREEN}OK${NC} ] Контекст ${CONTEXT} имеет право на ${ACTION} ${RES} в namespace ${NS} (Ожидалось: РАЗРЕШЕНО)"
    elif [ "$RESULT" = "no" ] && [ "$EXPECTED" = "no" ]; then
        echo -e "[ ${GREEN}OK${NC} ] Контекст ${CONTEXT} НЕ имеет права на ${ACTION} ${RES} в namespace ${NS} (Ожидалось: ЗАПРЕЩЕНО)"
    else
        echo -e "[ ${RED}FAIL${NC} ] Контекст ${CONTEXT}: ошибка проверки ${ACTION} ${RES} в ${NS}. Результат: ${RESULT} (Ожидалось: ${EXPECTED})"
    fi
}

echo "--- Тестирование прав для dev-user (Разработчик Sales) ---"
# Должен иметь доступ к sales
check_permission "dev-user-context" "create" "pods" "sales" "yes"
check_permission "dev-user-context" "get" "secrets" "sales" "yes"
check_permission "dev-user-context" "delete" "services" "sales" "yes"

# НЕ должен иметь доступ к другим namespace
check_permission "dev-user-context" "create" "pods" "tenants" "no"
check_permission "dev-user-context" "get" "secrets" "kube-system" "no"

echo ""
echo "--- Тестирование прав для sec-user (ИБ-Аудитор) ---"
# Должен иметь доступ только на чтение глобально (включая секреты)
check_permission "sec-user-context" "get" "pods" "sales" "yes"
check_permission "sec-user-context" "get" "secrets" "tenants" "yes"
check_permission "sec-user-context" "get" "secrets" "kube-system" "yes"

# НЕ должен иметь прав на запись/удаление
check_permission "sec-user-context" "create" "pods" "sales" "no"
check_permission "sec-user-context" "delete" "secrets" "sales" "no"

echo "--------------------------------------------------"
echo "Проверка RBAC завершена!"
