SHELL := /bin/bash
APP := dist/WebM 转 MP4.app

.PHONY: all fetch engine app verify test release install quick-action
all: app

fetch:
	@bash scripts/fetch.sh

engine:
	@bash scripts/build-engine.sh

app: engine
	@bash scripts/build-app.sh

verify:
	@bash scripts/verify.sh "$(APP)"

test: app
	@bash Tests/run.sh "$(APP)"

release: test
	@bash scripts/release.sh

install: app
	@bash scripts/install.sh "$(APP)"

quick-action:
	@bash scripts/install-quick-action.sh
