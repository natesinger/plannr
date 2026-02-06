.PHONY: setup test lint format

setup:
	./etc/scripts/setup.sh

test:
	pixi run --manifest-path code/python/pixi.toml test
	npm run test --prefix code/ts/plannr

lint:
	pixi run --manifest-path code/python/pixi.toml lint
	npm run lint --prefix code/ts/plannr

format:
	pixi run --manifest-path code/python/pixi.toml format
	npm run format --prefix code/ts/plannr
