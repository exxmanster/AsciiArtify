# Випуск v2.0.0: Canary, Blue-Green і сторінка статусу

**Результат: трафік переведено з v1.0.0 на v2.0.0 спершу на 25%, потім на 100%. За обома версіями стежив UptimeRobot,
історія перевірок відкрита на [публічній сторінці статусу](https://stats.uptimerobot.com/fvLRdZQwBK).**

![Сторінка статусу за пів години після перемикання: v1.0.0 Down, v2.0.0 Up](release/status-page.png)

Знімок зроблено 19 грудня 2026 року о 23:56. Зараз кластер вимкнено, а монітори призупинено, тому на сторінці вони в стані
Paused. Історія збереглася: натисніть на назву монітора й подивіться розділ **Recent events**.

## Як це влаштовано

Застосунок [main.go](release/main.go) на кожен запит відповідає своєю версією, наприклад `Version: 1.0.0`. У кластері k3d
працюють два Deployment, [v1](release/v1.yaml) і [v2](release/v2.yaml), а перед ними один
[Service](release/service.yaml) типу LoadBalancer. Яка версія отримує трафік, вирішує лише `selector` цього Service:

| Етап | `selector` | Поди за Service | Трафік на v2.0.0 |
|---|---|---|---|
| До випуску | `app=demo,version=v1.0.0` | 3 × v1 | 0% |
| Canary | `app=demo` | 3 × v1 і 1 × v2 | 25% |
| Blue-Green | `app=demo,version=v2.0.0` | 3 × v2 | 100% |

UptimeRobot перевіряє застосунок кожні 5 хвилин двома моніторами типу Keyword. Один шукає у відповіді
`Version: 1.0.0`, другий `Version: 2.0.0`. Кластер працює на локальній машині, тож його IP з інтернету не видно. Тому
UptimeRobot звертається до тимчасового тунелю Cloudflare, а тунель веде на IP балансувальника.

## Що показав моніторинг

Час у таблиці київський. Сторінка статусу показує GMT, це на дві години менше.

| Час | Що сталося | Монітор `Version: 1.0.0` | Монітор `Version: 2.0.0` |
|---|---|---|---|
| 23:09 | Увесь трафік на v1.0.0 | Up | ще не створено |
| 23:19 | Canary: 241 із 1000 запитів на v2.0.0 | Up | Up |
| 23:25 | Blue-Green: 1000 із 1000 запитів на v2.0.0 | Down о 23:30 | Up |

- **Під час перемикання нічого не загубилося.** Поки `selector` змінювався, ми надіслали 1500 запитів, і всі отримали
  відповідь 200.
- **Монітор v1.0.0 червоний навмисно.** Після перемикання тексту `Version: 1.0.0` у відповіді вже немає. UptimeRobot
  помітив це під час найближчої перевірки, тричі перепитав з кроком 15 секунд і лише тоді показав Down.
- **Нова версія працює стабільно.** За пів години після перемикання UptimeRobot надіслав 14 запитів, і на всі відповіла
  v2.0.0.
- **Canary тривав лише 6,5 хвилини**, тому на нього припало три перевірки. У справжньому випуску цей етап тримають довше, щоб
  накопичити статистику помилок нової версії.

Так простій v1.0.0 записано в історії монітора:

![Історія монітора v1.0.0: Down for 26 minutes, Keyword has not been found](release/status-v1.png)

О 23:56 там з'явився ще запис «Running again». Це ми призупинили монітор, v1.0.0 не поверталася.

## Повторити в себе

Потрібні `docker`, `k3d`, `kubectl`, `curl` і безкоштовний акаунт [UptimeRobot](https://uptimerobot.com). Команди
запускайте з кореня репозиторію.

### 1. Кластер і перша версія

Разом із кластером k3d створює локальний реєстр образів. Вбудований Traefik вимикаємо, бо він займає порт 80.

```bash
k3d cluster create release --registry-create release-registry:127.0.0.1:5111 \
  -p 8088:80@loadbalancer --k3s-arg '--disable=traefik@server:0'

docker build -t localhost:5111/demo:v1.0.0 doc/release
docker push localhost:5111/demo:v1.0.0

kubectl apply -f doc/release/v1.yaml -f doc/release/service.yaml
kubectl rollout status deployment/demo-v1
kubectl wait service/demo --for=jsonpath='{.status.loadBalancer.ingress}' --timeout=60s
```

Остання команда чекає, поки балансувальник отримає IP. Перевірте відповідь застосунку й подивіться цей IP у колонці
`EXTERNAL-IP`:

```bash
curl localhost:8088
kubectl get service demo
```

### 2. Монітор і сторінка статусу

1. Відкрийте застосунок для UptimeRobot. Остання команда покаже адресу на `trycloudflare.com`:

   ```bash
   LB=$(kubectl get service demo -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
   docker run -d --name release-tunnel --network k3d-release \
     cloudflare/cloudflared:2026.12.2 tunnel --no-autoupdate --url "http://$LB"
   sleep 5; docker logs release-tunnel 2>&1 | grep -o 'https://.*trycloudflare.com'
   ```

   Не перезапускайте контейнер, поки працюють монітори: адреса щоразу нова.

2. В UptimeRobot натисніть **New** і заповніть:
   - **Monitor type:** Keyword monitoring
   - **URL to monitor:** адреса тунелю
   - **Keyword to look for:** `Version: 1.0.0`
   - **Start incident when:** keyword **does not exist** (за замовчуванням навпаки)

3. У розділі **Status pages** створіть сторінку й додайте на неї цей монітор.

### 3. Canary: 25% на v2.0.0

1. У [main.go](release/main.go) змініть версію на `2.0.0`, зберіть новий образ і запуште його в реєстр:

   ```bash
   docker build -t localhost:5111/demo:v2.0.0 doc/release
   docker push localhost:5111/demo:v2.0.0
   ```

2. Створіть другий Deployment. Трафіку він ще не отримує, бо Service вибирає лише v1.0.0:

   ```bash
   kubectl apply -f doc/release/v2.yaml
   kubectl rollout status deployment/demo-v2
   ```

3. Приберіть версію з `selector`, і один под із чотирьох стане новою версією:

   ```bash
   kubectl set selector service demo app=demo
   ```

4. Порахуйте відповіді:

   ```bash
   for i in $(seq 1000); do curl -s localhost:8088; done | sort | uniq -c
   ```

   У нас вийшло 24,1% при цілі 25%:

   ```
    759 Version: 1.0.0
    241 Version: 2.0.0
   ```

5. В UptimeRobot додайте другий монітор зі словом `Version: 2.0.0` і помістіть його на ту саму сторінку статусу.

### 4. Blue-Green: 100% на v2.0.0

Поверніть трафік на v1.0.0, запустіть стільки ж подів v2.0.0 і перемкніть усіх одразу:

```bash
kubectl set selector service demo app=demo,version=v1.0.0
kubectl scale deployment demo-v2 --replicas=3
kubectl rollout status deployment/demo-v2
kubectl set selector service demo app=demo,version=v2.0.0
```

Стара версія ще працює, тому відкотитися можна однією командою, за секунду й без нових подів:

```bash
kubectl set selector service demo app=demo,version=v1.0.0
```

Коли v2.0.0 перевірено, видаліть стару версію: `kubectl delete deployment demo-v1`.

## Що варто знати

- **Частка Canary залежить від кількості подів.** 25% це один под із чотирьох. Щоб дати новій версії, наприклад, 1%
  без сотні подів, потрібен Ingress або Gateway API з вагами.
- **Keep-alive у застосунку вимкнено.** Kubernetes розподіляє з'єднання, а не запити. З keep-alive клієнт, який один раз
  потрапив на под, лишався б на ньому, і 25% вийшло б лише в середньому для багатьох клієнтів.
- **У хмарі тунель не потрібен.** Там Service отримує публічний IP, і UptimeRobot перевіряє його напряму.

## Прибрати за собою

```bash
docker rm -f release-tunnel
k3d cluster delete release
```

Монітори спершу призупиніть в UptimeRobot, інакше вони почнуть показувати простій.
