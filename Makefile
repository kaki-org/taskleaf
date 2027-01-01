default: up

init:
	docker compose build
	docker compose run --rm web bun install
	docker compose run --rm web bin/rails db:test:prepare
	docker compose run -e DISABLE_SPRING=1 --rm web bin/setup --skip-server

up:
	mkdir -p tmp/pids
	rm -rf tmp/pids/*
	docker compose up

c:
	docker compose run --rm web rails c

reset:
	docker compose run --rm web rails db:migrate:reset db:seed
#	docker compose run --rm web rails db:migrate:reset db:seed_fu db:seed

rspec:
	docker compose run -e RAILS_ENV=test -e TZ="/usr/share/zoneinfo/Asia/Tokyo" -e LANG=ja_JP.UTF-8 -e LC_ALL=C.UTF-8 -e LANGUAGE=ja_JP.UTF-8 --rm web bundle exec rspec ${ARG}

rubocop:
	docker compose run --rm web bundle exec rubocop ${ARG}

erd:
	docker compose run --rm web bundle exec erd

bundle:
	docker compose run --rm web bundle install

bun:
	docker compose run --rm web bun install

guard:
	docker compose run -e RAILS_ENV=test --rm web bundle exec guard

