# AsciiArtify

AsciiArtify перетворює зображення на ASCII-art за допомогою Machine Learning. Проєкт на стадії MVP: застосунок
[go-demo-app](https://github.com/exxmanster/go-demo-app) працює в кластері k3d, а ArgoCD автоматично розгортає зміни з
Git.

## Документи

- [doc/Concept.md](doc/Concept.md): порівняння minikube, kind і k3d, ризики ліцензування Docker, Podman як
  альтернатива, демо та рекомендація для PoC.
- [doc/POC.md](doc/POC.md): ArgoCD на k3d: встановлення, доступ до інтерфейсу, перевірка на тестовому застосунку.
- [doc/MVP.md](doc/MVP.md): застосунок під керуванням ArgoCD: демо роботи та автоматичної синхронізації.
- [doc/Release.md](doc/Release.md): випуск нової версії через Canary і Blue-Green, моніторинг в UptimeRobot і публічна
  сторінка статусу.
- [scripts/README.md](scripts/README.md): `kubeplugin`, плагін для `kubectl` зі статистикою процесора й пам'яті.

## Демо

Потрібні `docker`, `k3d`, `kubectl` і `curl`.

```bash
git clone https://github.com/exxmanster/AsciiArtify.git
cd AsciiArtify
./doc/demo/argocd.sh     # кластер з ArgoCD, інтерфейс на https://localhost:8443
./doc/demo/mvp-app.sh    # у новому терміналі: застосунок через ArgoCD, картинка стає ASCII-art
```

`argocd.sh` створює кластер `asciiartify`, лишає його працювати й додає в поточний kubeconfig. Видалити кластер:
`k3d cluster delete asciiartify`.

Окремий скрипт `./doc/demo/demo.sh` показує лише k3d: створює кластер з тим самим іменем, розгортає Hello World і
видаляє кластер. Якщо кластер уже є, скрипт зупиниться й нічого не змінить.
