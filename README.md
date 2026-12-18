# AsciiArtify

AsciiArtify перетворює зображення на ASCII-art за допомогою Machine Learning. Проєкт на стадії PoC: для локального
кластера Kubernetes обрано k3d, розгортанням керує ArgoCD.

## Документи

- [doc/Concept.md](doc/Concept.md): порівняння minikube, kind і k3d, ризики ліцензування Docker, Podman як
  альтернатива, демо та рекомендація для PoC.
- [doc/POC.md](doc/POC.md): ArgoCD на k3d: встановлення, доступ до інтерфейсу, перевірка на тестовому застосунку.

## Демо

Потрібні `docker`, `k3d`, `kubectl` і `curl`.

```bash
git clone https://github.com/exxmanster/AsciiArtify.git
cd AsciiArtify
./doc/demo/argocd.sh    # кластер з ArgoCD, інтерфейс на https://localhost:8443
./doc/demo/demo.sh      # кластер k3d, Hello World, масштабування, видалення кластера
```

Обидва скрипти створюють кластер з іменем `asciiartify`. Якщо він уже є, скрипт зупиниться й нічого не змінить.
`demo.sh` наприкінці видаляє свій кластер, а `argocd.sh` лишає його працювати й додає в поточний kubeconfig.
