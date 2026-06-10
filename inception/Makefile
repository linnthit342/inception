COMPOSE=docker-compose
COMPOSE_FILE="./srcs/docker-compose.yml"

#docker compose up but this is for the first time since the directory for the volumes is built
build: 
	mkdir -p /home/lwin/data/mariadb
	mkdir -p /home/lwin/data/wordpress
	$(COMPOSE) -f $(COMPOSE_FILE) up -d --build

kill:
	$(COMPOSE) -f $(COMPOSE_FILE) kill

down:
	$(COMPOSE) -f $(COMPOSE_FILE) down

up:
	mkdir -p /home/lwin/data/mariadb
	mkdir -p /home/lwin/data/wordpress
	$(COMPOSE) -f $(COMPOSE_FILE) up -d --build

clean:
	$(COMPOSE) -f $(COMPOSE_FILE) down -v

fclean: clean
	sudo rm -rf /home/lwin/data

rmi: 
	docker image prune -a

persistent: down up

restart: clean up

.PHONY: build kill down clean fclean restart
