# kubeplugin

Плагін для `kubectl`, який показує, скільки процесора й пам'яті споживають поди або вузли. Кожен рядок має формат
`Resource, Namespace, Name, CPU, Memory`, тому результат можна зберегти як CSV.

## Встановлення

`kubectl` вважає плагіном будь-який виконуваний файл із `PATH`, назва якого починається з `kubectl-`. Виконайте в корені
репозиторію:

```bash
sudo install -m 755 scripts/kubeplugin /usr/local/bin/kubectl-kubeplugin
kubectl plugin list
```

Друга команда має показати `/usr/local/bin/kubectl-kubeplugin`.

Плагіну потрібен metrics-server у кластері. У k3d і k3s він є одразу, у minikube його вмикає
`minikube addons enable metrics-server`.

## Використання

```bash
kubectl kubeplugin pods -n kube-system    # поди у вибраному просторі імен
kubectl kubeplugin                        # поди в поточному просторі імен
kubectl kubeplugin nodes                  # вузли кластера
kubectl kubeplugin --help                 # довідка
```

Приклад зі справжнього кластера (k3d, Kubernetes 1.35.5):

```text
$ kubectl kubeplugin pods -n kube-system
Resource, Namespace, Name, CPU, Memory
pods, kube-system, coredns-8db54c48d-w898w, 3m, 16Mi
pods, kube-system, local-path-provisioner-5d9d9885bc-jvg8g, 0m, 10Mi
pods, kube-system, metrics-server-786d997795-9v8rg, 8m, 22Mi
pods, kube-system, svclb-traefik-0a7fe361-42lhb, 2m, 0Mi
pods, kube-system, traefik-9bcdbbd9-z6p9s, 38m, 22Mi

$ kubectl kubeplugin nodes
Resource, Namespace, Name, CPU, Memory
nodes, -, k3d-kubeplugin-server-0, 109m, 702Mi
```

Зберегти у файл: `kubectl kubeplugin pods -n kube-system > stats.csv`.

## Що виправлено в початковому скрипті

| Проблема | Як виправлено |
|---|---|
| `RESOURCE_TYPE=$0` підставляв назву самого скрипта, і виконувалося `kubectl top kubeplugin` | Тип ресурсу передають аргументом, за замовчуванням `pods` |
| Без аргументів `kubectl` отримував порожні значення й завершувався помилкою | Є типові значення, перевірка аргументів і довідка `--help` |
| Рядок виводу був коментарем, тому скрипт нічого не друкував | Друкується заголовок і рядок для кожного ресурсу |
| Для вузлів третя колонка `kubectl top` це відсоток CPU, а не пам'ять | Для вузлів береться четверта колонка |
| Після помилки `kubectl` скрипт усе одно повертав код успіху | Скрипт зупиняється й повертає код помилки |
| Для кожного рядка тричі запускався `awk` | Рядок розбирає вбудована команда `read` |

## Якщо щось не працює

| Що бачите | Що зробити |
|---|---|
| `unknown command "kubeplugin"` | Файл не в `PATH`, не виконуваний або називається інакше. Перевірте `kubectl plugin list` |
| `Metrics API not available` | У кластері немає metrics-server або він ще запускається. Перші дані з'являються приблизно за хвилину |
