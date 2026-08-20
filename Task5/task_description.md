# Задание 5. Управление трафиком внутри кластера Kubernetes

В этом задании вам нужно разграничить трафик между сервисами, которые развёрнуты в кластере Kubernetes.

## Контекст задачи:
1. Вам необходимо добавить новый сервис (под). При этом нужно запретить другим подам с ним взаимодействовать (изолировать трафик).
2. В кластере, внутри одного namespace, необходимо развернуть 4 сервиса на основе образа `nginx` с метками (roles):
   * `front-end` (сервис `front-end-app`)
   * `back-end-api` (сервис `back-end-api-app`)
   * `admin-front-end` (сервис `admin-front-end-app`)
   * `admin-back-end-api` (сервис `admin-back-end-api-app`)
3. Пример команды для запуска сервиса с меткой и экспонированием порта:
   `kubectl run front-end-app --image=nginx --labels role=front-end --expose --port 80`

## Что нужно сделать:
1. **Создать сетевые политики (NetworkPolicies):**
   * Разделить трафик между сервисами API и сервисами пользовательского интерфейса (UI).
   * Сетевые политики должны разрешать трафик в обе стороны между парой:
     * `front-end` $\leftrightarrow$ `back-end-api`
     * `admin-front-end` $\leftrightarrow$ `admin-back-end-api`
   * Трафик между другими парами (например, `front-end` $\leftrightarrow$ `admin-back-end-api`) должен быть заблокирован.
2. **Сохранить сетевые политики в манифест** (например, `non-admin-api-allow.yaml` и `admin-api-allow.yaml` или объединить их).
3. **Применить политики в кластере:**
   `kubectl apply -f <filename>.yaml`
4. **Проверить изоляцию трафика:**
   * Протестировать доступность с помощью временного контейнера:
     `kubectl run test-$RANDOM --rm -i -t --image=alpine -- sh`
     `# wget -qO- --timeout=2 http://<service-name>`
5. **Загрузить файл(ы) с сетевыми политиками в директорию `Task5`.**
