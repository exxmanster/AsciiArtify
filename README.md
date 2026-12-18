# AsciiArtify

AsciiArtify перетворює зображення на ASCII-art за допомогою Machine Learning. Проєкт на стадії Concept:
команда обирає інструмент для локального кластера Kubernetes, на якому готуватиме PoC.

## Документи

- [doc/Concept.md](doc/Concept.md): порівняння minikube, kind і k3d, ризики ліцензування Docker, Podman як
  альтернатива, демо та рекомендація для PoC.

## Демо

Скрипт створює кластер k3d, розгортає Hello World, масштабує його й видаляє кластер. Потрібні `docker`, `k3d` і
`kubectl`:

```bash
git clone https://github.com/exxmanster/AsciiArtify.git
cd AsciiArtify
./doc/demo/demo.sh
```

Скрипт працює з окремим kubeconfig і не змінює `~/.kube/config`. Якщо порт 8088 зайнятий:
`PORT=9090 ./doc/demo/demo.sh`.
