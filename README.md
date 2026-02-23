# smart-assignments

Ubuntu-based Docker setup running MySQL **8.0.15** with your custom initialization schema.

## Start

```bash
docker compose up -d --build
```

## Connect

```bash
docker exec -it smart-assignments-mysql mysql -uroot -proot
```

From host tools (DBeaver, MySQL Workbench, CLI), connect to `127.0.0.1:3310`.

## Notes

- Schema is initialized from `docker/mysql/init/00_schema.sql`.
- MySQL tuning is in `docker/mysql/conf.d/performance.cnf`.
