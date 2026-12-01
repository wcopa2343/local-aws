# Comandos Básicos - Floci AWS

Todos los comandos usan `docker compose run --rm aws-cli` (Docker Compose v2) para ejecutar AWS CLI dentro del contenedor.
Con Compose v1, reemplaza `docker compose` por `docker-compose`.

**Endpoint**: `http://floci:4566`

## S3 - Almacenamiento

### Listar buckets
```bash
docker compose run --rm aws-cli s3api list-buckets --endpoint-url=http://floci:4566
```

### Listar contenido de un bucket
```bash
docker compose run --rm aws-cli s3 ls s3://dh-set-dev-doodle/ --endpoint-url=http://floci:4566

Linux
docker compose run --rm aws-cli s3 ls s3://dh-set-dev-doodle/private/3d7fa846-af43-450a-90b7-09694438834a/ --endpoint-url=http://floci:4566
docker compose run --rm aws-cli s3 ls s3://dh-set-dev-doodle/share/7c038898-30fb-4256-be28-46420f3480dc/ --endpoint-url=http://floci:4566
```

### Listar carpetas dentro de un bucket
```bash
docker compose run --rm aws-cli s3 ls s3://dh-set-dev-doodle/share/ --endpoint-url=http://floci:4566
```

## Lambda - Funciones

### Listar todas las funciones Lambda
```bash
docker compose run --rm aws-cli lambda list-functions --endpoint-url=http://floci:4566
```

### Ver detalles de una función específica
```bash
docker compose run --rm aws-cli lambda get-function --function-name SET-LE-thumbnailsFromImage --endpoint-url=http://floci:4566
```

### Guardar detalles en archivo
```bash
docker compose run --rm aws-cli lambda get-function --function-name SET-LE-thumbnailsFromImage --endpoint-url=http://floci:4566 > lambda-details.txt
```

### Actualizar código de Lambda (Python/ZIP)
```bash
docker compose run --rm aws-cli lambda update-function-code \
  --function-name SET-LE-thumbnailsFromImage \
  --zip-file fileb:///projects/doodle/.build/generate-thumbnails-from-image.zip \
  --endpoint-url=http://floci:4566
```

### Actualizar código de Lambda (Docker)
```bash
docker compose run --rm aws-cli lambda update-function-code \
  --function-name SET-LE-SS-MS-To-PDF \
  --image-uri set-le-ss/ms-to-pdf:latest \
  --endpoint-url=http://floci:4566
```

### Invocar una función Lambda
```bash
docker compose run --rm aws-cli lambda invoke \
  --function-name SET-LE-SS-MS-To-PDF \
  --payload "{\"test\": \"data\"}" \
  --endpoint-url=http://floci:4566 \
  response.json
```

## CloudWatch Logs

### Ver logs de una función Lambda (seguimiento en vivo)
```bash
docker compose run --rm aws-cli logs tail /aws/lambda/SET-LE-thumbnailsFromImage \
  --endpoint-url=http://floci:4566 \
  --follow
```

### Ver logs desde el contenedor de Floci directamente
```bash
docker compose exec floci cat /tmp/lambda/logs/SET-LE-thumbnailsFromImage/latest.log
```

## ECR - Registro de imágenes Docker

### Listar repositorios ECR
```bash
docker compose run --rm aws-cli ecr describe-repositories --endpoint-url=http://floci:4566
```

### Describir repositorio específico
```bash
docker compose run --rm aws-cli ecr describe-repositories \
  --repository-names set-le-ss/ms-to-pdf \
  --endpoint-url=http://floci:4566
```

## SQS - Colas de mensajes

### Listar colas SQS
```bash
docker compose run --rm aws-cli sqs list-queues --endpoint-url=http://floci:4566
```

### Enviar mensaje a cola
```bash
docker compose run --rm aws-cli sqs send-message \
  --queue-url http://floci:4566/000000000000/SET-LE-thumbnailsFromImage-queue \
  --message-body "Mensaje de prueba" \
  --endpoint-url=http://floci:4566
```

### Recibir mensajes de cola
```bash
docker compose run --rm aws-cli sqs receive-message \
  --queue-url http://floci:4566/000000000000/SET-LE-thumbnailsFromImage-queue \
  --endpoint-url=http://floci:4566
```

## Tips

- Todos los comandos deben ejecutarse desde la raíz del proyecto (donde está `docker-compose.yml`)
- El endpoint `http://floci:4566` es donde Floci escucha
- Para ver más opciones de cualquier comando: `docker compose run --rm aws-cli <service> help`
- Los logs de Floci se guardan en `/tmp/lambda/logs/` dentro del contenedor
- Los nombres usan la etiqueta del ambiente (`env_label`): dev = `LE`, staging = `STAGING`, prod = `PROD`
- Dentro del contenedor `aws-cli`, la carpeta `projects/` está en `/projects` (zips en `/projects/<proyecto>/.build/`)
