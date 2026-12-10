docker compose down

cd /docker/compose_cep/
sysctl vm.overcommit_memory=1
docker compose up -d

