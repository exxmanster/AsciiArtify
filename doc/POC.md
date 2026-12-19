# PoC: ArgoCD на k3d

**Результат: ArgoCD працює в локальному кластері k3d, вхід в інтерфейс перевірено, а застосунок із Git розгортається
кількома кліками. Можна переходити до MVP.**

ArgoCD стежить за Git-репозиторієм і приводить кластер Kubernetes до стану, описаного в Git. Цей підхід називають
GitOps. Інструмент для локального кластера, k3d, ми обрали на етапі [Concept](Concept.md).

![Демо: створення кластера, встановлення ArgoCD, доступ до інтерфейсу](demo/argocd.gif)

Це запис роботи [скрипта](demo/argocd.sh), набір команд у ньому імітується ([файл asciinema](demo/argocd.cast)).

## Що потрібно

- `docker`, `k3d`, `kubectl` і `curl`;
- близько 2 ГБ вільної пам'яті для Docker;
- вільні порти 8088 (застосунки) і 8443 (інтерфейс ArgoCD).

## Швидкий старт

```bash
git clone https://github.com/exxmanster/AsciiArtify.git
cd AsciiArtify
./doc/demo/argocd.sh
```

Скрипт створює кластер, встановлює ArgoCD 3.6.7 і тримає інтерфейс відкритим на https://localhost:8443. Ctrl+C закриває
доступ, але кластер продовжує працювати. Пароль для входу візьміть у новому терміналі, як описано в
[кроці 3](#3-дізнатися-пароль).

У нас підготовка зайняла менше ніж дві хвилини. Час залежить від швидкості інтернету: образи ArgoCD важать близько
300 МБ.

## Встановлення вручну

Кроки 1, 2 і 4 скрипт виконує сам. Крок 3 потрібен усім, щоб увійти, а крок 5 тим, хто ділиться доступом з іншими.

### 1. Створити кластер

```bash
k3d cluster create asciiartify --image rancher/k3s:v1.35.5-k3s1 -p 8088:80@loadbalancer
```

Версію Kubernetes зафіксовано, щоб у всіх були однакові кластери. ArgoCD 3.6
[тестують](https://argo-cd.readthedocs.io/en/stable/operator-manual/installation/#tested-versions) з Kubernetes
1.34–1.37.

### 2. Встановити ArgoCD

```bash
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.7/manifests/install.yaml
kubectl wait -n argocd --for=condition=Available deployment --all --timeout=600s
kubectl rollout status -n argocd statefulset/argocd-application-controller
```

Прапорець `--server-side` обов'язковий: деякі описи ресурсів ArgoCD завеликі для звичайного `kubectl apply`.

### 3. Дізнатися пароль

```bash
kubectl get secret -n argocd argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
```

Користувач: `admin`. Пароль створюється під час встановлення, у кожного кластера він свій.

### 4. Відкрити інтерфейс

```bash
kubectl port-forward -n argocd svc/argocd-server 8443:443
```

Не зупиняйте команду й відкрийте https://localhost:8443. Браузер попередить про сертифікат, бо ArgoCD створив його сам.
Для локального кластера це нормально, у Chrome натисніть **Advanced → Proceed to localhost**.

### 5. Змінити пароль

Обов'язково зробіть це, якщо інтерфейс відкриватиме хтось, крім вас. Натисніть **User Info → Update Password**, а потім
видаліть початковий пароль із кластера:

```bash
kubectl delete secret -n argocd argocd-initial-admin-secret
```

## Перевірка: застосунок із Git

Файл [argocd-app.yaml](demo/argocd-app.yaml) каже ArgoCD взяти маніфест [hello.yaml](demo/hello.yaml) з гілки `main`
цього репозиторію:

```bash
kubectl apply -f doc/demo/argocd-app.yaml
```

В інтерфейсі з'явиться застосунок `hello` у стані OutOfSync: у Git він є, а в кластері ще ні. Натисніть **Sync**, потім
**Synchronize**.

![Інтерфейс ArgoCD: вхід, синхронізація, дерево ресурсів](demo/argocd-ui.gif)

Через кілька секунд стан зміниться на Healthy і Synced, а застосунок відповість:

```bash
curl localhost:8088        # Hello World from hello-...
```

Синхронізація тут ручна, щоб побачити кожен крок. Автоматичну ввімкнемо на етапі MVP.

## Доступ для команди

- **Кожен у себе (рекомендовано).** Учасник запускає скрипт на своєму комп'ютері й отримує таку саму версію ArgoCD із
  власним паролем.
- **Один кластер на всіх у довіреній мережі.** Спершу змініть пароль (крок 5), потім відкрийте порт для мережі. Колеги
  зайдуть на `https://<IP вашого комп'ютера>:8443`.

  ```bash
  kubectl port-forward --address 0.0.0.0 -n argocd svc/argocd-server 8443:443
  ```

## Якщо щось не працює

| Що бачите | Що зробити |
|---|---|
| `Cluster asciiartify already exists` | Кластер уже створено. Щоб знову відкрити інтерфейс, виконайте крок 4. Щоб почати з нуля, видаліть кластер |
| `Port 8443 is busy` або `Port 8088 is busy` | Порт зайнятий іншою програмою. Задайте інші: `APP_PORT=9088 UI_PORT=9443 ./doc/demo/argocd.sh`. Інтерфейс тоді буде на https://localhost:9443 |
| `secrets "argocd-initial-admin-secret" not found` | Початковий пароль уже видалили. Увійдіть з новим паролем |
| Сторінка перестала відкриватися | Зупинився `port-forward`. Повторіть крок 4 |

## Висновки для MVP

- k3d підходить: кластер разом з ArgoCD працює на ноутбуці й займає від 1,3 до 1,7 ГБ пам'яті.
- Повний цикл перевірено: ArgoCD прочитав репозиторій AsciiArtify, розгорнув застосунок і показує його стан.
- Таке встановлення призначене лише для ознайомлення й тестів: кожен компонент працює в одному екземплярі, сертифікат
  самопідписаний, є один користувач `admin`. Спільному середовищу знадобляться окремі облікові записи, справжній
  сертифікат і варіант ArgoCD з високою доступністю.
- Наступний крок: описати застосунок як Application і ввімкнути автоматичну синхронізацію. Його зроблено на етапі
  [MVP](MVP.md).

## Прибрати за собою

```bash
k3d cluster delete asciiartify
```
