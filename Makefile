# Couleurs pour l'affichage
GREEN = \033[0;32m
YELLOW = \033[1;33m
RED = \033[0;31m
NC = \033[0m # No Color

PREFIX ?= $(HOME)/.local
GO_VERSION ?= 1.27.5
KIND_VERSION ?= v0.33.0
KUBECTL_VERSION ?=
HELM_VERSION ?= v4.3.3
ARCH := $(shell uname -m | sed -e 's/^x86_64$$/amd64/' -e 's/^aarch64$$/arm64/')

.PHONY: all check requisite install-tools install-go install-kind install-kubectl install-helm env destroy help

# Cible par défaut
all: bootstrap

bootstrap: 
	kind create cluster --config infra/bootstrap/cluster-config.yaml
	kubectl create namespace argocd
	kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
	kubectl apply -f infra/bootstrap/root-app.yaml

app: 
	kubectl apply -f infra/k8s/hello

check:
	@missing=0; \
	for tool in go kind helm kubectl; do \
		if command -v "$$tool" >/dev/null 2>&1; then \
			printf "$(GREEN)%s trouvé$(NC)\n" "$$tool"; \
		else \
			printf "$(RED)%s manquant : installez-le ou ajoutez-le au PATH$(NC)\n" "$$tool" >&2; \
			missing=1; \
		fi; \
	done; \
	exit $$missing

install-tools: install-go install-kind install-kubectl install-helm install-argocdcli
	@echo "$(GREEN)Installation terminée. Ajoutez $(PREFIX)/bin à votre PATH si nécessaire.$(NC)"

install-go:
	@set -eu; \
	if command -v go >/dev/null 2>&1; then echo "go déjà disponible dans le PATH."; exit 0; fi; \
	if [ -x "$(PREFIX)/bin/go" ]; then echo "go déjà installé dans $(PREFIX)/bin (ajoutez ce répertoire au PATH si nécessaire)."; exit 0; fi; \
	test "$$(uname -s)" = Linux && { test "$(ARCH)" = amd64 || test "$(ARCH)" = arm64; } || { echo "Linux amd64 ou arm64 requis." >&2; exit 1; }; \
	mkdir -p "$(PREFIX)/bin" "$(PREFIX)/share/go"; \
	dest="$(PREFIX)/share/go/go$(GO_VERSION)"; \
	if [ -e "$$dest" ]; then \
		test -x "$$dest/bin/go" && [ "$$("$$dest/bin/go" version | cut -d ' ' -f 3)" = "go$(GO_VERSION)" ] || \
			{ echo "Installation Go existante invalide : $$dest" >&2; exit 1; }; \
	else \
		tmp=$$(mktemp -d "$(PREFIX)/share/go/.install.XXXXXXXX"); \
		trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
		archive="go$(GO_VERSION).linux-$(ARCH).tar.gz"; \
		curl -fsSL "https://go.dev/dl/?mode=json&include=all" -o "$$tmp/releases.json"; \
		checksum=$$(python3 -c 'import json, sys; files = (f for release in json.load(open(sys.argv[1])) for f in release["files"]); match = next((f for f in files if f["filename"] == sys.argv[2]), None); sys.exit("Archive Go introuvable : " + sys.argv[2]) if match is None else print(match["sha256"])' "$$tmp/releases.json" "$$archive"); \
		curl -fsSL "https://go.dev/dl/$$archive" -o "$$tmp/$$archive"; \
		printf '%s  %s\n' "$$checksum" "$$tmp/$$archive" | sha256sum -c -; \
		tar -xzf "$$tmp/$$archive" -C "$$tmp"; \
		mv "$$tmp/go" "$$dest"; \
	fi; \
	ln -sfn "$$dest/bin/go" "$(PREFIX)/bin/go"; \
	ln -sfn "$$dest/bin/gofmt" "$(PREFIX)/bin/gofmt"; \
	"$(PREFIX)/bin/go" version

install-kind:
	@set -eu; \
	if command -v kind >/dev/null 2>&1; then echo "kind déjà disponible dans le PATH."; exit 0; fi; \
	if [ -x "$(PREFIX)/bin/kind" ]; then echo "kind déjà installé dans $(PREFIX)/bin (ajoutez ce répertoire au PATH si nécessaire)."; exit 0; fi; \
	if command -v go >/dev/null 2>&1; then go_cmd=$$(command -v go); \
	elif [ -x "$(PREFIX)/bin/go" ]; then go_cmd="$(PREFIX)/bin/go"; \
	else echo "Go est nécessaire pour installer kind. Exécutez make install-go." >&2; exit 1; fi; \
	gobin=$$("$$go_cmd" env GOBIN); \
	if [ -z "$$gobin" ]; then gopath=$$("$$go_cmd" env GOPATH); gobin="$${gopath%%:*}/bin"; fi; \
	if [ -x "$$gobin/kind" ]; then echo "kind déjà installé dans $$gobin (ajoutez ce répertoire au PATH si nécessaire)."; exit 0; fi; \
	"$$go_cmd" install sigs.k8s.io/kind@$(KIND_VERSION)

install-kubectl:
	@set -eu; \
	if command -v kubectl >/dev/null 2>&1; then echo "kubectl déjà disponible dans le PATH."; exit 0; fi; \
	if [ -x "$(PREFIX)/bin/kubectl" ]; then echo "kubectl déjà installé dans $(PREFIX)/bin (ajoutez ce répertoire au PATH si nécessaire)."; exit 0; fi; \
	version="$(KUBECTL_VERSION)"; \
	if [ -z "$$version" ]; then version=$$(curl -fsSL https://dl.k8s.io/release/stable.txt); fi; \
	test -n "$$version" || { echo "Impossible de déterminer la version de kubectl." >&2; exit 1; }; \
	tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	url="https://dl.k8s.io/release/$$version/bin/linux/$(ARCH)/kubectl"; \
	curl -fsSL "$$url" -o "$$tmp/kubectl"; \
	checksum=$$(curl -fsSL "$$url.sha256"); \
	printf '%s  %s\n' "$$checksum" "$$tmp/kubectl" | sha256sum -c -; \
	install -d "$(PREFIX)/bin"; \
	install -m 755 "$$tmp/kubectl" "$(PREFIX)/bin/kubectl"; \
	"$(PREFIX)/bin/kubectl" version --client

install-helm:
	@set -eu; \
	if command -v helm >/dev/null 2>&1; then echo "helm déjà disponible dans le PATH."; exit 0; fi; \
	if [ -x "$(PREFIX)/bin/helm" ]; then echo "helm déjà installé dans $(PREFIX)/bin (ajoutez ce répertoire au PATH si nécessaire)."; exit 0; fi; \
	test "$$(uname -s)" = Linux && { test "$(ARCH)" = amd64 || test "$(ARCH)" = arm64; } || { echo "Linux amd64 ou arm64 requis." >&2; exit 1; }; \
	tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	archive="helm-$(HELM_VERSION)-linux-$(ARCH).tar.gz"; \
	url="https://get.helm.sh/$$archive"; \
	curl -fsSL "$$url" -o "$$tmp/$$archive"; \
	curl -fsSL "$$url.sha256sum" -o "$$tmp/$$archive.sha256sum"; \
	(cd "$$tmp" && sha256sum -c "$$archive.sha256sum"); \
	tar -xzf "$$tmp/$$archive" -C "$$tmp" "linux-$(ARCH)/helm"; \
	install -d "$(PREFIX)/bin"; \
	install -m 755 "$$tmp/linux-$(ARCH)/helm" "$(PREFIX)/bin/helm"; \
	"$(PREFIX)/bin/helm" version --short

install-argocdcli:
	if command -v argocd >/dev/null 2>&1; then echo "argo déjà disponible dans le PATH."; exit 0; fi; \
	curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
	install -m 555 argocd-linux-amd64 "$(PREFIX)/bin/argocd"
	rm argocd-linux-amd64

destroy:
	kind delete cluster -n lgtm


# Aide
help:
	@echo "$(GREEN)Commandes disponibles :$(NC)"
	@echo "  make check           - Vérifier Go, kind, Helm et kubectl"
	@echo "  make install-tools   - Installer les outils absents (sans vérifier leur version)"
	@echo "  make requisite       - Vérifier pip"
	@echo "  make help            - Afficher cette aide"